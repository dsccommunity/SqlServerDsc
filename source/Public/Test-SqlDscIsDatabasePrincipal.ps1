<#
    .SYNOPSIS
        Returns whether the database principal exist.

    .DESCRIPTION
        Returns whether the database principal exist.

    .PARAMETER ServerObject
        Specifies current server connection object.

    .PARAMETER DatabaseName
        Specifies the SQL database name.

    .PARAMETER Name
        Specifies the name of the database principal.

    .PARAMETER ExcludeUsers
        Specifies that database users should not be evaluated.

    .PARAMETER ExcludeRoles
        Specifies that database roles should not be evaluated for the specified
        name. This will also exclude fixed roles.

    .PARAMETER ExcludeFixedRoles
        Specifies that fixed roles should not be evaluated for the specified name.

    .PARAMETER ExcludeApplicationRoles
        Specifies that fixed application roles should not be evaluated for the
        specified name.

    .PARAMETER Refresh
        Specifies that the database's principal collections (Users, Roles, and
        ApplicationRoles) should be refreshed before testing if the principal exists.
        This is helpful when principals could have been modified outside of the
        **ServerObject**, for example through T-SQL. But on databases with a large
        amount of principals it might be better to make sure the **ServerObject**
        is recent enough. When exclude parameters are specified (e.g., **ExcludeUsers**,
        **ExcludeRoles**, **ExcludeApplicationRoles**), only the collections that will
        be used are refreshed to improve performance.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts input via the pipeline.

    .OUTPUTS
        `System.Boolean`

        Returns the output object.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Test-SqlDscIsDatabasePrincipal -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal'

        Returns $true if the principal exist in the database, if not $false is returned.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Test-SqlDscIsDatabasePrincipal -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -ExcludeUsers

        Returns $true if the principal exist in the database and is not a user, if not $false is returned.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Test-SqlDscIsDatabasePrincipal -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -ExcludeRoles

        Returns $true if the principal exist in the database and is not a role, if not $false is returned.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Test-SqlDscIsDatabasePrincipal -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -ExcludeFixedRoles

        Returns $true if the principal exist in the database and is not a fixed role, if not $false is returned.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Test-SqlDscIsDatabasePrincipal -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -ExcludeApplicationRoles

        Returns $true if the principal exist in the database and is not a application role, if not $false is returned.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Test-SqlDscIsDatabasePrincipal -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -Refresh

        Returns $true if the principal exist in the database, if not $false is returned.
        The database's principal collections are refreshed before testing.
#>
function Test-SqlDscIsDatabasePrincipal
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [System.String]
        $DatabaseName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ExcludeUsers,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ExcludeRoles,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ExcludeFixedRoles,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ExcludeApplicationRoles,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Refresh
    )

    process
    {
        try
        {
            # Invoke the getter and indexer as methods to preserve read failures.
            $databaseCollection = $ServerObject.PSObject.Properties['Databases'].get_Value()

            if ($Refresh.IsPresent)
            {
                $databaseCollection.Refresh()
            }

            $sqlDatabaseObject = $databaseCollection.get_Item($DatabaseName)
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }

        if (-not $sqlDatabaseObject)
        {
            $missingDatabaseMessage = $script:localizedData.IsDatabasePrincipal_DatabaseMissing -f $DatabaseName
            Write-Verbose -Message $missingDatabaseMessage

            $errorParameters = @{
                Exception     = [SqlDatabaseNotFoundException]::new($missingDatabaseMessage)
                ErrorId       = 'TSDISO0001'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $DatabaseName
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return $false
        }

        try
        {
            $principalExist = $false

            if (-not $ExcludeUsers.IsPresent)
            {
                $userCollection = $sqlDatabaseObject.PSObject.Properties['Users'].get_Value()

                if ($Refresh.IsPresent)
                {
                    $userCollection.Refresh()
                }

                if ($userCollection.get_Item($Name))
                {
                    $principalExist = $true
                }
            }

            if (-not $ExcludeRoles.IsPresent)
            {
                $roleCollection = $sqlDatabaseObject.PSObject.Properties['Roles'].get_Value()

                if ($Refresh.IsPresent)
                {
                    $roleCollection.Refresh()
                }

                $role = $roleCollection.get_Item($Name)

                if ($role -and (-not $ExcludeFixedRoles.IsPresent -or -not $role.PSObject.Properties['IsFixedRole'].get_Value()))
                {
                    $principalExist = $true
                }
            }

            if (-not $ExcludeApplicationRoles.IsPresent)
            {
                $applicationRoleCollection = $sqlDatabaseObject.PSObject.Properties['ApplicationRoles'].get_Value()

                if ($Refresh.IsPresent)
                {
                    $applicationRoleCollection.Refresh()
                }

                if ($applicationRoleCollection.get_Item($Name))
                {
                    $principalExist = $true
                }
            }
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return $false
        }

        if (-not $principalExist)
        {
            Write-Verbose -Message ($script:localizedData.Test_IsDatabasePrincipal_NoMatch -f $Name, $DatabaseName)
        }

        return $principalExist
    }
}
