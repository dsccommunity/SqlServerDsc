[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'ConvertTo-SqlDscServerPermission' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    BeforeAll {
        $script:mockInstanceName = 'DSCSQLTEST'

        $mockSqlAdministratorUserName = 'SqlAdmin'
        $mockSqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

        $script:mockSqlAdminCredential = [System.Management.Automation.PSCredential]::new($mockSqlAdministratorUserName, $mockSqlAdministratorPassword)

        $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential -ErrorAction 'Stop'
    }

    AfterAll {
        Disconnect-SqlDscDatabaseEngine -ServerObject $script:serverObject -ErrorAction 'Stop'
    }

    Context 'When converting empty collection of ServerPermissionInfo' {
        It 'Should return empty array for empty ServerPermissionInfo collection' {
            $emptyCollection = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

            $result = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $emptyCollection

            $result | Should-BeFalsy
        }

        It 'Should accept empty collection through pipeline' {
            $emptyCollection = [Microsoft.SqlServer.Management.Smo.ServerPermissionInfo[]] @()

            $result = $emptyCollection | ConvertTo-SqlDscServerPermission

            $result | Should-BeFalsy
        }
    }

    Context 'When converting ServerPermissionInfo from SQL Server' {
        It 'Should convert ServerPermissionInfo to ServerPermission objects for sa principal' {
            # Get permissions for the sa login
            $serverPermissionInfo = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa' -ErrorAction 'Stop'

            $result = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $serverPermissionInfo

            # Validate the result structure
            $result | Should-BeTruthy

            # Each result should have State and Permission properties
            foreach ($permission in $result)
            {
                $permission.State | Should-BeTruthy
                $permission.Permission | Should-BeTruthy

                # Validate that permission state is one of the expected values
                @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.State)
            }
        }

        It 'Should accept ServerPermissionInfo through pipeline' {
            # Get permissions for the sa login
            $serverPermissionInfo = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'sa' -ErrorAction 'Stop'

            $result = $serverPermissionInfo | ConvertTo-SqlDscServerPermission

            # Validate the result structure
            $result | Should-BeTruthy

            # Each result should have State and Permission properties
            foreach ($permission in $result)
            {
                $permission.State | Should-BeTruthy
                $permission.Permission | Should-BeTruthy

                # Validate that permission state is one of the expected values
                @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.State)
            }
        }
    }

    Context 'When converting ServerPermissionInfo for system logins' {
        It 'Should handle NT AUTHORITY\SYSTEM permissions correctly' {
            # Get permissions for NT AUTHORITY\SYSTEM
            $serverPermissionInfo = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'NT AUTHORITY\SYSTEM' -ErrorAction 'SilentlyContinue'

            $result = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $serverPermissionInfo

            # Validate the result structure
            $result | Should-BeTruthy

            # Each result should have State and Permission properties
            foreach ($permission in $result)
            {
                $permission.State | Should-BeTruthy
                $permission.Permission | Should-BeTruthy

                # Validate that permission state is one of the expected values
                @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.State)
            }
        }
    }

    Context 'When converting ServerPermissionInfo for server roles' {
        It 'Should handle public server role permissions correctly' {
            # Get permissions for the public server role
            $serverPermissionInfo = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'public' -ErrorAction 'Stop'

            $result = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $serverPermissionInfo

            # Validate the result structure
            $result | Should-BeTruthy

            # Each result should have State and Permission properties
            foreach ($permission in $result)
            {
                $permission.State | Should-BeTruthy
                $permission.Permission | Should-BeTruthy

                # Validate that permission state is one of the expected values
                @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.State)
            }
        }

        It 'Should handle SqlDscIntegrationTestRole_Persistent server role permissions correctly' {
            # Get permissions for the SqlDscIntegrationTestRole_Persistent server role
            $serverPermissionInfo = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent' -ErrorAction 'Stop'

            $result = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $serverPermissionInfo

            # Validate the result structure
            $result | Should-BeTruthy

            # Each result should have State and Permission properties
            foreach ($permission in $result)
            {
                $permission.State | Should-BeTruthy
                $permission.Permission | Should-BeTruthy

                # Validate that permission state is one of the expected values
                @('Grant', 'Deny', 'GrantWithGrant') | Should-ContainCollection ($permission.State)
            }

            # Verify that the CreateEndpoint permission granted by Grant-SqlDscServerPermission test is present
            $grantPermission = $result | Where-Object { $_.State -eq 'Grant' }

            $grantPermission | Should-BeTruthy
            $grantPermission.Permission | Should-ContainCollection 'CreateEndpoint' -Because 'CreateEndpoint permission should have been granted by Grant-SqlDscServerPermission integration test'
        }
    }

    Context 'When testing conversion functionality with multiple permission states' {
        It 'Should group permissions by state correctly' {
            # Get permissions from a principal that might have various permission states
            $serverPermissionInfo = Get-SqlDscServerPermission -ServerObject $script:serverObject -Name 'SqlDscIntegrationTestRole_Persistent' -ErrorAction 'SilentlyContinue'

            $result = ConvertTo-SqlDscServerPermission -ServerPermissionInfo $serverPermissionInfo

            # Validate that permissions are properly grouped by state
            $uniqueStates = $result.State | Sort-Object -Unique

            foreach ($state in $uniqueStates)
            {
                $permissionsForState = $result | Where-Object { $_.State -eq $state }
                $permissionsForState | Should-BeCollection -Count 1
                $permissionsForState[0].Permission | Should-BeTruthy
            }
        }
    }
}
