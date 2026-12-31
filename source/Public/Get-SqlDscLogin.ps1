<#
    .SYNOPSIS
        Gets SQL Server logins.

    .DESCRIPTION
        Retrieves login objects from a SQL Server Database Engine instance. Specify -Name
        to return a specific login, or omit -Name to return all logins. Use -Refresh to
        refresh the login collection before retrieval.

        If the named login is missing, the command emits zero objects and reports
        a non-terminating error. Use -ErrorAction SilentlyContinue when absence is expected.

    .PARAMETER ServerObject
            Specifies the current server connection object.
    .PARAMETER Name
        Specifies the name of the server login to get.

    .PARAMETER Refresh
        Specifies that the **ServerObject** logins should be refreshed before
        trying to get the login object. This is helpful when logins might have
        been modified outside of the **ServerObject**, for example through T-SQL.
        On instances with a large number of logins, consider ensuring the
        **ServerObject** is recent enough.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Get-SqlDscLogin -Name 'MyLogin'

        Get the login named **MyLogin**.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts input via the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Login`

        Returns a single Login object when the Name parameter is specified and a
        match is found.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Login[]`

        Returns an array of Login objects when the Name parameter is not specified
        (returns all logins) or when multiple matches are found.
#>
function Get-SqlDscLogin
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Login[]])]
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter()]
        [System.String]
        $Name,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Refresh
    )

    process
    {
        try
        {
            # Invoke the getter explicitly so that a read failure reaches catch.
            $loginCollection = $ServerObject.PSObject.Properties['Logins'].get_Value()
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($Refresh.IsPresent)
        {
            Write-Verbose -Message ($script:localizedData.Login_Get_RefreshingLogins -f $ServerObject.InstanceName)

            # Make sure the logins are up-to-date to get any newly created logins.
            try
            {
                $loginCollection.Refresh()
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }
        }

        $loginObject = @()

        if ($PSBoundParameters.ContainsKey('Name'))
        {
            Write-Verbose -Message ($script:localizedData.Login_Get_RetrievingByName -f $Name, $ServerObject.InstanceName)

            try
            {
                # Use the SMO indexer to preserve the instance collation and lookup errors.
                $loginObject = $loginCollection.get_Item($Name)
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if (-not $loginObject)
            {
                $missingLoginMessage = $script:localizedData.Login_Get_Missing -f $Name

                $writeErrorParameters = @{
                    Message      = $missingLoginMessage
                    Category     = 'ObjectNotFound'
                    ErrorId      = 'GSDL0001' # cspell: disable-line
                    TargetObject = $Name
                }

                Write-Error @writeErrorParameters
                return
            }
        }
        else
        {
            Write-Verbose -Message ($script:localizedData.Login_Get_ReturningAllLogins -f $ServerObject.InstanceName)

            $loginObject = $loginCollection
        }

        return [Microsoft.SqlServer.Management.Smo.Login[]] $loginObject
    }
}
