<#
    .SYNOPSIS
        Create a Database Mail account.

    .DESCRIPTION
        Create the sender and configure its SMTP server. If SMTP setup fails,
        use Get-SqlDscMailAccount and Set-SqlDscMailServer to complete setup.
        Add the account to a profile separately.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify a unique account name.

    .PARAMETER EmailAddress
        Specify the sender address.

    .PARAMETER MailServerName
        Specify the SMTP host name.

    .PARAMETER DisplayName
        Specify the display name for the sender.

    .PARAMETER ReplyToAddress
        Specify the address for replies.

    .PARAMETER Description
        Specify the description. Use an empty string to clear it.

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
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        New-SqlDscMailAccount -ServerObject $server -Name Alerts -EmailAddress alerts@example.org -MailServerName smtp.example.org

        Create an account for anonymous SMTP.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $settings = @{
            EnableSsl      = $true
            Authentication = 'Basic'
            SmtpCredential = Get-Credential
        }
        New-SqlDscMailAccount -ServerObject $server -Name Alerts -EmailAddress alerts@example.org -MailServerName smtp.example.org @settings -Force

        Create an account with encrypted SMTP and Basic authentication.
#>
function New-SqlDscMailAccount
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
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
        $EmailAddress,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $MailServerName,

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
                Exception     = New-Exception -Message ($script:localizedData.New_SqlDscMailAccount_InvalidAuthentication)
                ErrorId       = 'NSDMA0001'
                ErrorCategory = 'InvalidArgument'
                TargetObject  = $Authentication
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.New_SqlDscMailAccount_ShouldProcessDescription -f $Name, $ServerObject.Name
        $confirmationMessage = $script:localizedData.New_SqlDscMailAccount_ShouldProcessConfirmation -f $Name, $ServerObject.Name
        $captionMessage = $script:localizedData.New_SqlDscMailAccount_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $item = [Microsoft.SqlServer.Management.Smo.Mail.MailAccount]::new($ServerObject.Mail, $Name)
                $item.EmailAddress = $EmailAddress

                if ($PSBoundParameters.ContainsKey('DisplayName'))
                {
                    $item.DisplayName = $DisplayName
                }

                if ($PSBoundParameters.ContainsKey('ReplyToAddress'))
                {
                    $item.ReplyToAddress = $ReplyToAddress
                }

                if ($PSBoundParameters.ContainsKey('Description'))
                {
                    $item.Description = $Description
                }

                $item.Create()

                $settings = @{
                    MailAccount    = $item
                    MailServerName = $MailServerName
                    Force          = $true
                    ErrorAction    = 'Stop'
                }

                foreach ($parameter in @('TcpPort', 'EnableSsl', 'Authentication', 'SmtpCredential'))
                {
                    if ($PSBoundParameters.ContainsKey($parameter))
                    {
                        $settings[$parameter] = $PSBoundParameters[$parameter]
                    }
                }

                Set-SqlDscMailServer @settings
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
