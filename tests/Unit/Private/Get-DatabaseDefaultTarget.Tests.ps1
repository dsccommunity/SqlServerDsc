[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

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

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-DatabaseDefaultTarget').ParameterSets.Count | Should-Be 2
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-DatabaseDefaultTarget'
                MockParameterName  = 'FileGroupType'
                MockExpectedValues = @('RowsFileGroup', 'FileStreamDataFileGroup')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types for parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName         = 'Get-DatabaseDefaultTarget'
                MockParameterSetName    = 'FileGroup'
                MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.FileGroup')
            }
            @{
                MockCommandName         = 'Get-DatabaseDefaultTarget'
                MockParameterSetName    = 'FullTextCatalog'
                MockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.FullTextCatalog')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @(
                    (Get-Command -Name $MockCommandName).ScriptBlock.Attributes |
                        Where-Object -FilterScript {
                            $_ -is [System.Management.Automation.OutputTypeAttribute] -and
                            $_.ParameterSetName -contains $MockParameterSetName
                        } |
                        ForEach-Object -Process { $_.Type.Name }
                )

                Should-BeCollection -Actual $mockOutputTypes -Expected $MockExpectedOutputTypes -IgnoreOrder
            }
        }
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
