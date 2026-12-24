<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Connect-SqlAnalysis' -Tag 'ConnectSqlAnalysis' {
    BeforeAll {
        $mockInstanceName = 'TEST'
        $mockDynamicConnectedStatus = $true

        $mockNewObject_MicrosoftAnalysisServicesServer = {
            return New-Object -TypeName Object |
                Add-Member -MemberType 'NoteProperty' -Name 'Connected' -Value $mockDynamicConnectedStatus -PassThru |
                Add-Member -MemberType 'ScriptMethod' -Name 'Connect' -Value {
                    param
                    (
                        [Parameter(Mandatory = $true)]
                        [ValidateNotNullOrEmpty()]
                        [System.String]
                        $DataSource
                    )

                    if ($DataSource -ne $mockExpectedDataSource)
                    {
                        throw ("Datasource was expected to be '{0}', but was '{1}'." -f $mockExpectedDataSource, $dataSource)
                    }

                    if ($mockThrowInvalidOperation)
                    {
                        throw 'Unable to connect.'
                    }
                } -PassThru -Force
        }

        $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter = {
            $TypeName -eq 'Microsoft.AnalysisServices.Server'
        }

        $mockSqlCredentialUserName = 'TestUserName12345'
        $mockSqlCredentialPassword = 'StrongOne7.'
        $mockSqlCredentialSecurePassword = ConvertTo-SecureString -String $mockSqlCredentialPassword -AsPlainText -Force
        $mockSqlCredential = New-Object -TypeName PSCredential -ArgumentList ($mockSqlCredentialUserName, $mockSqlCredentialSecurePassword)

        $mockNetBiosSqlCredentialUserName = 'DOMAIN\TestUserName12345'
        $mockNetBiosSqlCredentialPassword = 'StrongOne7.'
        $mockNetBiosSqlCredentialSecurePassword = ConvertTo-SecureString -String $mockNetBiosSqlCredentialPassword -AsPlainText -Force
        $mockNetBiosSqlCredential = New-Object -TypeName PSCredential -ArgumentList ($mockNetBiosSqlCredentialUserName, $mockNetBiosSqlCredentialSecurePassword)

        $mockFqdnSqlCredentialUserName = 'TestUserName12345@domain.local'
        $mockFqdnSqlCredentialPassword = 'StrongOne7.'
        $mockFqdnSqlCredentialSecurePassword = ConvertTo-SecureString -String $mockFqdnSqlCredentialPassword -AsPlainText -Force
        $mockFqdnSqlCredential = New-Object -TypeName PSCredential -ArgumentList ($mockFqdnSqlCredentialUserName, $mockFqdnSqlCredentialSecurePassword)

        $mockComputerName = Get-ComputerName
    }

    BeforeEach {
        Mock -CommandName New-Object `
            -MockWith $mockNewObject_MicrosoftAnalysisServicesServer `
            -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Connect-SqlAnalysis').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Connect-SqlAnalysis'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[[-ServerName] <string>] [[-InstanceName] <string>] [[-SetupCredential] <pscredential>] [[-FeatureFlag] <string[]>] [<CommonParameters>]'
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
    }

    Context 'When using feature flag ''AnalysisServicesConnection''' {
        BeforeAll {
            Mock -CommandName Import-SqlDscPreferredModule

            $mockExpectedDataSource = "Data Source=$mockComputerName"
        }

        Context 'When connecting to the default instance using Windows Authentication' {
            It 'Should not throw when connecting' {
                $null = Connect-SQLAnalysis -FeatureFlag 'AnalysisServicesConnection'

                Should-Invoke -CommandName Import-SqlDscPreferredModule -Exactly -Scope It -Times 1
                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
            }

            Context 'When Connected status is $false' {
                BeforeAll {
                    $mockDynamicConnectedStatus = $false
                }

                AfterAll {
                    $mockDynamicConnectedStatus = $true
                }

                It 'Should throw the correct error' {
                    $mockLocalizedString = InModuleScope -ScriptBlock {
                        $script:localizedData.FailedToConnectToAnalysisServicesInstance
                    }

                    $mockErrorRecord = Get-InvalidOperationRecord -Message (
                        $mockLocalizedString -f $mockComputerName
                    )

                    $null = { Connect-SQLAnalysis -FeatureFlag 'AnalysisServicesConnection' } | Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')
                }
            }
        }

        Context 'When connecting to the named instance using Windows Authentication' {
            It 'Should not throw when connecting' {
                $mockExpectedDataSource = "Data Source=$mockComputerName\$mockInstanceName"

                $null = Connect-SQLAnalysis -InstanceName $mockInstanceName -FeatureFlag 'AnalysisServicesConnection'
            }
        }

        Context 'When connecting to the named instance using Windows Authentication impersonation' {
            It 'Should not throw when connecting' {
                $mockExpectedDataSource = "Data Source=$mockComputerName\$mockInstanceName;User ID=$mockSqlCredentialUserName;Password=$mockSqlCredentialPassword"

                $null = Connect-SQLAnalysis -InstanceName $mockInstanceName -SetupCredential $mockSqlCredential -FeatureFlag 'AnalysisServicesConnection'
            }
        }
    }

    Context 'When not using feature flag ''AnalysisServicesConnection''' {
        BeforeAll {
            Mock -CommandName Import-Assembly
        }

        Context 'When connecting to the default instance using Windows Authentication' {
            It 'Should not throw when connecting' {
                $mockExpectedDataSource = "Data Source=$mockComputerName"

                $null = Connect-SQLAnalysis

                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
            }
        }

        Context 'When connecting to the named instance using Windows Authentication' {
            It 'Should not throw when connecting' {
                $mockExpectedDataSource = "Data Source=$mockComputerName\$mockInstanceName"

                $null = Connect-SQLAnalysis -InstanceName $mockInstanceName

                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
            }
        }

        Context 'When connecting to the named instance using Windows Authentication impersonation' {
            Context 'When authentication without NetBIOS domain and Fully Qualified Domain Name (FQDN)' {
                It 'Should not throw when connecting' {
                    $mockExpectedDataSource = "Data Source=$mockComputerName\$mockInstanceName;User ID=$mockSqlCredentialUserName;Password=$mockSqlCredentialPassword"

                    $null = Connect-SQLAnalysis -InstanceName $mockInstanceName -SetupCredential $mockSqlCredential

                    Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
                }
            }

            Context 'When authentication using NetBIOS domain' {
                It 'Should not throw when connecting' {
                    $mockExpectedDataSource = "Data Source=$mockComputerName\$mockInstanceName;User ID=$mockNetBiosSqlCredentialUserName;Password=$mockNetBiosSqlCredentialPassword"

                    $null = Connect-SQLAnalysis -InstanceName $mockInstanceName -SetupCredential $mockNetBiosSqlCredential

                    Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
                }
            }

            Context 'When authentication using Fully Qualified Domain Name (FQDN)' {
                It 'Should not throw when connecting' {
                    $mockExpectedDataSource = "Data Source=$mockComputerName\$mockInstanceName;User ID=$mockFqdnSqlCredentialUserName;Password=$mockFqdnSqlCredentialPassword"

                    $null = Connect-SQLAnalysis -InstanceName $mockInstanceName -SetupCredential $mockFqdnSqlCredential

                    Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
                }
            }
        }

        Context 'When connecting to the default instance using the correct service instance but does not return a correct Analysis Service object' {
            It 'Should throw the correct error' {
                $mockExpectedDataSource = ''

                Mock -CommandName New-Object `
                    -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter

                $mockLocalizedString = InModuleScope -ScriptBlock {
                    $script:localizedData.FailedToConnectToAnalysisServicesInstance
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $mockLocalizedString -f $mockComputerName
                )

                $null = { Connect-SQLAnalysis } | Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')

                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
            }
        }

        Context 'When connecting to the default instance using a Analysis Service instance that does not exist' {
            It 'Should throw the correct error' {
                $mockExpectedDataSource = "Data Source=$mockComputerName"

                # Force the mock of Connect() method to throw 'Unable to connect.'
                $mockThrowInvalidOperation = $true

                $mockLocalizedString = InModuleScope -ScriptBlock {
                    $script:localizedData.FailedToConnectToAnalysisServicesInstance
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $mockLocalizedString -f $mockComputerName
                )

                $null = { Connect-SQLAnalysis } | Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')

                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1

                # Setting it back to the default so it does not disturb other tests.
                $mockThrowInvalidOperation = $false
            }
        }

        # This test is to test the mock so that it throws correct when data source is not the expected data source
        Context 'When connecting to the named instance using another data source then expected' {
            It 'Should throw the correct error' {
                $mockExpectedDataSource = 'Force wrong data source'

                $testParameters = @{
                    ServerName   = 'DummyHost'
                    InstanceName = $mockInstanceName
                }

                $mockLocalizedString = InModuleScope -ScriptBlock {
                    $script:localizedData.FailedToConnectToAnalysisServicesInstance
                }

                $mockErrorRecord = Get-InvalidOperationRecord -Message (
                    $mockLocalizedString -f "$($testParameters.ServerName)\$($testParameters.InstanceName)"
                )

                $null = { Connect-SQLAnalysis @testParameters } | Should-Throw -ExceptionMessage ($mockErrorRecord.Exception.Message + '*')

                Should-Invoke -CommandName New-Object -Exactly -ParameterFilter $mockNewObject_MicrosoftAnalysisServicesServer_ParameterFilter -Scope It -Times 1
            }
        }
    }
}
