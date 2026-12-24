<#
    .SYNOPSIS
        Test for a server audit specification.

    .DESCRIPTION
        Check whether a named server audit specification exists. A failed
        lookup reports an error and returns false. Use -ErrorAction Stop
        to distinguish a failed lookup from a missing specification.

    .PARAMETER ServerObject
        Supply the connection from `Connect-SqlDscDatabaseEngine`.

    .PARAMETER Name
        Specify the name of the server audit specification.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Pipe one or more SQL Server connections to this command.

    .OUTPUTS
        `System.Boolean`

        Returns true if the specification exists on the input server.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Test-SqlDscAuditSpecification -ServerObject $server -Name 'Logins'

        Check whether Logins exists.
#>
function Test-SqlDscAuditSpecification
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
            $specification = Get-SqlDscAuditSpecification -ServerObject $ServerObject -Name $Name -ErrorAction 'Stop'

            return $null -ne $specification
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }
    }
}
