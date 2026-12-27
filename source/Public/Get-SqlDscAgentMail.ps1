<#
    .SYNOPSIS
        Read SQL Server Agent mail settings.

    .DESCRIPTION
        Read the configured mail type and Database Mail profile for SQL Server Agent.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Agent.JobServer`

        Returns the refreshed SQL Server Agent object.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscAgentMail -ServerObject $server | Select-Object -Property AgentMailType, DatabaseMailProfile

        Show the SQL Server Agent profile.
#>
function Get-SqlDscAgentMail
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Agent.JobServer])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject
    )

    process
    {
        try
        {
            $agent = $ServerObject.JobServer
            $agent.Refresh()
            return $agent
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }
    }
}
