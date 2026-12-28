<#
    .SYNOPSIS
        Update a Database Mail sender.

    .DESCRIPTION
        Change only the specified sender properties. Use Set-SqlDscMailServer
        to change the SMTP endpoint or credentials.

    .PARAMETER MailAccount
        Supply an account from Get-SqlDscMailAccount.

    .PARAMETER EmailAddress
        Specify the sender address.

    .PARAMETER DisplayName
        Specify the display name for the sender.

    .PARAMETER ReplyToAddress
        Specify the address for replies.

    .PARAMETER Description
        Specify the description. Use an empty string to clear it.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailAccount`

        Supply an account from Get-SqlDscMailAccount.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $account = Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'
        Set-SqlDscMailAccount -MailAccount $account -DisplayName 'Server alerts' -Force

        Change the sender name and keep the SMTP credentials.
#>
function Set-SqlDscMailAccount
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]
        $MailAccount,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $EmailAddress,

        [Parameter()]
        [AllowEmptyString()]
        [System.String]
        $DisplayName,

        [Parameter()]
        [AllowEmptyString()]
        [System.String]
        $ReplyToAddress,

        [Parameter()]
        [AllowEmptyString()]
        [System.String]
        $Description,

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
            $MailAccount.Refresh()
            $endpoint = Get-SqlDscMailServer -MailAccount $MailAccount -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        $descriptionMessage = $script:localizedData.Set_SqlDscMailAccount_ShouldProcessDescription -f $MailAccount.Name
        $confirmationMessage = $script:localizedData.Set_SqlDscMailAccount_ShouldProcessConfirmation -f $MailAccount.Name
        $captionMessage = $script:localizedData.Set_SqlDscMailAccount_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                if ($PSBoundParameters.ContainsKey('EmailAddress'))
                {
                    $MailAccount.EmailAddress = $EmailAddress
                }

                if ($PSBoundParameters.ContainsKey('DisplayName'))
                {
                    $MailAccount.DisplayName = $DisplayName
                }

                if ($PSBoundParameters.ContainsKey('ReplyToAddress'))
                {
                    $MailAccount.ReplyToAddress = $ReplyToAddress
                }

                if ($PSBoundParameters.ContainsKey('Description'))
                {
                    $MailAccount.Description = $Description
                }

                # SMO scripts sender changes through the account's SMTP server.
                $endpoint.NoCredentialChange = $true
                $MailAccount.Alter()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
