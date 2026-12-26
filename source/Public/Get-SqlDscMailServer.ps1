<#
    .SYNOPSIS
        Get the SMTP server for a Database Mail account.

    .DESCRIPTION
        Read the endpoint, port, encryption and authentication settings.
        Each Database Mail account must have one SMTP server.

    .PARAMETER MailAccount
        Supply an account from Get-SqlDscMailAccount.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailAccount`

        Supply an account from Get-SqlDscMailAccount.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailServer`

        Returns the SMTP server for the account.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $account = Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'
        Get-SqlDscMailServer -MailAccount $account

        Read the SMTP settings for Alerts.
#>
function Get-SqlDscMailServer
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Mail.MailServer])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]
        $MailAccount
    )

    process
    {
        try
        {
            $servers = $MailAccount.MailServers
            $servers.Refresh()
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($servers.Count -ne 1)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Get_SqlDscMailServer_InvalidServerCount -f $MailAccount.Name)
                ErrorId       = 'GSDMS0001'
                ErrorCategory = 'InvalidData'
                TargetObject  = $MailAccount.Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        try
        {
            $endpoint = $servers[0]
            $endpoint.Refresh()
            return $endpoint
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }
    }
}
