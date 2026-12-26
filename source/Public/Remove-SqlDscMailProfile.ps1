<#
    .SYNOPSIS
        Remove a Database Mail profile.

    .DESCRIPTION
        Delete the supplied profile. Remove profile links first.
        This command does not change SQL Server Agent settings.

    .PARAMETER MailProfile
        Supply a profile from Get-SqlDscMailProfile.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailProfile`

        Supply a profile from Get-SqlDscMailProfile.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        $item = Get-SqlDscMailProfile -ServerObject $server -Name 'Operations'
        Remove-SqlDscMailProfile -MailProfile $item -Force

        Delete the Operations profile.
#>
function Remove-SqlDscMailProfile
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Mail.MailProfile]
        $MailProfile,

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
            $links = $MailProfile.EnumAccounts().Rows
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($links.Count -gt 0)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Remove_SqlDscMailProfile_Linked -f $MailProfile.Name)
                ErrorId       = 'RSDMP0001'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $MailProfile.Name
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.Remove_SqlDscMailProfile_ShouldProcessDescription -f $MailProfile.Name
        $confirmationMessage = $script:localizedData.Remove_SqlDscMailProfile_ShouldProcessConfirmation -f $MailProfile.Name
        $captionMessage = $script:localizedData.Remove_SqlDscMailProfile_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $MailProfile.Drop()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
