<#
    .SYNOPSIS
        Get databases from a SQL Server Database Engine instance.

    .DESCRIPTION
        This command gets one or more databases from a SQL Server Database Engine instance.
        If no name is specified, all databases are returned.

        If the named database is missing, the command reports a non-terminating
        error and returns no object. Use -ErrorAction SilentlyContinue when absence is
        expected. A failed lookup terminates a direct call without **Refresh**.
        By default, with pipeline input or **Refresh**, the command reports the
        failure and skips the affected server.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER Name
        Specifies the name of the database to get. If not specified, all
        databases are returned.

    .PARAMETER Refresh
        Refreshes the database collection and each database that the command
        returns. For accessible databases, the command also refreshes the
        filegroups, full-text catalogs, and their properties. Use this
        parameter after a change through another connection. Specify **Name**
        to limit the additional queries to one database.

        If the full-text catalog refresh fails, the command returns the
        database with a warning. The catalog properties can be out of date.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Get-SqlDscDatabase

        Get all databases from the instance.

    .EXAMPLE
        $serverObject = Connect-SqlDscDatabaseEngine -InstanceName 'MyInstance'
        $serverObject | Get-SqlDscDatabase -Name 'MyDatabase'

        Get the database named **MyDatabase**.

    .EXAMPLE
        $database = $serverObject | Get-SqlDscDatabase -Name 'MyDatabase' -Refresh
        $database.FileGroups['UserData'].IsDefault

        Check if **UserData** is the default filegroup after a change through
        another connection.

    .EXAMPLE
        $database = $serverObject | Get-SqlDscDatabase -Name 'MyDatabase' -Refresh
        $database.FullTextCatalogs['MyCatalog'].IsDefault

        Check if `MyCatalog` is the default full-text catalog after a change
        through another connection.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts input via the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.Database[]`

        Returns one or more database objects from the SQL Server instance.
#>
function Get-SqlDscDatabase
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType([Microsoft.SqlServer.Management.Smo.Database[]])]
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
        $getByName = $PSBoundParameters.ContainsKey('Name')

        try
        {
            # Invoke the property getter as a method so PowerShell propagates read failures.
            $databaseCollection = $ServerObject.PSObject.Properties['Databases'].get_Value()

            if ($Refresh.IsPresent)
            {
                $databaseCollection.Refresh()
            }

            Write-Verbose -Message ($script:localizedData.Database_Get -f $ServerObject.InstanceName)

            if ($getByName)
            {
                # Preserve indexer failures and use the SQL Server collation for the lookup.
                $databaseObject = $databaseCollection.get_Item($Name)
            }
        }
        catch
        {
            if (-not ($MyInvocation.ExpectingInput -or $Refresh.IsPresent))
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            $PSCmdlet.WriteError($_)
            return
        }

        if ($getByName)
        {
            if (-not $databaseObject)
            {
                Write-Verbose -Message ($script:localizedData.Database_NotFound -f $Name)

                $missingDatabaseMessage = $script:localizedData.Database_NotFound -f $Name

                $writeErrorParameters = @{
                    Message      = $missingDatabaseMessage
                    Category     = 'ObjectNotFound'
                    ErrorId      = 'GSDD0001' # cspell: disable-line
                    TargetObject = $Name
                }

                Write-Error @writeErrorParameters
                return
            }

            Write-Verbose -Message ($script:localizedData.Database_Found -f $Name)
        }
        else
        {
            Write-Verbose -Message ($script:localizedData.Database_GetAll)

            $databaseObject = $databaseCollection
        }

        if (-not $Refresh.IsPresent)
        {
            return [Microsoft.SqlServer.Management.Smo.Database[]] $databaseObject
        }

        $refreshedDatabases = [System.Collections.Generic.List[Microsoft.SqlServer.Management.Smo.Database]]::new()

        foreach ($database in $databaseObject)
        {
            try
            {
                $database.Refresh()
                $isAccessible = $database.get_IsAccessible()

                # Database.Refresh() leaves cached properties of child objects unchanged.
                if ($isAccessible)
                {
                    # Use the property getter explicitly so that its exception reaches catch.
                    $fileGroups = $database.PSObject.Properties['FileGroups'].get_Value()
                    $fileGroups.Refresh($true)
                }
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                continue
            }

            # A catalog read failure must not block other database operations.
            if ($isAccessible)
            {
                try
                {
                    $fullTextCatalogs = $database.PSObject.Properties['FullTextCatalogs'].get_Value()
                    $fullTextCatalogs.Refresh($true)
                }
                catch
                {
                    Write-Warning -Message (
                        $script:localizedData.Database_FullTextCatalogRefreshFailed -f $database.Name, $_.Exception.GetBaseException().Message
                    )
                }
            }

            $refreshedDatabases.Add($database)
        }

        return $refreshedDatabases.ToArray()
    }
}
