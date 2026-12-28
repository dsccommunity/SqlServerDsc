[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSPackage' -Tag 'Public' {
    Context 'When the package version cannot be read' {
        BeforeAll {
            Mock -CommandName Get-FileVersion -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscRSPackage -FilePath 'ReportServer.exe' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When using the FilePath parameter' {
        Context 'When the file is a valid SSRS executable' {
            BeforeAll {
                # Create a mock file in TestDrive
                $script:mockFilePath = Join-Path -Path $TestDrive -ChildPath 'SQLServerReportingServices.exe'
                $null = New-Item -Path $script:mockFilePath -ItemType File -Force

                Mock -CommandName Get-FileVersion -MockWith {
                    return [PSCustomObject]@{
                        ProductName    = 'Microsoft SQL Server Reporting Services'
                        ProductVersion = '15.0.8963.8162'
                        FileVersion    = '2019.150.8963.8162'
                        FileName       = $script:mockFilePath
                    }
                }
            }

            It 'Should return the version information' {
                $result = Get-SqlDscRSPackage -FilePath $script:mockFilePath

                $result | Should-BeTruthy
                $result.ProductName | Should-Be 'Microsoft SQL Server Reporting Services'
                $result.ProductVersion | Should-Be '15.0.8963.8162'

                Should-Invoke -CommandName Get-FileVersion -Exactly -Scope It -Times 1
            }
        }

        Context 'When the file is a valid PBIRS executable' {
            BeforeAll {
                # Create a mock file in TestDrive
                $script:mockFilePath = Join-Path -Path $TestDrive -ChildPath 'PBIReportServer.exe'
                $null = New-Item -Path $script:mockFilePath -ItemType File -Force

                Mock -CommandName Get-FileVersion -MockWith {
                    return [PSCustomObject]@{
                        ProductName    = 'Microsoft Power BI Report Server'
                        ProductVersion = '15.0.1111.1234'
                        FileVersion    = '2019.150.1111.1234'
                        FileName       = $script:mockFilePath
                    }
                }
            }

            It 'Should return the version information' {
                $result = Get-SqlDscRSPackage -FilePath $script:mockFilePath

                $result | Should-BeTruthy
                $result.ProductName | Should-Be 'Microsoft Power BI Report Server'
                $result.ProductVersion | Should-Be '15.0.1111.1234'

                Should-Invoke -CommandName Get-FileVersion -Exactly -Scope It -Times 1
            }
        }

        Context 'When the file has an invalid product name' {
            BeforeAll {
                # Create a mock file in TestDrive
                $script:mockFilePath = Join-Path -Path $TestDrive -ChildPath 'SomeProduct.exe'
                $null = New-Item -Path $script:mockFilePath -ItemType File -Force

                Mock -CommandName Get-FileVersion -MockWith {
                    return [PSCustomObject]@{
                        ProductName    = 'Some Other Product'
                        ProductVersion = '1.0.0.0'
                        FileVersion    = '1.0.0.0'
                        FileName       = $script:mockFilePath
                    }
                }
            }

            It 'Should throw an error' {
                $mockErrorMessage = InModuleScope -ScriptBlock {
                    $validProductNames = @(
                        'Microsoft SQL Server Reporting Services'
                        'Microsoft Power BI Report Server'
                    )

                    $script:localizedData.Get_SqlDscRSPackage_InvalidProductName -f 'Some Other Product', ($validProductNames -join "', '")
                }

                $null = { Get-SqlDscRSPackage -FilePath $script:mockFilePath } | Should-Throw -ExceptionMessage $mockErrorMessage
            }
        }

        Context 'When the file has an invalid product name but Force is specified' {
            BeforeAll {
                # Create a mock file in TestDrive
                $script:mockFilePath = Join-Path -Path $TestDrive -ChildPath 'SomeProduct2.exe'
                $null = New-Item -Path $script:mockFilePath -ItemType File -Force

                Mock -CommandName Get-FileVersion -MockWith {
                    return [PSCustomObject]@{
                        ProductName    = 'Some Other Product'
                        ProductVersion = '1.0.0.0'
                        FileVersion    = '1.0.0.0'
                        FileName       = $script:mockFilePath
                    }
                }
            }

            It 'Should return the version information without throwing' {
                $result = Get-SqlDscRSPackage -FilePath $script:mockFilePath -Force

                $result | Should-BeTruthy
                $result.ProductName | Should-Be 'Some Other Product'
                $result.ProductVersion | Should-Be '1.0.0.0'

                Should-Invoke -CommandName Get-FileVersion -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSPackage').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSPackage'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-FilePath] <String> [-Force] [<CommonParameters>]'
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSPackage').OutputType.Name)
            $mockExpectedOutputTypes = @('System.Diagnostics.FileVersionInfo')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
