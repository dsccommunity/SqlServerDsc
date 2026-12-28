<#
    .SYNOPSIS
        Remove a server audit specification.

    .DESCRIPTION
        Disable and remove the named specification. Keep the associated
        server audit. If the specification is absent, skip the operation.
        If removal fails or you cancel it, the command tries to restore
        the previous enabled state if the specification still exists.
        After an abrupt process exit, check the specification manually.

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
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $specification)
        {
            return
        }

        $descriptionMessage = $script:localizedData.Remove_SqlDscAuditSpecification_ShouldProcessDescription -f $Name, $ServerObject.Name
        $confirmationMessage = $script:localizedData.Remove_SqlDscAuditSpecification_ShouldProcessConfirmation -f $Name
        $captionMessage = $script:localizedData.Remove_SqlDscAuditSpecification_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $specification.Refresh()
                $wasEnabled = $specification.Enabled
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }

            $removalError = $null
            $removed = $false
            $stopping = $false

            try
            {
                if ($wasEnabled)
                {
                    $specification | Disable-SqlDscAuditSpecification -Confirm:$false -ErrorAction 'Stop'
                }

                $specification.Drop()
                $removed = $true
            }
            catch
            {
                $stopping = $PSCmdlet.Stopping
                $removalError = $_
            }
            finally
            {
                if ($wasEnabled -and -not $removed)
                {
                    try
                    {
                        # SQL Server can complete the drop before the caller receives an error.
                        $ServerObject.ServerAuditSpecifications.Refresh()
                        $remaining = $ServerObject.ServerAuditSpecifications.get_Item($Name)

                        if ($null -ne $remaining)
                        {
                            # Enable refreshes the specification and skips it if it is already enabled.
                            $remaining | Enable-SqlDscAuditSpecification -Confirm:$false -ErrorAction 'Stop'
                        }
                    }
                    catch
                    {
                        $interrupted = $stopping -or $null -eq $removalError

                        if ($null -eq $removalError)
                        {
                            $removalError = $_
                            $message = $script:localizedData.Remove_SqlDscAuditSpecification_Interrupted -f $Name, $_
                        }
                        else
                        {
                            $message = $script:localizedData.Remove_SqlDscAuditSpecification_RestoreFailed -f $removalError, $Name, $_
                        }

                        $details = [System.Management.Automation.ErrorDetails]::new($message)

                        if ($null -ne $removalError.ErrorDetails)
                        {
                            $details.RecommendedAction = $removalError.ErrorDetails.RecommendedAction
                        }

                        $removalError.ErrorDetails = $details

                        if (-not $interrupted)
                        {
                            $PSCmdlet.ThrowTerminatingError($removalError)
                        }

                        # ErrorAction Stop can discard errors during cancellation.
                        if ($ErrorActionPreference -eq 'Stop')
                        {
                            $PSCmdlet.WriteWarning($details.Message)
                        }

                        $PSCmdlet.WriteError($removalError)
                    }
                }
            }

            if ($null -ne $removalError -and -not $stopping)
            {
                $PSCmdlet.WriteError($removalError)
            }
        }
    }
}
