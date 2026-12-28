<#
    .SYNOPSIS
        Test for a Database Mail account.

    .DESCRIPTION
        Check for a named account on each SQL Server instance.
        A failed read reports an error and returns false. Use -ErrorAction Stop
        to distinguish a read failure from a missing account.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify the Database Mail account name.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `System.Boolean`

        Returns true if the account exists.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Test-SqlDscMailAccount -ServerObject $server -Name 'Alerts'

        Check for the Alerts account.
#>
function Test-SqlDscMailAccount
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Name
    )

    process
    {
        try
        {
            $item = Get-SqlDscMailAccount -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }

        return $null -ne $item
    }
}
