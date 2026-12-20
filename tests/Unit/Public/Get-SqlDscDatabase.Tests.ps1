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

    $script:previousSqlServerDscCI = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true

    Add-Type -Path "$PSScriptRoot/../Stubs/SMO.cs"

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Mock:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:moduleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:moduleName
}

AfterAll {
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')

    $env:SqlServerDscCI = $script:previousSqlServerDscCI
}

Describe 'Get-SqlDscDatabase' -Tag 'Public' {
    BeforeEach {
        $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
        $mockServerObject.InstanceName = 'TestInstance'
        $mockMaster = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'master')
        $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServerObject, 'TestDatabase')
        $mockServerObject.Databases.Add($mockMaster)
        $mockServerObject.Databases.Add($mockDatabase)
    }

    Context 'When getting all databases' {
        It 'Should return all databases without refreshing filegroups or full-text catalogs by default' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject

            $result | Should-BeCollection -Count 2
            $result[0].Name | Should-Be 'master'
            $result[1].Name | Should-Be 'TestDatabase'
            $mockServerObject.Databases.RefreshCalls | Should-Be 0
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should refresh filegroups and full-text catalogs for each accessible database' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh

            $result | Should-BeCollection -Count 2
            $mockServerObject.Databases.RefreshCalls | Should-Be 1
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should return inaccessible databases without querying their filegroups or full-text catalogs' {
            $mockDatabase.IsAccessible = $false

            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh

            $result | Should-BeCollection -Count 2
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }
    }

    Context 'When getting a specific database' {
        It 'Should refresh filegroups and full-text catalogs only for the requested database' {
            $result = $mockServerObject | Get-SqlDscDatabase -Name 'TestDatabase' -Refresh

            $result | Should-BeSame $mockDatabase
            $mockServerObject.Databases.RefreshCalls | Should-Be 1
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
        }

        It 'Should skip filegroups and full-text catalogs for an inaccessible database' {
            $mockDatabase.IsAccessible = $false

            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'TestDatabase' -Refresh

            $result | Should-BeSame $mockDatabase
            $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should return the named database without refreshing filegroups or full-text catalogs by default' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'master'

            $result | Should-BeTruthy
            $result.Name | Should-Be 'master'
            $mockMaster.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            $mockMaster.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
        }

        It 'Should report a missing database' {
            $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }
            $expectedMessage = $expectedMessage -f 'NonExistentDatabase'

            $null = { Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase' -ErrorAction 'Stop' } |
                Should-Throw -ExceptionMessage $expectedMessage
        }

        It 'Should return no result for a missing database with SilentlyContinue' {
            $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Name 'NonExistentDatabase' -Refresh -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
        }
    }

    Context 'When the full-text catalog refresh fails' {
        Context 'When getting a named database' {
            It 'Should warn and return the named database with refreshed filegroups even with ErrorAction Stop' {
                $mockDatabase.FullTextCatalogs.FailOnRefreshCall = 1
                $expected = InModuleScope -ScriptBlock { $script:localizedData.Database_FullTextCatalogRefreshFailed }
                $parameters = @{
                    ServerObject    = $mockServerObject
                    Name            = 'TestDatabase'
                    Refresh         = $true
                    ErrorAction     = 'Stop'
                    WarningVariable = 'catalogWarnings'
                    WarningAction   = 'SilentlyContinue'
                }

                $result = Get-SqlDscDatabase @parameters

                $result | Should-BeSame $mockDatabase
                $mockDatabase.FileGroups.RefreshChildObjectsCalls | Should-Be 1
                $catalogWarnings.Count | Should-Be 1
                $catalogWarnings[0].Message | Should-Be ($expected -f 'TestDatabase', 'Catalog refresh failed.')
            }
        }

        Context 'When getting all databases' {
            It 'Should continue refreshing the remaining databases' {
                $mockMaster.FullTextCatalogs.FailOnRefreshCall = 1

                $result = Get-SqlDscDatabase -ServerObject $mockServerObject -Refresh -ErrorAction 'Stop' -WarningAction 'SilentlyContinue'

                $result | Should-BeCollection -Count 2
                $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 1
            }
        }
    }

    Context 'When validating parameters' {
        It 'Should have the correct parameters in parameter set __AllParameterSets' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-ServerObject] <Server> [[-Name] <String>] [-Refresh] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Get-SqlDscDatabase').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have ServerObject as a mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscDatabase').Parameters['ServerObject']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeTrue }
        }

        It 'Should have Name as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscDatabase').Parameters['Name']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }

        It 'Should have Refresh as a non-mandatory parameter' {
            $parameterInfo = (Get-Command -Name 'Get-SqlDscDatabase').Parameters['Refresh']
            $parameterInfo.Attributes.Mandatory | Should-All -FilterScript { $_ | Should-BeFalse }
        }
    }
}
