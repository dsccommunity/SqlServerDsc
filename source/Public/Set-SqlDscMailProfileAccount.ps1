<#
    .SYNOPSIS
        Change the order of a Database Mail profile account.

    .DESCRIPTION
        Change only the specified link. Both objects must already exist.
        This command preserves the account and all other links.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER ProfileName
        Specify the Database Mail profile name.

    .PARAMETER AccountName
        Specify the Database Mail account name.

    .PARAMETER SequenceNumber
        Specify the position of this account in the failover order.

    .PARAMETER Force
        Suppress confirmation unless you specify -Confirm. WhatIf still applies.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        None.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Set-SqlDscMailProfileAccount -ServerObject $server -ProfileName Operations -AccountName Alerts -SequenceNumber 1 -Force

        Change the order of a Database Mail profile account.
#>
function Set-SqlDscMailProfileAccount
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

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 2147483647)]
        [System.Int32]
        $SequenceNumber,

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
                Exception     = New-Exception -Message ($script:localizedData.Set_SqlDscMailProfileAccount_MissingObject -f $ProfileName, $AccountName)
                ErrorId       = 'SSDMPA0001'
                ErrorCategory = 'ObjectNotFound'
                TargetObject  = $ProfileName
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        $descriptionMessage = $script:localizedData.Set_SqlDscMailProfileAccount_ShouldProcessDescription -f $ProfileName, $AccountName
        $confirmationMessage = $script:localizedData.Set_SqlDscMailProfileAccount_ShouldProcessConfirmation -f $ProfileName, $AccountName
        $captionMessage = $script:localizedData.Set_SqlDscMailProfileAccount_ShouldProcessCaption

        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            try
            {
                # SMO exposes only AddAccount and RemoveAccount. Update the existing link in place.
                $query = 'EXEC dbo.sysmail_update_profileaccount_sp @profile_id={0}, @account_id={1}, @sequence_number={2}' -f @(
                    [System.Int32] $mailProfile.ID
                    [System.Int32] $account.ID
                    $SequenceNumber
                )

                Invoke-SqlDscQuery -ServerObject $ServerObject -DatabaseName 'msdb' -Query $query -Confirm:$false -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }
    }
}
