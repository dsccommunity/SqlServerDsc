<#
    .SYNOPSIS
        Create a Database Mail profile.

    .DESCRIPTION
        Create an empty profile without granting public access.
        Use Set-SqlDscMailProfile to grant public access.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify the new profile name.

    .PARAMETER Description
        Specify the description. Use an empty string to clear it.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        New-SqlDscMailProfile -ServerObject $server -Name Operations -Description 'Operations alerts' -Force

        Create a private profile.
#>
function New-SqlDscMailProfile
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
        $descriptionMessage = $script:localizedData.New_SqlDscMailProfile_ShouldProcessDescription -f $Name, $ServerObject.Name
        $confirmationMessage = $script:localizedData.New_SqlDscMailProfile_ShouldProcessConfirmation -f $Name, $ServerObject.Name
        $captionMessage = $script:localizedData.New_SqlDscMailProfile_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $item = [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]::new($ServerObject.Mail, $Name)

                if ($PSBoundParameters.ContainsKey('Description'))
                {
                    $item.Description = $Description
                }

                $item.Create()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
