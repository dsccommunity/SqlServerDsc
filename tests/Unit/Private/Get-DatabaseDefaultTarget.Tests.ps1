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

Describe 'Get-DatabaseDefaultTarget' -Tag 'Private' {
    BeforeEach {
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
        $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'TestDatabase')
        $mockGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'Data')
        $mockGroup.FileGroupType = 'RowsFileGroup'
        $mockDatabase.FileGroups.Add($mockGroup)
        $mockCatalog = [Microsoft.SqlServer.Management.Smo.FullTextCatalog]::new($mockDatabase, 'Documents')
        $mockDatabase.FullTextCatalogs.Add($mockCatalog)
        $mockDatabase.FullTextCatalogs.StoredDefault = 'Documents'
    }

    Context 'When reading a cached filegroup' {
        It 'Should return the requested filegroup without refreshing either collection' {
            InModuleScope -Parameters @{ Database = $mockDatabase } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Get-DatabaseDefaultTarget -DatabaseObject $Database -FileGroupName 'Data' -FileGroupType 'RowsFileGroup'

                $result | Should-BeSame $Database.FileGroups['Data']
                $Database.FileGroups.RefreshChildObjectsCalls | Should-Be 0
                $Database.FullTextCatalogs.RefreshChildObjectsCalls | Should-Be 0
            }
        }
    }

    Context 'When refreshing a full-text catalog' {
        It 'Should return the current default flag and leave the filegroups unchanged' {
            InModuleScope -Parameters @{ Database = $mockDatabase } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = Get-DatabaseDefaultTarget -DatabaseObject $Database -CatalogName 'Documents' -Refresh

                $result | Should-BeSame $Database.FullTextCatalogs['Documents']
                $result.IsDefault | Should-BeTrue
                $Database.FileGroups.RefreshChildObjectsCalls | Should-Be 0
            }
        }
    }

    Context 'When a row filegroup is requested for FILESTREAM data' {
        It 'Should reject the filegroup type' {
            InModuleScope -Parameters @{ Database = $mockDatabase } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-DatabaseDefaultTarget -DatabaseObject $Database -FileGroupName 'Data' -FileGroupType 'FileStreamDataFileGroup' -Refresh } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDFG0009,*'
            }
        }
    }

    Context 'When the filegroup is missing' {
        It 'Should report the filegroup lookup error' {
            InModuleScope -Parameters @{ Database = $mockDatabase } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-DatabaseDefaultTarget -DatabaseObject $Database -FileGroupName 'Missing' -FileGroupType 'RowsFileGroup' } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDFG0010,*'
            }
        }
    }

    Context 'When the catalog is missing' {
        It 'Should report the catalog lookup error' {
            InModuleScope -Parameters @{ Database = $mockDatabase } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Get-DatabaseDefaultTarget -DatabaseObject $Database -CatalogName 'Missing' } |
                    Should-Throw -FullyQualifiedErrorId 'SSDDF0005,*'
            }
        }
    }
}
