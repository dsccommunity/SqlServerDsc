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

Describe 'Get-SqlDscLogin' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    BeforeAll {
        $script:mockInstanceName = 'DSCSQLTEST'

        $mockSqlAdministratorUserName = 'SqlAdmin' # Using computer name as NetBIOS name throw exception.
        $mockSqlAdministratorPassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force

        $script:mockSqlAdminCredential = [System.Management.Automation.PSCredential]::new($mockSqlAdministratorUserName, $mockSqlAdministratorPassword)

        $script:serverObject = Connect-SqlDscDatabaseEngine -InstanceName $script:mockInstanceName -Credential $script:mockSqlAdminCredential
    }

    Context 'When getting all SQL Server logins' {
        It 'Should return an array of Login objects' {
            $result = Get-SqlDscLogin -ServerObject $script:serverObject

            <#
                Casting to array to ensure we get the count on Windows PowerShell
                when there is only one login.
            #>
            @($result).Count | Should-BeGreaterThanOrEqual 1
            @($result)[0] | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Login'
        }

        It 'Should return system logins including sa' {
            $result = Get-SqlDscLogin -ServerObject $script:serverObject

            $result.Name | Should-ContainCollection 'sa'
        }
    }

    Context 'When getting a specific SQL Server login' {
        It 'Should return the specified login when it exists' {
            $result = Get-SqlDscLogin -ServerObject $script:serverObject -Name 'sa'

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Login'
            $result.Name | Should-Be 'sa'
            $result.LoginType | Should-Be 'SqlLogin'
        }

        It 'Should throw an error when the login does not exist' {
            { Get-SqlDscLogin -ServerObject $script:serverObject -Name 'NonExistentLogin' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage 'There is no login with the name ''NonExistentLogin''.'
        }

        It 'Should return null when the login does not exist and error action is SilentlyContinue' {
            $result = Get-SqlDscLogin -ServerObject $script:serverObject -Name 'NonExistentLogin' -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
        }
    }

    Context 'When using the Refresh parameter' {
        It 'Should return the same results with and without Refresh' {
            $resultWithoutRefresh = Get-SqlDscLogin -ServerObject $script:serverObject
            $resultWithRefresh = Get-SqlDscLogin -ServerObject $script:serverObject -Refresh

            @($resultWithoutRefresh).Count | Should-Be @($resultWithRefresh).Count
        }
    }

    Context 'When using pipeline input' {
        It 'Should accept ServerObject from pipeline' {
            $result = $script:serverObject | Get-SqlDscLogin -Name 'sa'

            $result | Should-HaveType 'Microsoft.SqlServer.Management.Smo.Login'
            $result.Name | Should-Be 'sa'
        }
    }
}
