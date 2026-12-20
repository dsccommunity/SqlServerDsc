<#
    .SYNOPSIS
        Unit tests for Set-SqlDscDatabaseDefaultFullTextCatalog.

    .DESCRIPTION
        Unit tests for Set-SqlDscDatabaseDefaultFullTextCatalog.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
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

Describe 'Set-SqlDscDatabaseDefaultFullTextCatalog' -Tag 'Public' {
    Context 'When setting the default full-text catalog' {
        BeforeEach {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.InstanceName = 'TestInstance'
            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'TestDatabase')
            $mockServer.Databases.Add($mockDatabase)

            foreach ($catalogName in @('OldCatalog', 'MyCatalog', 'ThrowException'))
            {
                $mockCatalog = [Microsoft.SqlServer.Management.Smo.FullTextCatalog]::new($mockDatabase, $catalogName)
                $mockDatabase.FullTextCatalogs.Add($mockCatalog)
            }

            $mockDatabase.FullTextCatalogs.StoredDefault = 'OldCatalog'
            $mockDatabase.FullTextCatalogs['OldCatalog'].IsDefault = $true
            $mockDatabase.DefaultFullTextCatalog = ''
        }

        It 'Should change the default and clear the old flag without PassThru' {
            $result = Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $mockServer -Name 'TestDatabase' -CatalogName 'MyCatalog' -Force

            $result | Should-BeNull
            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
            $mockDatabase.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
            $mockDatabase.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
            $mockServer.Databases.RefreshCalls | Should-Be 0
        }

        It 'Should refresh the server databases and return the updated database' {
            $result = Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $mockServer -Name 'TestDatabase' -CatalogName 'MyCatalog' -Refresh -PassThru -Force

            $mockServer.Databases.RefreshCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 2
            $result | Should-BeSame $mockDatabase
            $result.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
            $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
        }

        It 'Should set the first default on a database object' {
            $mockDatabase.FullTextCatalogs.StoredDefault = $null

            $null = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'MyCatalog' -Force

            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
        }

        It 'Should skip the write if the database property is empty and the catalog is already the default' {
            $mockDatabase.FullTextCatalogs.StoredDefault = 'MyCatalog'

            $result = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'MyCatalog' -PassThru -Force

            $result | Should-BeSame $mockDatabase
            $result.SetDefaultFullTextCatalogCalls | Should-Be 0
            $result.FullTextCatalogs['MyCatalog'].IsDefault | Should-BeTrue
            $result.FullTextCatalogs['OldCatalog'].IsDefault | Should-BeFalse
        }

        It 'Should ignore a stale matching database property and cached catalog flag' {
            $mockDatabase.DefaultFullTextCatalog = 'MyCatalog'
            $mockDatabase.FullTextCatalogs['MyCatalog'].IsDefault = $true

            $result = $mockDatabase | Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog' -PassThru -Force

            $result | Should-BeSame $mockDatabase
            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'MyCatalog'
        }

        It 'Should process each database in the pipeline' {
            $mockSecond = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'OtherDatabase')
            $mockSecond.FullTextCatalogs.Add([Microsoft.SqlServer.Management.Smo.FullTextCatalog]::new($mockSecond, 'MyCatalog'))

            $result = @($mockDatabase, $mockSecond) |
                Set-SqlDscDatabaseDefaultFullTextCatalog -CatalogName 'MyCatalog' -PassThru -Force

            $result | Should-BeCollection -Count 2
            $result[0] | Should-BeSame $mockDatabase
            $result[1] | Should-BeSame $mockSecond
            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
            $mockSecond.SetDefaultFullTextCatalogCalls | Should-Be 1
        }

        It 'Should leave the database unchanged with WhatIf' {
            $result = Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'MyCatalog' -WhatIf -PassThru -Force

            $result | Should-BeNull
            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
            $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'OldCatalog'
        }

        It 'Should report a missing catalog without calling the setter' {
            $expected = InModuleScope -ScriptBlock { $script:localizedData.DatabaseDefaultFullTextCatalog_NotFound }

            { Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'Missing' -Force } |
                Should-Throw -ExceptionMessage ($expected -f 'Missing', 'TestDatabase')

            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 0
        }

        It 'Should report a failed write' {
            $expected = InModuleScope -ScriptBlock { $script:localizedData.DatabaseDefaultFullTextCatalog_SetFailed }

            { Set-SqlDscDatabaseDefaultFullTextCatalog -DatabaseObject $mockDatabase -CatalogName 'ThrowException' -Force } |
                Should-Throw -ExceptionMessage ($expected -f 'TestDatabase', 'ThrowException')

            $mockDatabase.SetDefaultFullTextCatalogCalls | Should-Be 1
            $mockDatabase.FullTextCatalogs.StoredDefault | Should-Be 'OldCatalog'
        }

        It 'Should report a missing database' {
            $expected = InModuleScope -ScriptBlock { $script:localizedData.Database_NotFound }

            { Set-SqlDscDatabaseDefaultFullTextCatalog -ServerObject $mockServer -Name 'Missing' -CatalogName 'MyCatalog' -Force } |
                Should-Throw -ExceptionMessage ($expected -f 'Missing')
        }
    }

    Context 'When validating parameters' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = 'ServerObjectSet'
                ExpectedParameters = '-ServerObject <Server> -Name <string> -CatalogName <string> [-Refresh] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                ExpectedParameterSetName = 'DatabaseObjectSet'
                ExpectedParameters = '-DatabaseObject <Database> -CatalogName <string> [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }

        It 'Should have CatalogName as a mandatory parameter' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $catalogNameParam = $command.Parameters['CatalogName']

            $catalogNameParam | Should-BeTruthy
            $catalogNameParam.ParameterType.Name | Should-Be 'String'

            # Check if parameter is mandatory in at least one parameter set
            $mandatoryInAnySets = $catalogNameParam.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.Mandatory }

            $mandatoryInAnySets | Should-BeTruthy
        }

        It 'Should support ShouldProcess (WhatIf and Confirm)' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $command.Parameters.Keys | Should-ContainCollection 'WhatIf'
            $command.Parameters.Keys | Should-ContainCollection 'Confirm'
        }

        It 'Should have Force parameter to bypass confirmation' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $command.Parameters.Keys | Should-ContainCollection 'Force'
        }

        It 'Should have PassThru parameter to return the database object' {
            $command = Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog'
            $command.Parameters.Keys | Should-ContainCollection 'PassThru'
        }

        It 'Should have ServerObject as a mandatory parameter in ServerObjectSet' {
            $param = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog').Parameters['ServerObject']
            ($param.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'ServerObjectSet' }).Mandatory | Should-BeTrue
        }

        It 'Should have DatabaseObject as a mandatory parameter in DatabaseObjectSet' {
            $param = (Get-Command -Name 'Set-SqlDscDatabaseDefaultFullTextCatalog').Parameters['DatabaseObject']
            ($param.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.ParameterSetName -eq 'DatabaseObjectSet' }).Mandatory | Should-BeTrue
        }
    }
}
