<#
    .SYNOPSIS
        Create a server audit specification.

    .DESCRIPTION
        Create a specification for an existing server audit. The command
        leaves the audit itself unchanged. Each audit can have one server
        audit specification. If enabling fails, the new specification remains
        available. Check it before retrying with `Enable-SqlDscAuditSpecification`.

    .PARAMETER ServerObject
        Supply the connection from `Connect-SqlDscDatabaseEngine`.

    .PARAMETER Name
        Specify the name of the server audit specification.

    .PARAMETER AuditName
        Specify an existing server audit that has no server audit specification.

    .PARAMETER ActionGroups
        Specify one or more SMO action group names, such as FailedLoginGroup.

    .PARAMETER Enabled
        Enable the new specification. Omit this switch or specify
        `-Enabled:$false` to create a disabled specification.

    .PARAMETER Force
        Suppress confirmation prompts. This switch does not replace an object.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        New-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -AuditName 'Security' -ActionGroups FailedLoginGroup

        Create a disabled specification.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $groups = @('FailedLoginGroup', 'SuccessfulLoginGroup')
        New-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -AuditName 'Security' -ActionGroups $groups -Enabled -Force

        Record login events if the Security audit is enabled.
#>
function New-SqlDscAuditSpecification
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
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

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $AuditName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [ValidateScript({
            $_ -like '*Group' -and $_ -in [System.Enum]::GetNames([Microsoft.SqlServer.Management.Smo.AuditActionType])
        })]
        [System.String[]]
        $ActionGroups,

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
            $audit = Get-SqlDscAudit -ServerObject $ServerObject -Name $AuditName -Refresh -ErrorAction 'Stop'
            $nameExists = Test-SqlDscAuditSpecification -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'

            # The existence check refreshes the collection. SQL Server also enforces
            # the one-specification limit if another session creates one later.
            $hasConflict = $nameExists -or
                $ServerObject.ServerAuditSpecifications.Where({ $_.Guid -eq $audit.Guid }, 'First').Count -gt 0
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($hasConflict)
        {
            $message = $script:localizedData.New_SqlDscAuditSpecification_Conflict -f $Name, $AuditName
            $errorParameters = @{
                Exception     = New-Exception -Message $message
                ErrorId       = 'NSDAS0004'
                ErrorCategory = 'ResourceExists'
                TargetObject  = $Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.New_SqlDscAuditSpecification_ShouldProcessDescription -f $Name, $ServerObject.Name
        $confirmationMessage = $script:localizedData.New_SqlDscAuditSpecification_ShouldProcessConfirmation -f $Name
        $captionMessage = $script:localizedData.New_SqlDscAuditSpecification_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $groups = $ActionGroups | Sort-Object -Unique -ErrorAction 'Stop'
                $specification = [Microsoft.SqlServer.Management.Smo.ServerAuditSpecification]::new($ServerObject, $Name)
                $specification.AuditName = $audit.Name

                foreach ($group in $groups)
                {
                    $detail = [Microsoft.SqlServer.Management.Smo.AuditSpecificationDetail]::new(
                        [Microsoft.SqlServer.Management.Smo.AuditActionType] $group
                    )

                    $specification.AddAuditSpecificationDetail($detail)
                }

                $specification.Create()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }

            if ($Enabled.IsPresent)
            {
                try
                {
                    $specification | Enable-SqlDscAuditSpecification -Confirm:$false -ErrorAction 'Stop'
                }
                catch
                {
                    $message = $script:localizedData.New_SqlDscAuditSpecification_EnableFailed -f $Name, $audit.Name, ($groups -join ', '), $_
                    $details = [System.Management.Automation.ErrorDetails]::new($message)

                    if ($null -ne $_.ErrorDetails)
                    {
                        $details.RecommendedAction = $_.ErrorDetails.RecommendedAction
                    }

                    $_.ErrorDetails = $details
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
        }
    }
}
