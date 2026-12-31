<#
    .SYNOPSIS
        Returns explicit server permissions on a SQL Server instance.

    .DESCRIPTION
        Returns explicit server permissions for logins and server roles,
        including built-in principals. Specify a server alone to read the
        assignments for all principals visible to the caller. To read the
        assignments for one principal, specify the server and principal name
        or pass a Login or ServerRole object.

    .PARAMETER ServerObject
        Specifies the SQL Server connection object. This parameter accepts
        pipeline input. Omit Name to read permissions for all visible principals.
        When you omit Name, the connection object must have a nonblank server
        instance address.

    .PARAMETER Name
        Specifies the name of the SQL Server login or server role for which
        the permissions are returned. Specify ServerObject with Name.

    .PARAMETER PrincipalType
        Specifies the principal types to check. Valid values are 'Login'
        and 'Role'. This parameter requires Name. If omitted, the command
        checks both types.

    .PARAMETER Login
        Specifies the Login object for which the permissions are returned.
        This parameter accepts pipeline input.

    .PARAMETER ServerRole
        Specifies the ServerRole object for which the permissions are returned.
        This parameter accepts pipeline input.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Server object accepted from the pipeline.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Login`

        Login object accepted from the pipeline.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.ServerRole`

        ServerRole object accepted from the pipeline.

    .OUTPUTS
        `Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]`

        Returns server permission records that identify the grantee, permission
        type, and state of each assignment.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscServerPermission -ServerObject $serverInstance

        Get all explicit server permissions visible on the instance.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $serverInstance | Get-SqlDscServerPermission

        Get all visible server permission assignments from a server object
        passed through the pipeline.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscServerPermission -ServerObject $serverInstance -Name 'MyPrincipal'

        Get the permissions for the principal 'MyPrincipal'.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscServerPermission -ServerObject $serverInstance -Name 'sysadmin'

        Get the permissions for the server role 'sysadmin'.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscServerPermission -ServerObject $serverInstance -Name 'MyLogin' -PrincipalType 'Login'

        Get the permissions for the login 'MyLogin', only checking if it exists as a login.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        Get-SqlDscServerPermission -ServerObject $serverInstance -Name 'MyRole' -PrincipalType 'Role'

        Get the permissions for the server role 'MyRole', only checking if it exists as a role.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $principalTypes = @('Login', 'Role')
        Get-SqlDscServerPermission -ServerObject $serverInstance -Name 'MyPrincipal' -PrincipalType $principalTypes

        Get the permissions for 'MyPrincipal'. Check both logins and server roles.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $login = $serverInstance | Get-SqlDscLogin -Name 'MyLogin'
        Get-SqlDscServerPermission -Login $login

        Get the permissions for the login 'MyLogin' using a Login object.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $role = $serverInstance | Get-SqlDscRole -Name 'MyRole'
        $role | Get-SqlDscServerPermission

        Get the permissions for the server role 'MyRole' using a ServerRole object from the pipeline.

    .EXAMPLE
        $serverInstance = Connect-SqlDscDatabaseEngine
        $serverInstance | Get-SqlDscLogin | Get-SqlDscServerPermission

        Get the permissions for all logins from the pipeline.

    .NOTES
        A missing principal produces a non-terminating error and no output.
        Use -ErrorAction Stop to catch this error. Failures while reading
        permissions terminate the command.

        The Login or ServerRole object must come from the same SQL Server instance
        where the permissions will be retrieved.

        The account that connects to SQL Server determines which assignments
        are visible. This command does not calculate effective access from role
        membership or implicit permissions. The sys.server_permissions catalog
        omits the built-in permissions of fixed server roles.

    .LINK
        https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-permissions-transact-sql
#>
function Get-SqlDscServerPermission
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [CmdletBinding(DefaultParameterSetName = 'AllPrincipals')]
    [OutputType([Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'AllPrincipals')]
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ByName')]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByName')]
        [System.String]
        $Name,

        [Parameter(ParameterSetName = 'ByName')]
        [ValidateSet('Login', 'Role')]
        [System.String[]]
        $PrincipalType,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'Login')]
        [Microsoft.SqlServer.Management.Smo.Login]
        $Login,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ServerRole')]
        [Microsoft.SqlServer.Management.Smo.ServerRole]
        $ServerRole
    )

    # cSpell: ignore GSDSP
    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'AllPrincipals')
        {
            # SMO accepts an empty instance address and can resolve it to the local server.
            $serverInstance = $ServerObject.ConnectionContext.ServerInstance

            if ([System.String]::IsNullOrWhiteSpace($serverInstance))
            {
                $errorMessage = $script:localizedData.Get_ServerPermission_BlankServerInstance
                $errorRecordParameters = @{
                    Exception     = New-ArgumentException -Message $errorMessage -ArgumentName 'ServerObject' -PassThru
                    ErrorId       = 'GSDSP0002'
                    ErrorCategory = 'InvalidArgument'
                    TargetObject  = $ServerObject
                }

                $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorRecordParameters))
            }

            try
            {
                return $ServerObject.EnumServerPermissions()
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }
        }

        $getSqlDscServerPermissionResult = $null

        # Determine which parameter set we're using and set up variables accordingly
        if ($PSCmdlet.ParameterSetName -eq 'Login')
        {
            $principalName = $Login.Name
            $serverObject = $Login.Parent
            $isLogin = $true
            $isRole = $false
        }
        elseif ($PSCmdlet.ParameterSetName -eq 'ServerRole')
        {
            $principalName = $ServerRole.Name
            $serverObject = $ServerRole.Parent
            $isLogin = $false
            $isRole = $true
        }
        else
        {
            # ByName parameter set
            $principalName = $Name
            $serverObject = $ServerObject

            $testSqlDscIsPrincipalParameters = @{
                ServerObject = $serverObject
                Name         = $principalName
            }

            # Determine which checks to perform based on PrincipalType parameter
            $checkLogin = $true
            $checkRole = $true

            if ($PSBoundParameters.ContainsKey('PrincipalType'))
            {
                $checkLogin = $PrincipalType -contains 'Login'
                $checkRole = $PrincipalType -contains 'Role'
            }

            # Perform the appropriate checks
            $isLogin = if ($checkLogin)
            {
                try
                {
                    Test-SqlDscIsLogin @testSqlDscIsPrincipalParameters -ErrorAction 'Stop'
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
            else
            {
                $false
            }

            $isRole = if ($checkRole)
            {
                try
                {
                    Test-SqlDscIsRole @testSqlDscIsPrincipalParameters -ErrorAction 'Stop'
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
            else
            {
                $false
            }
        }

        if ($isLogin -or $isRole)
        {
            try
            {
                $getSqlDscServerPermissionResult = $serverObject.EnumServerPermissions($principalName)
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }
        }
        else
        {
            $missingPrincipalMessage = $script:localizedData.ServerPermission_MissingPrincipal -f $principalName, $serverObject.InstanceName

            Write-Error -Message $missingPrincipalMessage -Category 'InvalidOperation' -ErrorId 'GSDSP0001' -TargetObject $principalName
            return
        }

        return [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] $getSqlDscServerPermissionResult
    }
}
