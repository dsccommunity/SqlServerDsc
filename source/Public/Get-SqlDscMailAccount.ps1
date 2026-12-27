<#
    .SYNOPSIS
        Get a Database Mail account.

    .DESCRIPTION
        Read the current accounts. An unknown name returns no object.
        Use -ErrorAction Stop to stop on a failed read.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify the Database Mail account name. Omit it to list all accounts.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Mail.MailAccount`

        Returns one object for each matching account.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailAccount -ServerObject $server

        List the accounts.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailAccount -ServerObject $server -Name 'Alerts'

        Get the Alerts account.
#>
function Get-SqlDscMailAccount
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Mail.MailAccount])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name
    )

    process
    {
        try
        {
            $collection = $ServerObject.Mail.Accounts
            $collection.Refresh()

            if ($PSBoundParameters.ContainsKey('Name'))
            {
                $items = $collection.get_Item($Name)
            }
            else
            {
                $items = @($collection)
            }

            foreach ($item in $items)
            {
                $item.Refresh()
                $item
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }
    }
}
