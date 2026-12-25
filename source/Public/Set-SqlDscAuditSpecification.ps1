<#
    .SYNOPSIS
        Update a server audit specification.

    .DESCRIPTION
        Change the audit, action groups or enabled state of an existing
        specification. After confirmation, the command reads the specification
        again before applying changes. During a change to the audit or groups,
        SQL Server stops collecting events for this specification.
        If you disable the specification during the update, this command
        can enable it again when the update finishes.
        If the update fails, the command tries to undo its changes before
        it restores the previous enabled state. If only the final enable
        operation fails, the command keeps the updated definition.
        Check the definition and enabled state after a recovery failure
        or an interruption. SQL Server cannot recover missed events.

    .PARAMETER ServerObject
        Supply the connection from `Connect-SqlDscDatabaseEngine`.

    .PARAMETER Name
        Specify the name of the server audit specification.

    .PARAMETER AuditName
        Specify another available server audit. Omit this parameter to keep the current audit.

    .PARAMETER ActionGroups
        Specify the complete list of SMO action group names, such as FailedLoginGroup.
        An empty list removes all groups. Omit this parameter to keep
        current groups or use ActionGroupsInclude and ActionGroupsExclude.

    .PARAMETER ActionGroupsInclude
        Add the specified groups. Do not use ActionGroups or specify the
        same group in ActionGroupsExclude.

    .PARAMETER ActionGroupsExclude
        Remove the specified groups. Do not use ActionGroups or specify
        the same group in ActionGroupsInclude.

    .PARAMETER Enabled
        Use `-Enabled` to enable the specification or `-Enabled:$false` to
        disable it. Omit the switch to keep the current state.

    .PARAMETER Force
        Suppress confirmation prompts. This switch does not replace an object.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .OUTPUTS
        None.

    .NOTES
        ## Known issues

        Wait for each update to finish before you change or disable the same
        specification. If two updates overlap and one fails, it can undo
        the other user's changes to action groups and cause SQL Server
        to miss events.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -Enabled:$false

        Stop event collection for this specification.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -ActionGroups FailedLoginGroup, SuccessfulLoginGroup

        Replace the action groups and keep the current enabled state.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -AuditName 'Security' -Enabled -Force

        Move Logins to Security and enable it.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -ActionGroupsInclude FailedLoginGroup -ActionGroupsExclude SuccessfulLoginGroup

        Change login auditing and keep all other groups.
