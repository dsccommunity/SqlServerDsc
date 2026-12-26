<#
    .SYNOPSIS
        Remove an account from a Database Mail profile.

    .DESCRIPTION
        Change only the specified link. Both objects must already exist.
        This command preserves the account and all other links.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER ProfileName
        Specify the Database Mail profile name.

    .PARAMETER AccountName
        Specify the Database Mail account name.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Remove-SqlDscMailProfileAccount -ServerObject $server -ProfileName Operations -AccountName Alerts -Force

        Remove an account from a Database Mail profile.
#>
function Remove-SqlDscMailProfileAccount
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
        $ProfileName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $AccountName,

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
            $mailProfile = Get-SqlDscMailProfile -ServerObject $ServerObject -Name $ProfileName -ErrorAction 'Stop'
            $account = Get-SqlDscMailAccount -ServerObject $ServerObject -Name $AccountName -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($null -eq $mailProfile -or $null -eq $account)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Remove_SqlDscMailProfileAccount_MissingObject -f $ProfileName, $AccountName)
                ErrorId       = 'RSDMPA0001'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $ProfileName
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.Remove_SqlDscMailProfileAccount_ShouldProcessDescription -f $ProfileName, $AccountName
        $confirmationMessage = $script:localizedData.Remove_SqlDscMailProfileAccount_ShouldProcessConfirmation -f $ProfileName, $AccountName
        $captionMessage = $script:localizedData.Remove_SqlDscMailProfileAccount_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                $mailProfile.RemoveAccount($account.Name)
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
