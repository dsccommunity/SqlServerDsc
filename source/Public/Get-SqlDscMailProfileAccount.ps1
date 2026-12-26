<#
    .SYNOPSIS
        Read a Database Mail profile account.

    .DESCRIPTION
        List profile links. A missing profile, account or link returns no object.
        Use -ErrorAction Stop to stop on a failed read.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER ProfileName
        Specify the Database Mail profile name. Omit it to search all profiles.

    .PARAMETER AccountName
        Specify the Database Mail account name. Omit it to include all accounts.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `System.Data.DataRow`

        Returns each link with MailProfileName, MailAccountName and SequenceNumber.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailProfileAccount -ServerObject $server

        List all profile links.

    .EXAMPLE
        Get-SqlDscMailProfileAccount -ServerObject $server -ProfileName Operations

        List all accounts in the Operations profile.

    .EXAMPLE
        Get-SqlDscMailProfileAccount -ServerObject $server -AccountName Alerts

        List the profiles that use the Alerts account.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailProfileAccount -ServerObject $server -ProfileName Operations -AccountName Alerts

        Read a Database Mail profile account.
#>
function Get-SqlDscMailProfileAccount
{
    [CmdletBinding()]
    [OutputType([System.Data.DataRow])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ProfileName,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $AccountName
    )

    process
    {
        try
        {
            $profileFilter = @{}
            $accountFilter = @{}

            if ($ProfileName)
            {
                $profileFilter.Name = $ProfileName
            }

            if ($AccountName)
            {
                $accountFilter.Name = $AccountName
            }

            $profiles = Get-SqlDscMailProfile -ServerObject $ServerObject @profileFilter -ErrorAction 'Stop'
            $accounts = Get-SqlDscMailAccount -ServerObject $ServerObject @accountFilter -ErrorAction 'Stop'
            $namesById = @{}

            foreach ($account in $accounts)
            {
                $namesById[$account.ID] = $account.Name
            }

            foreach ($mailProfile in $profiles)
            {
                foreach ($row in $mailProfile.EnumAccounts().Rows)
                {
                    if ($namesById.ContainsKey($row.AccountID))
                    {
                        $row | Add-Member -NotePropertyMembers @{
                            MailProfileName = $mailProfile.Name
                            MailAccountName = $namesById[$row.AccountID]
                        } -Force -PassThru -ErrorAction 'Stop'
                    }
                }
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }
    }
}
