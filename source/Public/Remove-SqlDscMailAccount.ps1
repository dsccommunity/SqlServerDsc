<#
    .SYNOPSIS
        Remove a Database Mail account.

    .DESCRIPTION
        Delete the supplied account. Remove profile links first.
        This command does not change SQL Server Agent settings.

    .PARAMETER MailAccount
        Supply an account from Get-SqlDscMailAccount.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailAccount`

        Supply an account from Get-SqlDscMailAccount.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $item = Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'
        Remove-SqlDscMailAccount -MailAccount $item -Force

        Delete the Alerts account.
#>
function Remove-SqlDscMailAccount
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]
        $MailAccount,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    begin
    {
        if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
        {
            $ConfirmPreference = 'None'
        }
    }

    process
    {
        try
        {
            $links = $MailAccount.GetAccountProfileNames()
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($links.Count -gt 0)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Remove_SqlDscMailAccount_Linked -f $MailAccount.Name)
                ErrorId       = 'RSDMA0001'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $MailAccount.Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.Remove_SqlDscMailAccount_ShouldProcessDescription -f $MailAccount.Name
        $confirmationMessage = $script:localizedData.Remove_SqlDscMailAccount_ShouldProcessConfirmation -f $MailAccount.Name
        $captionMessage = $script:localizedData.Remove_SqlDscMailAccount_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $MailAccount.Drop()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