#>
function Set-SqlDscAuditSpecification
{
    [CmdletBinding(DefaultParameterSetName = 'Exact', SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $AuditName,

        [Parameter(ParameterSetName = 'Exact')]
        [AllowEmptyCollection()]
        [ValidateNotNull()]
        [ValidateScript({
            $_ -like '*Group' -and $_ -in [System.Enum]::GetNames([Microsoft.SqlServer.Management.Smo.AuditActionType])
        })]
        [System.String[]]
        $ActionGroups,

        [Parameter(ParameterSetName = 'Partial')]
        [ValidateNotNullOrEmpty()]
        [ValidateScript({
            $_ -like '*Group' -and $_ -in [System.Enum]::GetNames([Microsoft.SqlServer.Management.Smo.AuditActionType])
        })]
        [System.String[]]
        $ActionGroupsInclude,

        [Parameter(ParameterSetName = 'Partial')]
        [ValidateNotNullOrEmpty()]
        [ValidateScript({
            $_ -like '*Group' -and $_ -in [System.Enum]::GetNames([Microsoft.SqlServer.Management.Smo.AuditActionType])
        })]
        [System.String[]]
        $ActionGroupsExclude,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Enabled,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    process
    {
        if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
        {
            $ConfirmPreference = 'None'
        }

        try
        {
            $specification = Get-SqlDscAuditSpecification -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $specification)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Set_SqlDscAuditSpecification_Missing -f $Name)
                ErrorId       = 'SSDAS0004'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $audit = $null

        if ($PSBoundParameters.ContainsKey('AuditName'))
        {
            try
            {
                $audit = Get-SqlDscAudit -ServerObject $ServerObject -Name $AuditName -Refresh -ErrorAction 'Stop'
                $auditInUse = $specification.Guid -ne $audit.Guid -and
                    $ServerObject.ServerAuditSpecifications.Guid -contains $audit.Guid
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }

            if ($auditInUse)
            {
                $message = $script:localizedData.Set_SqlDscAuditSpecification_InUse -f $AuditName
                $errorParameters = @{
                    Exception     = New-Exception -Message $message
                    ErrorId       = 'SSDAS0005'
                    ErrorCategory = 'ResourceExists'
                    TargetObject  = $AuditName
                }

                $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
                return
            }
        }

        $partial = $PSCmdlet.ParameterSetName -eq 'Partial'

        if ($partial -and ($ActionGroupsInclude | Where-Object -FilterScript { $_ -in $ActionGroupsExclude }))
        {
            $errorParameters = @{
                Exception     = New-Exception -Message $script:localizedData.Set_SqlDscAuditSpecification_Overlap
                ErrorId       = 'SSDAS0006'
                ErrorCategory = 'InvalidArgument'
                TargetObject  = $ActionGroupsInclude
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $manageGroups = $PSBoundParameters.ContainsKey('ActionGroups') -or $partial
        $manageEnabled = $PSBoundParameters.ContainsKey('Enabled')

        # Use the same comparison before prompting and after refreshing the specification.
        $getPendingChanges = {
            $additions = @()
            $removals = @()
            $changeAudit = $null -ne $audit -and $specification.Guid -ne $audit.Guid
            $wasEnabled = $specification.Enabled
            $enableAfterChange = $wasEnabled

            if ($manageEnabled)
            {
                $enableAfterChange = $Enabled.IsPresent
            }

            if ($manageGroups)
            {
                $details = @($specification.EnumAuditSpecificationDetails())
                $currentGroups = $details.ForEach({ $_.Action.ToString() })

                if ($partial)
                {
                    $requestedGroups = $ActionGroupsInclude
                    $removals = $details.Where({ $_.Action.ToString() -in $ActionGroupsExclude })
                }
                else
                {
                    $requestedGroups = $ActionGroups
                    $removals = $details.Where({ $_.Action.ToString() -notin $ActionGroups })
                }

                $additions = @($requestedGroups | Sort-Object -Unique -ErrorAction 'Stop').Where({ $_ -notin $currentGroups })
            }

            if ($changeAudit -or $additions.Count -gt 0 -or $removals.Count -gt 0 -or $wasEnabled -ne $enableAfterChange)
            {
                return @{
                    ChangeAudit       = $changeAudit
                    Additions         = $additions
                    Removals          = $removals
                    WasEnabled        = $wasEnabled
                    EnableAfterChange = $enableAfterChange
                }
            }
        }

        try
        {
            $changes = & $getPendingChanges
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $changes)
        {
            return
        }

        $descriptionMessage = $script:localizedData.Set_SqlDscAuditSpecification_ShouldProcessDescription -f $Name, $ServerObject.Name
        $confirmationMessage = $script:localizedData.Set_SqlDscAuditSpecification_ShouldProcessConfirmation -f $Name
        $captionMessage = $script:localizedData.Set_SqlDscAuditSpecification_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $specification.Refresh()
                $changes = & $getPendingChanges
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }

            if ($null -eq $changes)
            {
                return
            }

            $updateError = $null
            $definitionComplete = $false
            $stopping = $false
            $recoveryFailed = $false
            $originalAudit = $null
            $attemptedAdditions = [System.Collections.Generic.List[object]]::new()
            $attemptedRemovals = [System.Collections.Generic.List[object]]::new()
            $progress = [System.Collections.Generic.List[string]]::new()
            $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_Target -f $Name))

            try
            {
                if ($changes.WasEnabled)
                {
                    $failure = $script:localizedData.Set_SqlDscAuditSpecification_DisableFailed
                    $specification | Disable-SqlDscAuditSpecification -Confirm:$false -ErrorAction 'Stop'
                    $progress.Add($script:localizedData.Set_SqlDscAuditSpecification_Disabled)
                }

                if ($changes.ChangeAudit)
                {
                    $failure = $script:localizedData.Set_SqlDscAuditSpecification_AuditFailed -f $audit.Name
                    $originalAuditGuid = $specification.Guid
                    $originalAudit = $specification.AuditName
                    $specification.AuditName = $audit.Name
                    $specification.Alter()
                    $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_ChangedAudit -f $originalAudit, $audit.Name))
                }

                # Record each attempt before the call. SQL Server can apply a change before the call fails.
                foreach ($group in $changes.Additions)
                {
                    $failure = $script:localizedData.Set_SqlDscAuditSpecification_AddFailed -f $group
                    $detail = [Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new(
                        [Microsoft.SqlServer.Management.Smo.AuditActionType] $group
                    )

                    $attemptedAdditions.Add($detail)
                    $specification.AddAuditSpecificationDetail($detail)
                    $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_Added -f $group))
                }

                foreach ($detail in $changes.Removals)
                {
                    $failure = $script:localizedData.Set_SqlDscAuditSpecification_RemoveFailed -f $detail.Action
                    $attemptedRemovals.Add($detail)
                    $specification.RemoveAuditSpecificationDetail($detail)
                    $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_Removed -f $detail.Action))
                }

                $definitionComplete = $true
            }
            catch
            {
                # A method can wrap cancellation in an exception. Stopping resets inside finally.
                $stopping = $PSCmdlet.Stopping
                $updateError = $_
                $progress.Add("$failure $updateError")
            }
            finally
            {
                $interrupted = $stopping -or (-not $definitionComplete -and $null -eq $updateError)
                $enableSpecification = $changes.EnableAfterChange

                if (-not $definitionComplete)
                {
                    $enableSpecification = $changes.WasEnabled
                    $progress.Add($script:localizedData.Set_SqlDscAuditSpecification_Recovery)

                    $restoreRemovals = @()
                    $restoreAdditions = @()
                    $restoreAudit = $false

                    try
                    {
                        $specification.Refresh()

                        if ($null -ne $originalAudit -and $specification.Guid -ne $originalAuditGuid)
                        {
                            if ($specification.Guid -eq $audit.Guid)
                            {
                                $restoreAudit = $true
                            }
                            else
                            {
                                # A different session changed the destination. Leave its choice intact.
                                $recoveryFailed = $true
                                $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_UnexpectedAudit -f $specification.AuditName))
                            }
                        }

                        if ($attemptedAdditions.Count -gt 0 -or $attemptedRemovals.Count -gt 0)
                        {
                            $currentGroups = @($specification.EnumAuditSpecificationDetails()).ForEach({ $_.Action })
                            $restoreRemovals = $attemptedRemovals.Where({ $_.Action -notin $currentGroups })
                            $restoreAdditions = $attemptedAdditions.Where({ $_.Action -in $currentGroups })
                        }
                    }
                    catch
                    {
                        $recoveryFailed = $true
                        $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_RestoreFailed -f $_))
                    }

                    # Restore removed groups first so that a replacement keeps at least one group.
                    foreach ($detail in $restoreRemovals)
                    {
                        try
                        {
                            $specification.AddAuditSpecificationDetail($detail)
                            $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_Added -f $detail.Action))
                        }
                        catch
                        {
                            $recoveryFailed = $true
                            $failure = $script:localizedData.Set_SqlDscAuditSpecification_AddFailed -f $detail.Action
                            $progress.Add("$failure $_")
                        }
                    }

                    foreach ($detail in $restoreAdditions)
                    {
                        try
                        {
                            $specification.RemoveAuditSpecificationDetail($detail)
                            $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_Removed -f $detail.Action))
                        }
                        catch
                        {
                            $recoveryFailed = $true
                            $failure = $script:localizedData.Set_SqlDscAuditSpecification_RemoveFailed -f $detail.Action
                            $progress.Add("$failure $_")
                        }
                    }

                    if ($restoreAudit)
                    {
                        try
                        {
                            $specification.AuditName = $originalAudit
                            $specification.Alter()
                            $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_ChangedAudit -f $audit.Name, $originalAudit))
                        }
                        catch
                        {
                            $recoveryFailed = $true
                            $failure = $script:localizedData.Set_SqlDscAuditSpecification_AuditFailed -f $originalAudit
                            $progress.Add("$failure $_")
                        }
                    }

                    if ($recoveryFailed)
                    {
                        $progress.Add($script:localizedData.Set_SqlDscAuditSpecification_CheckState)
                    }
                }

                if ($enableSpecification -and -not $recoveryFailed)
                {
                    try
                    {
                        $specification | Enable-SqlDscAuditSpecification -Confirm:$false -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $recoveryFailed = $true
                        $progress.Add(($script:localizedData.Set_SqlDscAuditSpecification_EnableFailed -f $_))

                        if ($definitionComplete)
                        {
                            $updateError = $_
                        }
                    }
                }

                if (-not $definitionComplete -and -not $recoveryFailed)
                {
                    $progress.Add($script:localizedData.Set_SqlDscAuditSpecification_Restored)
                }

                # Cancellation can skip catch and the code after finally.
                if ($recoveryFailed -and $null -eq $updateError)
                {
                    $message = $script:localizedData.Set_SqlDscAuditSpecification_Interrupted -f $Name
                    $errorParameters = @{
                        Exception     = New-Exception -Message $message
                        ErrorId       = 'SSDAS0022'
                        ErrorCategory = 'OperationStopped'
                        TargetObject  = $Name
                    }

                    $updateError = New-ErrorRecord @errorParameters
                    $progress[0] = $message
                }

                if ($recoveryFailed -or ($null -ne $updateError -and -not $interrupted))
                {
                    $details = [System.Management.Automation.ErrorDetails]::new($progress -join ' ')

                    if ($null -ne $updateError.ErrorDetails)
                    {
                        $details.RecommendedAction = $updateError.ErrorDetails.RecommendedAction
                    }

                    $updateError.ErrorDetails = $details

                    if ($recoveryFailed -and -not $interrupted)
                    {
                        $PSCmdlet.ThrowTerminatingError($updateError)
                    }

                    # ErrorAction Stop can discard errors during cancellation.
                    if ($interrupted -and $ErrorActionPreference -eq 'Stop')
                    {
                        $PSCmdlet.WriteWarning($details.Message)
                    }

                    $PSCmdlet.WriteError($updateError)
                }
            }
        }
    }
}
