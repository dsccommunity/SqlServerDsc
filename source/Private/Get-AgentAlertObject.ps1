<#
    .SYNOPSIS
        Gets a SQL Agent Alert object from the JobServer.

    .DESCRIPTION
        Gets a SQL Agent Alert object from the JobServer based on the specified name.

    .PARAMETER ServerObject
        Specifies the SQL Server object.

    .PARAMETER Name
        Specifies the name of the SQL Agent Alert.

    .INPUTS
        None.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Agent.Alert`

        Returns the SQL Agent Alert object when an alert with the specified name is found, or $null if not found.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine
        Get-AgentAlertObject -ServerObject $serverObject -Name 'MyAlert'

        Gets the SQL Agent Alert named 'MyAlert'.
#>
function Get-AgentAlertObject
{
    [CmdletBinding()]
    [OutputType([Microsoft.SqlServer.Management.Smo.Agent.Alert])]
    param
    (
        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name
    )

    Write-Verbose -Message ($script:localizedData.Get_AgentAlertObject_GettingAlert -f $Name)

    try
    {
        # Invoke the getters as methods so PowerShell propagates read failures.
        $jobServer = $ServerObject.get_JobServer()
        $alertCollection = $jobServer.get_Alerts()

        # Let SMO compare alert names according to the msdb collation.
        return $alertCollection.get_Item($Name)
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
