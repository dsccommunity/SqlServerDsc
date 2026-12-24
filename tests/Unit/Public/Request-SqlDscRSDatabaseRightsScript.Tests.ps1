[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Request-SqlDscRSDatabaseRightsScript' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Request-SqlDscRSDatabaseRightsScript').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Request-SqlDscRSDatabaseRightsScript'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [-DatabaseName] <string> [-UserName] <string> [-IsRemote] [-UseSqlAuthentication] [<CommonParameters>]'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Request-SqlDscRSDatabaseRightsScript'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('Configuration')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Request-SqlDscRSDatabaseRightsScript').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
        }
    }

    Context 'When generating database rights script with default parameters' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'GRANT SELECT ON [ReportServer] TO [NT SERVICE\SQLServerReportingServices]'
                }
            }
        }

        It 'Should generate script without errors' {
            $null = & ({ $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'NT SERVICE\SQLServerReportingServices' })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseRightsScript' -and
                $Arguments.DatabaseName -eq 'ReportServer' -and
                $Arguments.UserName -eq 'NT SERVICE\SQLServerReportingServices' -and
                $Arguments.IsRemote -eq $false -and
                $Arguments.IsWindowsUser -eq $true
            } -Times 1
        }

        It 'Should return the script as a string' {
            $result = $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'NT SERVICE\SQLServerReportingServices'

            $result | Should-Be 'GRANT SELECT ON [ReportServer] TO [NT SERVICE\SQLServerReportingServices]'
        }
    }

    Context 'When generating database rights script for remote database' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'GRANT SELECT ON [ReportServer] TO [DOMAIN\SQLRSUser]'
                }
            }
        }

        It 'Should set IsRemote to true' {
            $null = & ({ $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'DOMAIN\SQLRSUser' -IsRemote })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.IsRemote -eq $true
            } -Times 1
        }
    }

    Context 'When generating database rights script for SQL Server authentication user' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'GRANT SELECT ON [ReportServer] TO [sqluser]'
                }
            }
        }

        It 'Should set IsWindowsUser to false when UseSqlAuthentication is specified' {
            $null = & ({ $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'sqluser' -UseSqlAuthentication })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.IsWindowsUser -eq $false
            } -Times 1
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'GRANT SELECT ON [ReportServer] TO [NT SERVICE\SQLServerReportingServices]'
                }
            }
        }

        It 'Should generate script' {
            $null = & ({ Request-SqlDscRSDatabaseRightsScript -Configuration $mockCimInstance -DatabaseName 'ReportServer' -UserName 'NT SERVICE\SQLServerReportingServices' })

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCimException = [System.InvalidOperationException]::new('Method GenerateDatabaseRightsScript() failed with an error.')

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw $mockCimException
            }
        }

        It 'Should report the CIM failure and its cause without returning a script' {
            $requestParameters = @{
                Configuration = $mockCimInstance
                DatabaseName  = 'ReportServer'
                UserName      = 'NT SERVICE\SQLServerReportingServices'
            }

            $errorRecord = { Request-SqlDscRSDatabaseRightsScript @requestParameters } | Should-Throw
            $errorRecord.FullyQualifiedErrorId | Should-Be 'RSRDBRS0001,Request-SqlDscRSDatabaseRightsScript'
            $errorRecord.Exception.InnerException | Should-HaveType ([System.InvalidOperationException])
            $errorRecord.Exception.InnerException.Message | Should-Be $mockCimException.Message
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
        }
    }

    BeforeDiscovery {
        $invalidRemoteAccounts = @(
            @{ Format = 'missing separator'; UserName = 'SQLRSUser' }
            @{ Format = 'repeated separators'; UserName = 'DOMAIN\SUB\SQLRSUser' }
            @{ Format = 'trailing separator'; UserName = 'DOMAIN\' }
            @{ Format = 'empty domain'; UserName = '\SQLRSUser' }
        )
    }

    Context 'When a remote Windows account has <Format>' -ForEach $invalidRemoteAccounts {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $requestParameters = @{
                DatabaseName = 'ReportServer'
                UserName     = $UserName
                IsRemote     = $true
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'Unexpected script'
                }
            }
        }

        It 'Should report an argument error without a script' {
            $errorRecord = { $mockCimInstance | Request-SqlDscRSDatabaseRightsScript @requestParameters } | Should-Throw
            $errorRecord.FullyQualifiedErrorId | Should-Be 'UserName,Request-SqlDscRSDatabaseRightsScript'
            $errorRecord.Exception | Should-HaveType ([System.ArgumentException])
            $errorRecord.Exception.ParamName | Should-Be 'UserName'
            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }

        It 'Should let a typed catch handle the argument error with ErrorAction Stop' {
            $errorRecord = $null
            $scriptOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                $mockCimInstance | Request-SqlDscRSDatabaseRightsScript @requestParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $scriptOutput.Add($_) }
            }
            catch [System.ArgumentException]
            {
                $errorRecord = $_
            }

            $errorRecord.FullyQualifiedErrorId | Should-Be 'UserName,Request-SqlDscRSDatabaseRightsScript'
            $errorRecord.Exception.ParamName | Should-Be 'UserName'
            $scriptOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    Context 'When IsRemote is used with Windows authentication and valid username format' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'GRANT SELECT ON [ReportServer] TO [DOMAIN\SQLRSUser]'
                }
            }
        }

        It 'Should not throw for valid <domain>\<username> format with IsRemote' {
            $null = $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'DOMAIN\SQLRSUser' -IsRemote

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseRightsScript'
            } -Times 1
        }

        It 'Should call Invoke-RsCimMethod with correct parameters for valid username' {
            $null = $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'DOMAIN\SQLRSUser' -IsRemote

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseRightsScript' -and
                $Arguments.DatabaseName -eq 'ReportServer' -and
                $Arguments.UserName -eq 'DOMAIN\SQLRSUser' -and
                $Arguments.IsRemote -eq $true -and
                $Arguments.IsWindowsUser -eq $true
            } -Times 1
        }
    }

    Context 'When IsRemote is used with SQL Server authentication' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return [PSCustomObject] @{
                    Script = 'GRANT SELECT ON [ReportServer] TO [SqlUser]'
                }
            }
        }

        It 'Should not validate username format with UseSqlAuthentication' {
            $null = $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'SqlUser' -IsRemote -UseSqlAuthentication

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseRightsScript'
            } -Times 1
        }

        It 'Should call Invoke-RsCimMethod with correct parameters for SQL authentication' {
            $null = $mockCimInstance | Request-SqlDscRSDatabaseRightsScript -DatabaseName 'ReportServer' -UserName 'SqlUser' -IsRemote -UseSqlAuthentication

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'GenerateDatabaseRightsScript' -and
                $Arguments.DatabaseName -eq 'ReportServer' -and
                $Arguments.UserName -eq 'SqlUser' -and
                $Arguments.IsRemote -eq $true -and
                $Arguments.IsWindowsUser -eq $false
            } -Times 1
        }
    }
}
