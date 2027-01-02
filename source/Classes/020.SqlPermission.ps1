<#
    .SYNOPSIS
        The `SqlPermission` DSC resource is used to grant, deny or revoke
        server permissions for a login or server role.

    .DESCRIPTION
        The `SqlPermission` DSC resource is used to grant, deny or revoke
        server permissions for a login or server role. For more information about
        permissions, please read the article [Permissions (Database Engine)](https://docs.microsoft.com/en-us/sql/relational-databases/security/permissions-database-engine).

        > [!CAUTION]
        > When revoking permission with PermissionState 'GrantWithGrant', both the
        > grantee and _all the other users the grantee has granted the same permission_
        > _to_, will also get their permission revoked.

        > [!NOTE]
        > The parameter **Name** can specify either a login or a server role. If
        > a name exists as both a login and a server role, the login will take
        > precedence. To avoid ambiguity, use unique names for logins and server
        > roles.

        ## Requirements

        * Target machine must be running Windows Server 2012 or later.
        * Target machine must be running SQL Server Database Engine 2012 or later.
        * Target machine must have access to the SQLPS PowerShell module or the SqlServer
          PowerShell module.
        * The target SQL Server instance and the installed SQL Server Management
          Objects (SMO) version must support each configured server permission.

        ## Export explicit server permissions with Microsoft DSC

        Export reads explicit server permissions that the connection account
        can see. Each exported resource identifies a login or server role with
        at least one visible assignment. The export can include built-in
        principals that have explicit assignments. It does not expand role
        membership or effective access. The [server permission catalog][catalog]
        omits the built-in permissions of fixed server roles.

        Without a filter, export checks installed local Database Engine
        instances. Use **ServerName** and **InstanceName** to select a remote
        instance. To select a principal, supply **Name**. SQL Server compares
        the name with the instance collation. A login takes precedence over
        a server role that matches the same name.

        ```powershell
        @{
            ServerName   = 'SqlHost'
            InstanceName = 'Reporting'
            Name         = 'ReportReaders'
        } | ConvertTo-Json -Compress |
            dsc resource export --resource SqlServerDsc/SqlPermission --file - --output-format json
        ```

        The principal must already exist on the target instance when you apply
        the exported configuration. Use an account with permission to grant
        or deny each listed assignment. Supply any required **Credential**,
        **Protocol**, and **Port** separately.

        Before reuse, omit unset properties that the adapter exports as
        null, such as **Protocol**. Keep the resource keys and configured
        settings. Turn off trace logging when you supply sensitive inputs.
        The PowerShell adapter can log the input JSON at trace level.

        The exported **PermissionToInclude** lists only the populated
        permission states. Applying it can change the state of a listed
        permission. Unlisted permissions keep their current state.

        If you export a permission as `Grant` and the principal later receives
        `GrantWithGrant`, reapplying the export leaves the grant option in
        place. The principal can still grant the permission to others, and
        `Test()` continues to report drift.

        To remove the grant option, replace **PermissionToInclude** with
        **Permission** and specify the complete list of permissions to keep.
        Put the permission under `Grant`. Include all three states (`Grant`,
        `GrantWithGrant`, and `Deny`), with an empty array for each unused state.

        > [!CAUTION]
        > Review the complete list before you apply it. **Permission** revokes
        > unlisted permissions. When DSC revokes a `GrantWithGrant` permission,
        > SQL Server uses `CASCADE` and can remove grants and denies that the
        > principal issued to other principals.

        [catalog]: https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-server-permissions-transact-sql

        ## Known issues

        All issues are not listed here, see [here for all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlPermission).

        ### `PSDscRunAsCredential` not supported

        The built-in property `PSDscRunAsCredential` does not work with class-based
        resources that using advanced type like the parameters `Permission` and
        `Reasons` has. Use the parameter `Credential` instead of `PSDscRunAsCredential`.

        ### Using `Credential` property.

        SQL Authentication and Group Managed Service Accounts is not supported as
        impersonation credentials. Currently only Windows Integrated Security is
        supported to use as credentials.

        For Windows Authentication the username must either be provided with the User
        Principal Name (UPN), e.g. 'username@domain.local' or if using non-domain
        (for example a local Windows Server account) account the username must be
        provided without the NetBIOS name, e.g. 'username'. The format 'DOMAIN\username'
        will not work.

        See more information in [Credential Overview](https://github.com/dsccommunity/SqlServerDsc/wiki/CredentialOverview).

        ### Invalid values during compilation

        The parameter Permission is of type `[ServerPermission]`. If a property
        in the type is set to an invalid value an error will occur, correct the
        values in the properties to valid values.
        This happens when the values are validated against the `[ValidateSet()]`
        of the resource. When there is an invalid value the following error will
        be thrown when the configuration is run (it will not show during compilation):

        ```plaintext
        Failed to create an object of PowerShell class SqlPermission.
            + CategoryInfo          : InvalidOperation: (root/Microsoft/...ConfigurationManager:String) [], CimException
            + FullyQualifiedErrorId : InstantiatePSClassObjectFailed
            + PSComputerName        : localhost
        ```

    .PARAMETER Name
        Set the required key to the name of the login or server role that
        DSC manages. For export, omit **Name** to include all logins and
        server roles with visible explicit server permissions. Supply
        **Name** to select one principal per instance. Export returns no
        resource for an instance if the selected principal does not exist
        or has no visible explicit server permissions. SQL Server compares
        the name with the instance collation. A matching login takes
        precedence over a server role. Export keeps the stored spelling
        of the managed name.

    .PARAMETER Permission
        Set the complete list of server permissions for the principal. The
        resource revokes permissions outside this list. Omit
        **PermissionToInclude** and **PermissionToExclude** when you set
        **Permission**. If you omit **Permission**, set one or both of
        **PermissionToInclude** and **PermissionToExclude**.

        Specify one entry for each state (`Grant`, `Deny`, `GrantWithGrant`).
        Use an empty permission array for a state that must have no permissions.
        List each permission only once across all states in **Permission**.

        Use names from the `SqlServerPermission` enum. Choose permissions that
        the target SQL Server instance and installed SMO version support.

        This is an array of CIM instances of advanced type `ServerPermission` from
        the namespace `root/Microsoft/Windows/DesiredStateConfiguration`.

    .PARAMETER PermissionToInclude
        Set the permissions to grant or deny on the principal. A listed
        `Grant` does not remove an existing grant option (`GrantWithGrant`).
        To remove it, use **Permission** with the complete list of permissions
        to keep. Review the effects of `CASCADE` before you apply the list.

        Omit **Permission** when you set **PermissionToInclude**. You can set
        **PermissionToExclude** to revoke selected permissions. If you omit
        **PermissionToInclude**, set **Permission** or **PermissionToExclude**.

        Specify each applicable state (`Grant`, `Deny`, `GrantWithGrant`) once.
        Specify at least one permission for each listed state.
        List each permission only once across all states in **PermissionToInclude**.

        Use names from the `SqlServerPermission` enum. Choose permissions that
        the target SQL Server instance and installed SMO version support.

        This is an array of CIM instances of advanced type `ServerPermission` from
        the namespace `root/Microsoft/Windows/DesiredStateConfiguration`.

    .PARAMETER PermissionToExclude
        Set the permissions to revoke from the principal. Omit **Permission**
        when you set **PermissionToExclude**. You can also set
        **PermissionToInclude** to grant or deny selected permissions. If you
        omit **PermissionToExclude**, set **Permission** or **PermissionToInclude**.

        Specify each applicable state (`Grant`, `Deny`, `GrantWithGrant`) once.
        Specify at least one permission for each listed state.
        List each permission only once across all states in **PermissionToExclude**.

        Use names from the `SqlServerPermission` enum. Choose permissions that
        the target SQL Server instance and installed SMO version support.

        This is an array of CIM instances of advanced type `ServerPermission` from
        the namespace `root/Microsoft/Windows/DesiredStateConfiguration`.

    .EXAMPLE
        Invoke-DscResource -ModuleName SqlServerDsc -Name SqlPermission -Method Get -Property @{
            ServerName           = 'localhost'
            InstanceName         = 'SQL2017'
            Credential           = (Get-Credential -UserName 'myuser@company.local' -Message 'Password:')
            Name                 = 'INSTANCE\SqlUser'
            Permission           = [Microsoft.Management.Infrastructure.CimInstance[]] @(
                (
                    New-CimInstance -ClientOnly -Namespace root/Microsoft/Windows/DesiredStateConfiguration -ClassName ServerPermission -Property @{
                            State = 'Grant'
                            Permission = @('ViewAnyDefinition')
                    }
                )
                (
                    New-CimInstance -ClientOnly -Namespace root/Microsoft/Windows/DesiredStateConfiguration -ClassName ServerPermission -Property @{
                        State = 'GrantWithGrant'
                        Permission = [System.String[]] @()
                    }
                )
                (
                    New-CimInstance -ClientOnly -Namespace root/Microsoft/Windows/DesiredStateConfiguration -ClassName ServerPermission -Property @{
                        State = 'Deny'
                        Permission = [System.String[]] @()
                    }
                )
            )
        }

        This example shows how to call the resource using Invoke-DscResource.

    .NOTES
        The built-in property `PsDscRunAsCredential` is not supported on this DSC
        resource as it uses a complex type (another class as the type for a DSC
        property). If the property `PsDscRunAsCredential` would be used, then the
        complex type will not return any values from Get(). This is most likely an
        issue (bug) with _PowerShell DSC_. Instead (as a workaround) the property
        `Credential` must be used to specify how to connect to the SQL Server
        instance.
#>

[DscResource(RunAsCredential = 'NotSupported')]
class SqlPermission : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $Name

    [DscProperty()]
    [ServerPermission[]]
    $Permission

    [DscProperty()]
    [ServerPermission[]]
    $PermissionToInclude

    [DscProperty()]
    [ServerPermission[]]
    $PermissionToExclude

    SqlPermission() : base ()
    {
        # Append to the properties set in SqlResourceBase that will not be enforced.
        $this.ExcludeDscProperties += @(
            'Name'
        )
    }

    static [SqlPermission[]] Export()
    {
        return [SqlPermission]::new().ExportInstances($null)
    }

    static [SqlPermission[]] Export([SqlPermission] $filteringInstance)
    {
        return [SqlPermission]::new().ExportInstances($filteringInstance)
    }

    hidden [System.Collections.Hashtable[]] ExportFromServer([System.Object] $server)
    {
        $filterPrincipal = $null

        if ($this.Name)
        {
            $filterPrincipal = $this.FindExportPrincipal($server, $this.Name)

            if ($null -eq $filterPrincipal)
            {
                return @()
            }
        }

        $assignments = Get-SqlDscServerPermission -ServerObject $server -ErrorAction 'Stop'
        $grantees = [System.Collections.Generic.Dictionary[System.String, System.Collections.Generic.List[System.Object]]]::new(
            [System.StringComparer]::Ordinal
        )

        foreach ($assignment in $assignments)
        {
            $grantee = $assignment.Grantee

            # SQL Server supplies the stored names. Keep different spellings
            # separate because a case-sensitive server can have both names.
            if ($null -ne $filterPrincipal -and -not [System.StringComparer]::Ordinal.Equals($filterPrincipal.Name, $grantee))
            {
                continue
            }

            if (-not $grantees.ContainsKey($grantee))
            {
                $grantees[$grantee] = [System.Collections.Generic.List[System.Object]]::new()
            }

            $grantees[$grantee].Add($assignment)
        }

        $supportedNames = [System.Enum]::GetNames([SqlServerPermission])

        # A principal can be named Keys. Use the actual dictionary accessor.
        $items = foreach ($grantee in $grantees.get_Keys())
        {
            $principal = $filterPrincipal

            if ($null -eq $principal)
            {
                $principal = $this.FindExportPrincipal($server, $grantee)

                if ($null -eq $principal)
                {
                    continue
                }
            }

            # A role with a colliding name cannot be managed by SqlPermission
            # because Get, Test, and Set resolve the login first.
            $principalAssignments = $grantees[$grantee].Where({
                ($_.GranteeType -eq 'ServerRole') -eq $principal.IsServerRole
            })

            if ($principalAssignments.Count -eq 0)
            {
                continue
            }

            # Identify unsupported SMO permission names before conversion.
            foreach ($principalAssignment in $principalAssignments)
            {
                $permissionType = $principalAssignment.PermissionType
                if ($null -eq $permissionType)
                {
                    continue
                }

                foreach ($permissionProperty in $permissionType.PSObject.Properties)
                {
                    if ($permissionProperty.Name -notin $supportedNames -and
                        $permissionProperty.TypeNameOfValue -eq 'System.Boolean' -and
                        $permissionProperty.get_Value())
                    {
                        $message = $this.localizedData.Export_UnsupportedServerPermission -f $permissionProperty.Name
                        New-InvalidOperationException -Message $message
                    }
                }
            }

            $permissionGroups = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $principalAssignments -ErrorAction 'Stop'
            $seenPermissions = [System.Collections.Generic.HashSet[System.String]]::new([System.StringComparer]::OrdinalIgnoreCase)
            $included = foreach ($group in $permissionGroups)
            {
                if ($group.Permission.Count -gt 0)
                {
                    $group.Permission = @($group.Permission | Select-Object -Unique)

                    foreach ($permissionName in $group.Permission)
                    {
                        if (-not $seenPermissions.Add($permissionName))
                        {
                            $message = $this.localizedData.Export_ConflictingServerPermission -f $permissionName
                            New-InvalidOperationException -Message $message
                        }
                    }

                    $group
                }
            }

            if ($included)
            {
                @{
                    Name                = $principal.Name
                    PermissionToInclude = @($included)
                }
            }
        }

        return @($items)
    }

    hidden [System.Collections.Hashtable] FindExportPrincipal([System.Object] $server, [System.String] $principalName)
    {
        # Invoke both accessors explicitly to preserve the instance collation
        # and propagate lookup failures.
        $logins = $server.get_Logins()
        $login = $logins.get_Item($principalName)

        if ($null -ne $login)
        {
            return @{
                Name         = $login.Name
                IsServerRole = $false
            }
        }

        $roles = $server.get_Roles()
        $role = $roles.get_Item($principalName)

        if ($null -ne $role)
        {
            return @{
                Name         = $role.Name
                IsServerRole = $true
            }
        }

        return $null
    }

    [SqlPermission] Get()
    {
        # Call the base method to return the properties.
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        # Call the base method to test all of the properties that should be enforced.
        return ([ResourceBase] $this).Test()
    }

    [void] Set()
    {
        # Call the base method to enforce the properties.
        ([ResourceBase] $this).Set()
    }

    # Resolve the principal once for each read or write. Both commands report
    # only a missing name as a non-terminating error. Lookup failures terminate.
    hidden [System.Collections.Hashtable] GetPrincipalParameter()
    {
        $serverObject = $this.GetServerObject()

        try
        {
            $login = Get-SqlDscLogin -ServerObject $serverObject -Name $this.Name -ErrorAction 'SilentlyContinue'

            if ($login)
            {
                return @{
                    Login = $login
                }
            }

            $serverRole = Get-SqlDscRole -ServerObject $serverObject -Name $this.Name -ErrorAction 'SilentlyContinue'

            if ($serverRole)
            {
                return @{
                    ServerRole = $serverRole
                }
            }
        }
        catch
        {
            $message = $this.localizedData.EvaluateServerPermissionForPrincipal -f $this.Name, $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        return $null
    }

    <#
        Base method Get() call this method to get the current state as a hashtable.
        The parameter properties will contain the key properties.
    #>
    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $currentStateCredential = $null

        if ($this.Credential)
        {
            <#
                This does not work, even if username is set, the method Get() will
                return an empty PSCredential-object. Kept it here so it at least
                return a Credential object.
            #>
            $currentStateCredential = [PSCredential]::new(
                $this.Credential.UserName,
                [SecureString]::new()
            )
        }

        $currentState = @{
            Credential = $currentStateCredential
            Permission = [ServerPermission[]] @()
        }

        Write-Verbose -Message (
            $this.localizedData.EvaluateServerPermissionForPrincipal -f @(
                $properties.Name,
                $properties.InstanceName
            )
        )

        $principalParameter = $this.GetPrincipalParameter()

        # Another resource can create the principal before Set(). A missing
        # principal cannot satisfy an exclusion.
        if (-not $principalParameter)
        {
            Write-Verbose -Message ($this.localizedData.Get_CurrentState_PrincipalMissing -f $this.Name, $this.InstanceName)
            return $currentState
        }

        $serverPermissionInfo = $null

        try
        {
            $serverPermissionInfo = Get-SqlDscServerPermission @principalParameter -ErrorAction 'Stop'
        }
        catch
        {
            $message = $this.localizedData.EvaluateServerPermissionForPrincipal -f $this.Name, $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        # If permissions was returned, build the current permission array of [ServerPermission].
        if ($serverPermissionInfo)
        {
            try
            {
                [ServerPermission[]] $currentState.Permission = $serverPermissionInfo | ConvertTo-SqlDscServerPermission -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.EvaluateServerPermissionForPrincipal -f $this.Name, $this.InstanceName
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }
        }

        # Always return all State; 'Grant', 'GrantWithGrant', and 'Deny'.
        foreach ($currentPermissionState in @('Grant', 'GrantWithGrant', 'Deny'))
        {
            if ($currentState.Permission.State -notcontains $currentPermissionState)
            {
                [ServerPermission[]] $currentState.Permission += [ServerPermission] @{
                    State      = $currentPermissionState
                    Permission = @()
                }
            }
        }

        $isPropertyPermissionToIncludeAssigned = $null

        try
        {
            $isPropertyPermissionToIncludeAssigned = $this | Test-DscProperty -Name 'PermissionToInclude' -HasValue -ErrorAction 'Stop'
        }
        catch
        {
            $message = $this.localizedData.EvaluateServerPermissionForPrincipal -f $this.Name, $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        if ($isPropertyPermissionToIncludeAssigned)
        {
            $currentState.PermissionToInclude = [ServerPermission[]] @()

            # Evaluate so that the desired state is present in the current state.
            foreach ($desiredIncludePermission in $this.PermissionToInclude)
            {
                <#
                    Current state will always have all possible states, so this
                    will always return one item.
                #>
                $currentStatePermissionForState = $currentState.Permission |
                    Where-Object -FilterScript {
                        $_.State -eq $desiredIncludePermission.State
                    }

                $currentStatePermissionToInclude = [ServerPermission] @{
                    State      = $desiredIncludePermission.State
                    Permission = @()
                }

                foreach ($desiredIncludePermissionName in $desiredIncludePermission.Permission)
                {
                    if ($currentStatePermissionForState.Permission -contains $desiredIncludePermissionName)
                    {
                        <#
                            If the permission exist in the current state, add the
                            permission to $currentState.PermissionToInclude so that
                            the base class's method Compare() sees the property as
                            being in desired state (when the property PermissionToInclude
                            in the current state and desired state are equal).
                        #>
                        $currentStatePermissionToInclude.Permission += $desiredIncludePermissionName
                    }
                    else
                    {
                        Write-Verbose -Message (
                            $this.localizedData.DesiredPermissionAreAbsent -f @(
                                $desiredIncludePermissionName
                            )
                        )
                    }
                }

                [ServerPermission[]] $currentState.PermissionToInclude += $currentStatePermissionToInclude
            }
        }

        $isPropertyPermissionToExcludeAssigned = $null

        try
        {
            $isPropertyPermissionToExcludeAssigned = $this | Test-DscProperty -Name 'PermissionToExclude' -HasValue -ErrorAction 'Stop'
        }
        catch
        {
            $message = $this.localizedData.EvaluateServerPermissionForPrincipal -f $this.Name, $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        if ($isPropertyPermissionToExcludeAssigned)
        {
            $currentState.PermissionToExclude = [ServerPermission[]] @()

            # Evaluate so that the desired state is missing from the current state.
            foreach ($desiredExcludePermission in $this.PermissionToExclude)
            {
                <#
                    Current state will always have all possible states, so this
                    will always return one item.
                #>
                $currentStatePermissionForState = $currentState.Permission |
                    Where-Object -FilterScript {
                        $_.State -eq $desiredExcludePermission.State
                    }

                $currentStatePermissionToExclude = [ServerPermission] @{
                    State      = $desiredExcludePermission.State
                    Permission = @()
                }

                foreach ($desiredExcludedPermissionName in $desiredExcludePermission.Permission)
                {
                    if ($currentStatePermissionForState.Permission -contains $desiredExcludedPermissionName)
                    {
                        Write-Verbose -Message (
                            $this.localizedData.DesiredAbsentPermissionArePresent -f @(
                                $desiredExcludedPermissionName
                            )
                        )
                    }
                    else
                    {
                        <#
                            If the permission does _not_ exist in the current state, add
                            the permission to $currentState.PermissionToExclude so that
                            the base class's method Compare() sees the property as being
                            in desired state (when the property PermissionToExclude in
                            the current state and desired state are equal).
                        #>
                        $currentStatePermissionToExclude.Permission += $desiredExcludedPermissionName
                    }
                }

                [ServerPermission[]] $currentState.PermissionToExclude += $currentStatePermissionToExclude
            }
        }

        return $currentState
    }

    <#
        Base method Set() call this method with the properties that should be
        enforced are not in desired state. It is not called if all properties
        are in desired state. The variable $properties contain the properties
        that are not in desired state.
    #>
    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        $principalParameter = $this.GetPrincipalParameter()

        if (-not $principalParameter)
        {
            $missingPrincipalMessage = $this.localizedData.NameIsMissing -f $this.Name, $this.InstanceName
            New-ObjectNotFoundException -Message $missingPrincipalMessage
        }

        # This holds each state and their permissions to be revoked.
        [ServerPermission[]] $permissionsToRevoke = @()
        [ServerPermission[]] $permissionsToGrantOrDeny = @()

        if ($properties.ContainsKey('Permission'))
        {
            $keyProperty = $null

            try
            {
                $keyProperty = $this | Get-DscProperty -Attribute 'Key' -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.FailedToSetPermission -f $this.Name
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }

            $currentState = $this.GetCurrentState($keyProperty)

            <#
                Evaluate if there are any permissions that should be revoked
                from the current state.
            #>
            foreach ($currentDesiredPermissionState in $properties.Permission)
            {
                $currentPermissionsForState = $currentState.Permission |
                    Where-Object -FilterScript {
                        $_.State -eq $currentDesiredPermissionState.State
                    }

                foreach ($permissionName in $currentPermissionsForState.Permission)
                {
                    if ($permissionName -notin $currentDesiredPermissionState.Permission)
                    {
                        # Look for an existing object in the array.
                        $updatePermissionToRevoke = $permissionsToRevoke |
                            Where-Object -FilterScript {
                                $_.State -eq $currentDesiredPermissionState.State
                            }

                        # Update the existing object in the array, or create a new object
                        if ($updatePermissionToRevoke)
                        {
                            $updatePermissionToRevoke.Permission += $permissionName
                        }
                        else
                        {
                            [ServerPermission[]] $permissionsToRevoke += [ServerPermission] @{
                                State      = $currentPermissionsForState.State
                                Permission = $permissionName
                            }
                        }
                    }
                }
            }

            <#
                At least one permission were missing or should have not be present
                in the current state. Grant or Deny all permission assigned to the
                property Permission regardless if they were already present or not.
            #>
            [ServerPermission[]] $permissionsToGrantOrDeny = $properties.Permission
        }

        if ($properties.ContainsKey('PermissionToExclude'))
        {
            <#
                At least one permission were present in the current state. Revoke
                all permission assigned to the property PermissionToExclude
                regardless if they were already revoked or not.
            #>
            [ServerPermission[]] $permissionsToRevoke = $properties.PermissionToExclude
        }

        if ($properties.ContainsKey('PermissionToInclude'))
        {
            <#
                At least one permission were missing or should have not be present
                in the current state. Grant or Deny all permission assigned to the
                property Permission regardless if they were already present or not.
            #>
            [ServerPermission[]] $permissionsToGrantOrDeny = $properties.PermissionToInclude
        }

        # Check that the installed SMO can represent every change before the first write.
        $permissionsToConvert = $permissionsToRevoke + $permissionsToGrantOrDeny

        if ($permissionsToConvert.Count -gt 0)
        {
            try
            {
                $null = $permissionsToConvert | ConvertFrom-SqlDscServerPermission -ErrorAction 'Stop'
            }
            catch
            {
                $errorMessage = $this.localizedData.FailedToSetPermission -f $this.Name
                New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
            }
        }

        # Revoke all the permissions set in $permissionsToRevoke
        if ($permissionsToRevoke)
        {
            <#
                TODO: Could verify with $sqlServerObject.EnumServerPermissions($Principal, $desiredPermissionSet)
                      which permissions are not already revoked.
            #>
            foreach ($currentStateToRevoke in $permissionsToRevoke)
            {
                # Convert ServerPermission to array of SqlServerPermission enum values
                $permissionsToRevokeArray = $currentStateToRevoke.Permission

                # Only revoke if there are permissions to revoke
                if ($permissionsToRevokeArray.Count -gt 0)
                {
                    $revokeSqlDscServerPermissionParameters = @{
                        Permission = $permissionsToRevokeArray
                        Force      = $true
                    }

                    if ($currentStateToRevoke.State -eq 'GrantWithGrant')
                    {
                        $revokeSqlDscServerPermissionParameters.WithGrant = $true
                    }

                    try
                    {
                        Revoke-SqlDscServerPermission @principalParameter @revokeSqlDscServerPermissionParameters -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $errorMessage = $this.localizedData.FailedToRevokePermissionFromCurrentState -f @(
                            $this.Name
                        )

                        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
                    }
                }
            }
        }

        if ($permissionsToGrantOrDeny)
        {
            <#
                TODO: Could verify with $sqlServerObject.EnumServerPermissions($Principal, $desiredPermissionSet)
                      which permissions are not already set.
            #>
            foreach ($currentDesiredPermissionState in $permissionsToGrantOrDeny)
            {
                # If there is not an empty array, change permissions.
                if (-not [System.String]::IsNullOrEmpty($currentDesiredPermissionState.Permission))
                {
                    # Convert ServerPermission to array of SqlServerPermission enum values
                    $permissionsArray = $currentDesiredPermissionState.Permission

                    try
                    {
                        switch ($currentDesiredPermissionState.State)
                        {
                            'Grant'
                            {
                                $grantParameters = @{
                                    Permission = $permissionsArray
                                    Force      = $true
                                }

                                Grant-SqlDscServerPermission @principalParameter @grantParameters -ErrorAction 'Stop'
                            }

                            'GrantWithGrant'
                            {
                                $grantParameters = @{
                                    Permission = $permissionsArray
                                    WithGrant  = $true
                                    Force      = $true
                                }

                                Grant-SqlDscServerPermission @principalParameter @grantParameters -ErrorAction 'Stop'
                            }

                            'Deny'
                            {
                                $denyParameters = @{
                                    Permission = $permissionsArray
                                    Force      = $true
                                }

                                Deny-SqlDscServerPermission @principalParameter @denyParameters -ErrorAction 'Stop'
                            }
                        }
                    }
                    catch
                    {
                        $errorMessage = $this.localizedData.FailedToSetPermission -f @(
                            $this.Name
                        )

                        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
                    }
                }
            }
        }
    }

    <#
        Base method Assert() call this method with the properties that was assigned
        a value.
    #>
    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        # PermissionToInclude and PermissionToExclude should be mutually exclusive from Permission
        $assertBoundParameterParameters = @{
            BoundParameterList     = $properties
            MutuallyExclusiveList1 = @(
                'Permission'
            )
            MutuallyExclusiveList2 = @(
                'PermissionToInclude'
                'PermissionToExclude'
            )
        }

        try
        {
            Assert-BoundParameter @assertBoundParameterParameters -ErrorAction 'Stop'
        }
        catch
        {
            throw
        }

        # Get all assigned permission properties.
        $assignedPermissionProperty = $properties.Keys.Where({
                $_ -in @(
                    'Permission',
                    'PermissionToInclude',
                    'PermissionToExclude'
                )
            })

        # Must include either of the permission properties.
        if ([System.String]::IsNullOrEmpty($assignedPermissionProperty))
        {
            $errorMessage = $this.localizedData.MustAssignOnePermissionProperty

            New-ArgumentException -ArgumentName 'Permission, PermissionToInclude, PermissionToExclude' -Message $errorMessage
        }

        foreach ($currentAssignedPermissionProperty in $assignedPermissionProperty)
        {
            # One State cannot exist several times in the same resource instance.
            $permissionStateGroupCount = @(
                $properties.$currentAssignedPermissionProperty |
                    Group-Object -NoElement -Property 'State' -CaseSensitive:$false |
                    Select-Object -ExpandProperty 'Count'
            )

            if ($permissionStateGroupCount -gt 1)
            {
                $errorMessage = $this.localizedData.DuplicatePermissionState

                New-ArgumentException -ArgumentName $currentAssignedPermissionProperty -Message $errorMessage
            }

            # A specific permission must only exist in one permission state.
            $permissionGroupCount = $properties.$currentAssignedPermissionProperty.Permission |
                Group-Object -NoElement -CaseSensitive:$false |
                Select-Object -ExpandProperty 'Count'

            if ($permissionGroupCount -gt 1)
            {
                $errorMessage = $this.localizedData.DuplicatePermissionBetweenState

                New-ArgumentException -ArgumentName $currentAssignedPermissionProperty -Message $errorMessage
            }
        }

        if ($properties.Keys -contains 'Permission')
        {
            # Each State must exist once.
            $missingPermissionState = (
                $properties.Permission.State -notcontains 'Grant' -or
                $properties.Permission.State -notcontains 'GrantWithGrant' -or
                $properties.Permission.State -notcontains 'Deny'
            )

            if ($missingPermissionState)
            {
                $errorMessage = $this.localizedData.MissingPermissionState

                New-ArgumentException -ArgumentName 'Permission' -Message $errorMessage
            }
        }

        <#
            Each permission state in the properties PermissionToInclude and PermissionToExclude
            must have specified at minimum one permission.
        #>
        foreach ($currentAssignedPermissionProperty in @('PermissionToInclude', 'PermissionToExclude'))
        {
            if ($properties.Keys -contains $currentAssignedPermissionProperty)
            {
                foreach ($currentServerPermission in $properties.$currentAssignedPermissionProperty)
                {
                    if ($currentServerPermission.Permission.Count -eq 0)
                    {
                        $errorMessage = $this.localizedData.MustHaveMinimumOnePermissionInState -f $currentAssignedPermissionProperty

                        New-ArgumentException -ArgumentName $currentAssignedPermissionProperty -Message $errorMessage
                    }
                }
            }
        }
    }
}
