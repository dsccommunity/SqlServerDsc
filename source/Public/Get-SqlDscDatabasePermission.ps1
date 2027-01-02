<#
    .SYNOPSIS
        Returns explicit permissions in one SQL Server database.

    .DESCRIPTION
        Returns the explicit database-level permissions visible to the connected
        account. Omit Name to get assignments for all visible principals, or
        specify Name to get assignments for one principal.

    .PARAMETER ServerObject
        Specifies the SQL Server connection object. This parameter accepts
        pipeline input.

    .PARAMETER DatabaseName
        Specifies the database name.

    .PARAMETER Name
        Specifies the name of the database principal. Omit Name to get
        assignments for all visible principals in the selected database.

    .PARAMETER Refresh
        Refreshes the database's Users, Roles, and ApplicationRoles collections
        before checking if the principal exists. This parameter requires Name.
        Use Refresh if principals could have changed since ServerObject was
        created.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Accepts input via the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]`

        Returns permission records with the grantee, permission type, and state
        of each assignment.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscDatabasePermission -ServerObject $serverInstance -DatabaseName 'Sales'

        Get the explicit database permissions for all visible principals in
        the Sales database.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $serverInstance | Get-SqlDscDatabasePermission -DatabaseName 'Sales'

        Get the explicit database permissions in the Sales database over a
        connection supplied through the pipeline.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscDatabasePermission -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal'

        Get the permissions for the principal 'MyPrincipal'.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscDatabasePermission -ServerObject $serverInstance -DatabaseName 'MyDatabase' -Name 'MyPrincipal' -Refresh

        Get the permissions for the principal 'MyPrincipal'. The database's principal
        collections are refreshed before testing if the principal exists.

    .NOTES
        A missing database or principal produces a non-terminating error and no
        output. A named lookup treats fixed database roles such as db_datareader
        as missing principals. Use -ErrorAction Stop to catch these errors.
        Failures while reading permissions terminate the command.

        Metadata visibility depends on the account that connects to SQL Server.
        The command reads database-level assignments. It does not read object-level
        assignments or calculate effective access from role membership or implicit
        permissions.

    .LINK
        https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-database-permissions-transact-sql
#>
function Get-SqlDscDatabasePermission
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [CmdletBinding(DefaultParameterSetName = 'AllPrincipals')]
    [OutputType([Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]])]
    param
    (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true, Position = 1)]
        [System.String]
        $DatabaseName,

        [Parameter(Mandatory = $true, Position = 2, ParameterSetName = 'ByName')]
        [System.String]
        $Name,

        [Parameter(ParameterSetName = 'ByName')]
        [System.Management.Automation.SwitchParameter]
        $Refresh
    )

    # cSpell: ignore GSDDP
    process
    {
        $getSqlDscDatabasePermissionResult = $null

        try
        {
            $databaseCollection = $ServerObject.PSObject.Properties['Databases'].get_Value()
            $sqlDatabaseObject = $databaseCollection.get_Item($DatabaseName)
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($sqlDatabaseObject)
        {
            if ($PSCmdlet.ParameterSetName -eq 'AllPrincipals')
            {
                try
                {
                    return $sqlDatabaseObject.EnumDatabasePermissions()
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }

            $testSqlDscIsDatabasePrincipalParameters = @{
                ServerObject      = $ServerObject
                DatabaseName      = $DatabaseName
                Name              = $Name
                ExcludeFixedRoles = $true
            }

            if ($Refresh.IsPresent)
            {
                $testSqlDscIsDatabasePrincipalParameters.Refresh = $true
            }

            try
            {
                $isDatabasePrincipal = Test-SqlDscIsDatabasePrincipal @testSqlDscIsDatabasePrincipalParameters -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if ($isDatabasePrincipal)
            {
                try
                {
                    $getSqlDscDatabasePermissionResult = $sqlDatabaseObject.EnumDatabasePermissions($Name)
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
            else
            {
                $missingPrincipalMessage = $script:localizedData.DatabasePermission_MissingPrincipal -f $Name, $DatabaseName

                Write-Error -Message $missingPrincipalMessage -Category 'InvalidOperation' -ErrorId 'GSDDP0001' -TargetObject $Name
                return
            }
        }
        else
        {
            $missingDatabaseMessage = $script:localizedData.DatabasePermission_MissingDatabase -f $DatabaseName
            Write-Verbose -Message $missingDatabaseMessage

            $errorParameters = @{
                Exception     = [SqlDatabaseNotFoundException]::new($missingDatabaseMessage)
                ErrorId       = 'GSDDP0002'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $DatabaseName
            }

            Write-Error -ErrorRecord (New-ErrorRecord @errorParameters)
            return
        }

        return [Microsoft.SqlServer.Management.Smo.DatabasePermissionInfo[]] $getSqlDscDatabasePermissionResult
    }
}
