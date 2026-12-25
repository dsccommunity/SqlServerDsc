<#
    .SYNOPSIS
        Update a server audit specification.

    .DESCRIPTION
        Change the audit, action groups or enabled state of an existing
        specification. After confirmation, the command reads the specification
        again before applying changes. During a change to the audit or groups,
        event collection stops temporarily. If a change fails, the command
        tries to restore the previous enabled state.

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
        Enable or disable the specification. Omit this parameter to keep its current state.

    .PARAMETER Force
        Suppress confirmation prompts. This switch does not replace an object.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -Enabled $false

        Stop event collection for this specification.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -ActionGroups FailedLoginGroup, SuccessfulLoginGroup

        Replace the action groups and keep the current enabled state.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -AuditName 'Security' -Enabled $true -Force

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
        [System.Boolean]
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
                $enableAfterChange = $Enabled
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

            if ($changes.WasEnabled)
            {
                try
                {
                    $specification.Disable()
                }
                catch
                {
                    $PSCmdlet.WriteError($_)
                    return
                }
            }

            $updateError = $null
            $enableAfterChange = $changes.EnableAfterChange

            try
            {
                if ($changes.ChangeAudit)
                {
                    $specification.AuditName = $audit.Name
                    $specification.Alter()
                }

                # Add first so that a replacement never removes the last group.
                foreach ($group in $changes.Additions)
                {
                    $detail = [Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new(
                        [Microsoft.SqlServer.Management.Smo.AuditActionType] $group
                    )

                    $specification.AddAuditSpecificationDetail($detail)
                }

                foreach ($detail in $changes.Removals)
                {
                    $specification.RemoveAuditSpecificationDetail($detail)
                }
            }
            catch
            {
                $updateError = $_
                $enableAfterChange = $changes.WasEnabled
            }

            if ($enableAfterChange)
            {
                try
                {
                    $specification.Enable()
                }
                catch
                {
                    if ($null -eq $updateError)
                    {
                        $PSCmdlet.WriteError($_)
                        return
                    }

                    $message = $script:localizedData.Set_SqlDscAuditSpecification_RestoreFailed -f $updateError, $Name, $_
                    $details = [System.Management.Automation.ErrorDetails]::new($message)

                    if ($null -ne $updateError.ErrorDetails)
                    {
                        $details.RecommendedAction = $updateError.ErrorDetails.RecommendedAction
                    }

                    $updateError.ErrorDetails = $details
                }
            }

            if ($null -ne $updateError)
            {
                $PSCmdlet.WriteError($updateError)
            }
        }
    }
}
