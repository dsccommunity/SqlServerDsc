<#
    .SYNOPSIS
        Read a Database Mail profile account.

    .DESCRIPTION
        Read a profile link. A missing profile, account or link returns no object.
        Use -ErrorAction Stop to stop on a failed read.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER ProfileName
        Specify the Database Mail profile name.

    .PARAMETER AccountName
        Specify the Database Mail account name.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `System.Data.DataRow`

        Returns the matching link with its sequence number.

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

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ProfileName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $AccountName
    )

    process
    {
        try
        {
            $mailProfile = Get-SqlDscMailProfile -ServerObject $ServerObject -Name $ProfileName -ErrorAction 'Stop'
            $account = Get-SqlDscMailAccount -ServerObject $ServerObject -Name $AccountName -ErrorAction 'Stop'

            if ($null -ne $mailProfile -and $null -ne $account)
            {
                foreach ($row in $mailProfile.EnumAccounts().Rows)
                {
                    if ($row.AccountID -eq $account.ID)
                    {
                        return $row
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
