[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'because ConvertTo-SecureString is used to simplify the tests.')]
param ()

Describe 'Import-SqlDscPreferredModule' -Tag 'Public' {
    Context 'When loading the preferred module fails' {
        BeforeAll {
            $mockModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name    = 'SqlServer'
                Version = [System.Version] '21.1.18068'
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $mockModule
            }

            Mock -CommandName Get-Module
            Mock -CommandName Import-Module -MockWith {
                return $mockModule
            }
        }

        Context 'When the loaded modules cannot be queried' {
            BeforeAll {
                Mock -CommandName Get-Module -MockWith {
                    throw 'Module lookup failed'
                }
            }

            It 'Should stop before importing' {
                $null = { Import-SqlDscPreferredModule } |
                    Should-Throw -ExceptionMessage 'Module lookup failed'

                Should-NotInvoke -CommandName Import-Module
            }
        }

        Context 'When the location cannot be saved' {
            BeforeAll {
                Mock -CommandName Push-Location -MockWith {
                    throw 'Push failed'
                }
            }

            It 'Should stop before importing' {
                $null = { Import-SqlDscPreferredModule } |
                    Should-Throw -ExceptionMessage 'Push failed'

                Should-NotInvoke -CommandName Import-Module
            }
        }

        Context 'When the import fails' {
            BeforeAll {
                Mock -CommandName Import-Module -MockWith {
                    throw 'Import failed'
                }
            }

            It 'Should restore the location' {
                $null = { Import-SqlDscPreferredModule } |
                    Should-Throw -ExceptionMessage 'Import failed'

                Should-Invoke -CommandName Pop-Location -Exactly -Times 1 -Scope It
            }
        }

        Context 'When the location cannot be restored' {
            BeforeAll {
                Mock -CommandName Pop-Location -MockWith {
                    throw 'Pop failed'
                }
            }

            It 'Should report the restore failure' {
                $null = { Import-SqlDscPreferredModule } |
                    Should-Throw -ExceptionMessage 'Pop failed'
            }
        }
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            # cSpell: disable-next
            MockExpectedParameters = '[[-Name] <string>] [-Force] [<CommonParameters>]'
        }
    ) {
        $result = (Get-Command -Name 'Import-SqlDscPreferredModule').ParameterSets |
            Where-Object -FilterScript {
                $_.Name -eq $mockParameterSetName
            } |
            Select-Object -Property @(
                @{
                    Name = 'ParameterSetName'
                    Expression = { $_.Name }
                },
                @{
                    Name = 'ParameterListAsString'
                    Expression = { $_.ToString() }
                }
            )

        $result.ParameterSetName | Should-Be $MockParameterSetName
        $result.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    BeforeAll {
        <#
            This is the path to the latest version of SQLPS, to test that only the
            newest SQLPS module is returned.
        #>
        $sqlPsLatestModulePath = 'C:\Program Files (x86)\Microsoft SQL Server\130\Tools\PowerShell\Modules\SQLPS\Sqlps.ps1'

        <#
            For SQLPS module this should be the root of the module.
            The .psd1 file is parsed from the module full path in the code.
        #>
        $sqlPsExpectedModulePath = Split-Path -Path $sqlPsLatestModulePath -Parent


        $mockImportModule = {
            $moduleNameToImport = $ModuleInfo.Name

            if ($moduleNameToImport -ne $mockExpectedModuleNameToImport)
            {
                throw ('Wrong module was loaded. Expected {0}, but was {1}.' -f $mockExpectedModuleNameToImport, $moduleNameToImport)
            }

            switch ($moduleNameToImport)
            {
                'SqlServer'
                {
                    $importModuleResult = @{
                        ModuleType = 'Script'
                        Version = '21.0.17279'
                        Name = $moduleNameToImport
                        Path = 'C:\Program Files\WindowsPowerShell\Modules\SqlServer\21.0.17279\SqlServer.psm1'
                    }
                }

                $sqlPsExpectedModulePath
                {
                    # Can not use $Name because that contain the path to the module manifest.
                    $importModuleResult = @(
                        @{
                            ModuleType = 'Script'
                            Version = '0.0'
                            # Intentionally formatted to correctly mimic a real run.
                            Name = 'Sqlps'
                            Path = $sqlPsLatestModulePath
                        }
                        @{
                            ModuleType = 'Manifest'
                            Version = '1.0'
                            # Intentionally formatted to correctly mimic a real run.
                            Name = 'sqlps'
                            Path = $sqlPsLatestModulePath
                        }
                    )
                }
            }

            return $importModuleResult
        }

        Mock -CommandName Push-Location
        Mock -CommandName Pop-Location
    }

    Context 'When module SqlServer is already loaded into the session' {
        BeforeAll {
            Mock -CommandName Import-Module

            $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SqlServer'
                Version = [Version]::new(21, 1, 18068)
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $sqlServerModule
            }
        }

        It 'Should use the already loaded module and not call Import-Module' {
            Mock -CommandName Get-Module -MockWith {
                return $sqlServerModule
            }

            $null = Import-SqlDscPreferredModule

            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 0
        }
    }

    Context 'When module SQLPS is already loaded into the session' {
        BeforeAll {
            Mock -CommandName Import-Module

            $sqlpsModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SQLPS'
                Path = 'C:\Program Files (x86)\Microsoft SQL Server\130\Tools\PowerShell\Modules\SQLPS\Sqlps.ps1'
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $sqlpsModule
            }

            Mock -CommandName Get-Module -MockWith {
                return $sqlpsModule
            }
        }

        It 'Should use the already loaded module and not call Import-Module' {
            $null = Import-SqlDscPreferredModule

            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 0
        }
    }

    Context 'When module SqlServer exists, but not loaded into the session' {
        BeforeAll {
            Mock -CommandName Import-Module -MockWith $mockImportModule
            Mock -CommandName Get-Module

            $sqlServerModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SqlServer'
                Version = [Version]::new(21, 1, 18068)
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $sqlServerModule
            }

            $mockExpectedModuleNameToImport = 'SqlServer'
        }

        It 'Should import the SqlServer module without throwing' {
            $null = Import-SqlDscPreferredModule

            Should-Invoke -CommandName Get-SqlDscPreferredModule -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Push-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Pop-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 1
        }
    }

    Context 'When the specific module exists, but not loaded into the session' {
        BeforeAll {
            Mock -CommandName Import-Module -MockWith $mockImportModule
            Mock -CommandName Get-Module

            $otherModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'OtherModule'
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $otherModule
            }

            $mockExpectedModuleNameToImport = 'OtherModule'
        }

        It 'Should import the SqlServer module without throwing' {
            $null = Import-SqlDscPreferredModule -Name 'OtherModule'

            Should-Invoke -CommandName Get-SqlDscPreferredModule -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Push-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Pop-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 1
        }
    }

    Context 'When only module SQLPS exists, but not loaded into the session, and using -Force' {
        BeforeAll {
            Mock -CommandName Import-Module -MockWith $mockImportModule
            Mock -CommandName Remove-Module

            $sqlpsModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SQLPS'
                Path = $sqlPsExpectedModulePath
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $sqlpsModule
            }

            $mockExpectedModuleNameToImport = 'SQLPS'
        }

        It 'Should import the SQLPS module without throwing' {
            $null = Import-SqlDscPreferredModule -Force

            Should-Invoke -CommandName Get-SqlDscPreferredModule -Exactly -ParameterFilter {
                $PesterBoundParameters.ContainsKey('Refresh') -and $Refresh -eq $true
            } -Scope It -Times 1

            Should-Invoke -CommandName Push-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Pop-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-Module -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 1
        }
    }

    Context 'When neither SqlServer or SQLPS exists' {
        BeforeAll {
            Mock -CommandName Import-Module
            Mock -CommandName Get-Module
            Mock -CommandName Get-SqlDscPreferredModule { throw "Could not find the module" }
        }

        It 'Should throw the correct error message' {
            $mockErrorMessage = InModuleScope -ScriptBlock {
                $script:localizedData.PreferredModule_FailedFinding
            }

            $null = { Import-SqlDscPreferredModule } | Should-Throw -ExceptionMessage $mockErrorMessage

            Should-Invoke -CommandName Get-Module -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Get-SqlDscPreferredModule -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Push-Location -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Pop-Location -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 0
        }
    }

    Context 'When forcibly importing a specific preferred module but only SQLPS is available' {
        BeforeAll {
            Mock -CommandName Import-Module -MockWith $mockImportModule
            Mock -CommandName Get-Module
            Mock -CommandName Remove-Module

            $sqlpsModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SQLPS'
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $sqlpsModule
            }

            $mockExpectedModuleNameToImport = 'SQLPS'
        }

        It 'Should import the SQLPD module without throwing' {
            $null = Import-SqlDscPreferredModule -Name 'OtherModule' -Force

            Should-Invoke -CommandName Get-SqlDscPreferredModule -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-Module -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Remove-Module -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Push-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Pop-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 1
        }
    }
}
