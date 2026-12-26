<#
    .SYNOPSIS
        Test for a Database Mail profile.

    .DESCRIPTION
        Check for a named profile on each SQL Server instance.
        A failed read reports an error and returns false. Use -ErrorAction Stop
        to distinguish a read failure from a missing profile.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .PARAMETER Name
        Specify the Database Mail profile name.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `System.Boolean`

        Returns true if the profile exists.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Test-SqlDscMailProfile -ServerObject $server -Name 'Operations'

        Check for the Operations profile.
#>
function Test-SqlDscMailProfile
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
            $item = Get-SqlDscMailProfile -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }

        return $null -ne $item
    }
}
