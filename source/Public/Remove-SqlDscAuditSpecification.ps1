<#
    .SYNOPSIS
        Remove a server audit specification.

    .DESCRIPTION
        Disable and remove the named specification. Keep the associated
        server audit. If the specification is absent, skip the operation.

    .PARAMETER ServerObject
        Supply the connection from `Connect-SqlDscDatabaseEngine`.

    .PARAMETER Name
        Specify the name of the server audit specification.

    .PARAMETER Force
        Suppress confirmation prompts. This switch does not replace an object.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Remove-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -WhatIf

        Preview removal of Logins.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Remove-SqlDscAuditSpecification -ServerObject $server -Name 'Logins' -Force

        Remove Logins without a prompt.
#>
function Remove-SqlDscAuditSpecification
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

            if ($null -eq $specification)
            {
                return
            }

            $descriptionMessage = $script:localizedData.Remove_SqlDscAuditSpecification_ShouldProcessDescription -f $Name, $ServerObject.Name
            $confirmationMessage = $script:localizedData.Remove_SqlDscAuditSpecification_ShouldProcessConfirmation -f $Name
            $captionMessage = $script:localizedData.Remove_SqlDscAuditSpecification_ShouldProcessCaption

            if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
            {
                $wasEnabled = $specification.Enabled

                if ($wasEnabled)
                {
                    $specification.Disable()
                }

                try
                {
                    $specification.Drop()
                }
                catch
                {
                    if ($wasEnabled)
                    {
                        $specification.Enable()
                    }

                    $PSCmdlet.WriteError($_)
                }
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
        }
    }
}
