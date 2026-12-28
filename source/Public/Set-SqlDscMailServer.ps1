<#
    .SYNOPSIS
        Update a Database Mail SMTP server.

    .DESCRIPTION
        Change the endpoint or authentication for one account. Supply Basic
        and a credential to rotate the password even if the user name is unchanged.
        Omit both parameters to preserve the stored credential.

    .PARAMETER MailAccount
        Supply an account from Get-SqlDscMailAccount.

    .PARAMETER MailServerName
        Specify the SMTP host name.

    .PARAMETER TcpPort
        Specify the SMTP port from 1 through 65535. The default on creation is 25.

    .PARAMETER EnableSsl
        Enable encrypted SMTP. Use -EnableSsl:$false to disable it.
        Omit it to keep the current setting. New accounts default to off.

    .PARAMETER Authentication
        Use Anonymous, Windows for the Database Engine service account, or Basic.
        Supply SmtpCredential only with Basic. Omit both to keep the current mode.
        New accounts use Anonymous if you omit both.

    .PARAMETER SmtpCredential
        Supply the SMTP user name and password with Authentication Basic only.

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
        Set-SqlDscMailServer -MailAccount $account -TcpPort 587 -EnableSsl -Force

        Use encrypted SMTP on port 587.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $account = Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'
        $credential = Get-Credential
        Set-SqlDscMailServer -MailAccount $account -Authentication Basic -SmtpCredential $credential -Force

        Set or rotate the SMTP password.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $account = Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'
        Set-SqlDscMailServer -MailAccount $account -Authentication Windows -Force

        Use the Database Engine service account.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $account = Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'
        Set-SqlDscMailServer -MailAccount $account -Authentication Anonymous -Force

        Remove SMTP authentication.
#>
function Set-SqlDscMailServer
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
        $MailServerName,

        [Parameter()]
        [ValidateRange(1, 65535)]
        [System.Int32]
        $TcpPort,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $EnableSsl,

        [Parameter()]
        [ValidateSet('Anonymous', 'Windows', 'Basic')]
        [System.String]
        $Authentication,

        [Parameter()]
        [ValidateNotNull()]
        [System.Management.Automation.PSCredential]
        $SmtpCredential,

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
        if (($Authentication -eq 'Basic') -ne ($null -ne $SmtpCredential))
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Set_SqlDscMailServer_InvalidAuthentication)
                ErrorId       = 'SSDMS0001'
                ErrorCategory = 'InvalidArgument'
                TargetObject  = $Authentication
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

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

        $descriptionMessage = $script:localizedData.Set_SqlDscMailServer_ShouldProcessDescription -f $MailAccount.Name
        $confirmationMessage = $script:localizedData.Set_SqlDscMailServer_ShouldProcessConfirmation -f $MailAccount.Name
        $captionMessage = $script:localizedData.Set_SqlDscMailServer_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                if ($MailServerName -and $endpoint.Name -ne $MailServerName)
                {
                    # Rename also scripts the authentication settings.
                    $endpoint.NoCredentialChange = $true
                    $endpoint.Rename($MailServerName)
                }

                if ($PSBoundParameters.ContainsKey('TcpPort'))
                {
                    $endpoint.Port = $TcpPort
                }

                if ($PSBoundParameters.ContainsKey('EnableSsl'))
                {
                    $endpoint.EnableSsl = $EnableSsl.IsPresent
                }

                $endpoint.NoCredentialChange = -not $Authentication

                if ($Authentication)
                {
                    $endpoint.UseDefaultCredentials = $Authentication -eq 'Windows'

                    # SetAccount and SetPassword write all pending settings immediately.
                    if ($Authentication -eq 'Basic')
                    {
                        $endpoint.SetAccount($SmtpCredential.UserName, $SmtpCredential.Password)
                    }
                    else
                    {
                        $endpoint.UserName = ''
                        $endpoint.SetPassword([System.String]::Empty)
                    }
                }
                elseif ($PSBoundParameters.ContainsKey('TcpPort') -or $PSBoundParameters.ContainsKey('EnableSsl'))
                {
                    $endpoint.Alter()
                }
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
