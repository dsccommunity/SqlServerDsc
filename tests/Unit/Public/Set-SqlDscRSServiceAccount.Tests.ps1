[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSServiceAccount' {
    Context 'When validating parameter sets' {
        It 'Should have the correct parameters in parameter set <ExpectedParameterSetName>' -ForEach @(
            @{
                ExpectedParameterSetName = '__AllParameterSets'
                ExpectedParameters = '[-Configuration] <Object> [-Credential] <pscredential> [-UseBuiltInAccount] [-RestartService] [-PassThru] [-Force] [-SuppressUrlReservationWarning] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $result = (Get-Command -Name 'Set-SqlDscRSServiceAccount').ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $ExpectedParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $result.ParameterSetName | Should-Be $ExpectedParameterSetName
            $result.ParameterListAsString | Should-Be $ExpectedParameters
        }
    }

    Context 'When setting service account successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set service account without errors' {
            $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'SetWindowsServiceIdentity' -and
                $Arguments.UseBuiltInAccount -eq $false -and
                $Arguments.Account -eq 'DOMAIN\ServiceAccount'
            } -Times 1
        }

        It 'Should not return anything by default' {
            $result = $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -Confirm:$false

            $result | Should-BeFalsy
        }
    }

    Context 'When setting built-in service account' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'NT SERVICE\SQLServerReportingServices',
                (ConvertTo-SecureString -String 'dummy' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set built-in service account' {
            $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -UseBuiltInAccount -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $Arguments.UseBuiltInAccount -eq $true
            } -Times 1
        }
    }

    Context 'When setting service account with PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Restart-SqlDscRSService
        }

        It 'Should return the configuration CIM instance' {
            $result = @($mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -PassThru -Force)

            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockCimInstance
            Should-NotInvoke -CommandName Restart-SqlDscRSService
        }
    }

    Context 'When setting service account with Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set service account without confirmation' {
            $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -Force

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    BeforeDiscovery {
        $operationFailures = @(
            @{
                MockFailedOperation = 'identity change'
                ExpectedCause       = 'The provider could not set the service identity.'
                ExpectedRestart     = $false
            }
            @{
                MockFailedOperation = 'non-terminating restart'
                ExpectedCause       = 'The service did not restart.'
                ExpectedRestart     = $true
            }
            @{
                MockFailedOperation = 'terminating restart'
                ExpectedCause       = 'The service could not start.'
                ExpectedRestart     = $true
            }
        )
    }

    Context 'When the <MockFailedOperation> fails' -ForEach $operationFailures {
        BeforeAll {
            $mockFailedConfiguration = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }
            $mockNextConfiguration = [PSCustomObject] @{
                InstanceName = 'PBIRS'
                ServiceName  = 'PowerBIReportServer'
            }
            $serviceAccountParameters = @{
                Credential                    = [System.Management.Automation.PSCredential]::new(
                    'DOMAIN\ServiceAccount',
                    (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
                )
                RestartService                = $true
                PassThru                      = $true
                Force                         = $true
                SuppressUrlReservationWarning = $true
            }

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Restart-SqlDscRSService

            if ($ExpectedRestart)
            {
                $expectedMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Set_SqlDscRSServiceAccount_FailedToRestart
                }

                Mock -CommandName Restart-SqlDscRSService -ParameterFilter {
                    $ServiceName -eq 'SQLServerReportingServices'
                } -MockWith {
                    if ($MockFailedOperation -eq 'non-terminating restart')
                    {
                        $mockErrorParameters = @{ Message = $ExpectedCause }

                        if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                        {
                            $mockErrorParameters.ErrorAction = $PesterBoundParameters.ErrorAction
                        }

                        Write-Error @mockErrorParameters
                    }
                    else
                    {
                        throw $ExpectedCause
                    }
                }
            }
            else
            {
                $expectedMessage = InModuleScope -ScriptBlock {
                    $script:localizedData.Set_SqlDscRSServiceAccount_FailedToSet
                }

                Mock -CommandName Invoke-RsCimMethod -ParameterFilter {
                    $CimInstance.InstanceName -eq 'SSRS'
                } -MockWith {
                    throw $ExpectedCause
                }
            }

            $expectedMessage = $expectedMessage -f $mockFailedConfiguration.InstanceName
        }

        It 'Should report the failure without emitting configuration and let the caller continue by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                $mockFailedConfiguration | Set-SqlDscRSServiceAccount @serviceAccountParameters
            }

            $result.Output.Count | Should-Be 0
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].FullyQualifiedErrorId | Should-Be 'SSRSSA0001,Set-SqlDscRSServiceAccount'
            $result.Errors[0].CategoryInfo.Category | Should-Be 'InvalidOperation'
            $result.Errors[0].TargetObject | Should-BeSame $mockFailedConfiguration
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Errors[0].Exception.InnerException.Message | Should-Be $ExpectedCause
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It

            if ($ExpectedRestart)
            {
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-NotInvoke -CommandName Restart-SqlDscRSService
            }
        }

        It 'Should return the next configuration after reporting the failure by default' {
            $result = Invoke-DefaultErrorAction -ScriptBlock {
                @($mockFailedConfiguration, $mockNextConfiguration) |
                    Set-SqlDscRSServiceAccount @serviceAccountParameters
            }

            $result.Output.Count | Should-Be 1
            $result.Output[0] | Should-BeSame $mockNextConfiguration
            $result.Errors.Count | Should-Be 1
            $result.Errors[0].Exception.Message | Should-Be $expectedMessage
            $result.Continued | Should-BeTrue
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'PBIRS'
            }
            Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceName -eq 'PowerBIReportServer'
            }
        }

        It 'Should let a guarded caller catch the failure before processing the next configuration' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                @($mockFailedConfiguration, $mockNextConfiguration) |
                    Set-SqlDscRSServiceAccount @serviceAccountParameters -ErrorAction 'Stop'
            }

            $result.Output.Count | Should-Be 0
            $result.Error.FullyQualifiedErrorId | Should-Be 'SSRSSA0001,Set-SqlDscRSServiceAccount'
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $result.Error.Exception.InnerException.Message | Should-Be $ExpectedCause
            $result.Continued | Should-BeFalse
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'SSRS'
            }
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter {
                $CimInstance.InstanceName -eq 'PBIRS'
            }

            if ($ExpectedRestart)
            {
                Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-NotInvoke -CommandName Restart-SqlDscRSService
            }
        }
    }

    Context 'When the CIM provider discloses credentials in an identity change failure' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }
            $mockPassword = 'TestPassword#123'
            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String $mockPassword -AsPlainText -Force)
            )
            $expectedMessage = InModuleScope -ScriptBlock {
                $script:localizedData.Set_SqlDscRSServiceAccount_FailedToSet
            }
            $expectedMessage = $expectedMessage -f $mockConfiguration.InstanceName

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                $mockProviderCause = [System.Exception]::new("Account: $($Arguments.Account). Password: $($Arguments.Password).")
                throw [System.InvalidOperationException]::new('The CIM provider rejected the credentials.', $mockProviderCause)
            }
        }

        It 'Should emit an identity change error without exposing credentials' {
            $result = Invoke-GuardedErrorAction -ScriptBlock {
                Set-SqlDscRSServiceAccount -Configuration $mockConfiguration -Credential $mockCredential -Force -ErrorAction 'Stop'
            }

            $result.Output.Count | Should-Be 0
            $result.Error.Exception.Message | Should-Be $expectedMessage
            $exceptionText = $result.Error.Exception.ToString()
            $exceptionText.Contains($mockCredential.UserName) | Should-BeFalse
            $exceptionText.Contains($mockPassword) | Should-BeFalse
            $result.Continued | Should-BeFalse
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should not call Invoke-RsCimMethod' {
            $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -WhatIf

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
        }

        It 'Should set service account' {
            Set-SqlDscRSServiceAccount -Configuration $mockCimInstance -Credential $mockCredential -Confirm:$false

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When using RestartService switch' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
                ServiceName  = 'SQLServerReportingServices'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\ServiceAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Restart-SqlDscRSService
        }

        It 'Should restart the service and return the configuration' {
            $result = @(
                $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -RestartService -PassThru -Force
            )

            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockCimInstance

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Restart-SqlDscRSService -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServiceName -eq 'SQLServerReportingServices' -and
                $Force -eq $true
            }
        }
    }

    Context 'When service account changes and SuppressUrlReservationWarning is not specified' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName                 = 'SSRS'
                WindowsServiceIdentityActual = 'DOMAIN\OldAccount'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\NewAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Write-Warning
        }

        It 'Should warn about URL reservations without logging the service account credentials' {
            $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -Confirm:$false

            $expectedWarning = InModuleScope -ScriptBlock {
                $script:localizedData.Set_SqlDscRSServiceAccount_UrlReservationWarning
            }

            Should-Invoke -CommandName Write-Warning -Exactly -Times 1 -Scope It -ParameterFilter {
                $Message -eq $expectedWarning
            }
        }
    }

    Context 'When service account changes and SuppressUrlReservationWarning is specified' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName                 = 'SSRS'
                WindowsServiceIdentityActual = 'DOMAIN\OldAccount'
            }

            $mockCredential = [System.Management.Automation.PSCredential]::new(
                'DOMAIN\NewAccount',
                (ConvertTo-SecureString -String 'P@ssw0rd' -AsPlainText -Force)
            )

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Write-Warning
        }

        It 'Should not write a warning about URL reservations' {
            $mockCimInstance | Set-SqlDscRSServiceAccount -Credential $mockCredential -SuppressUrlReservationWarning -Confirm:$false

            Should-Invoke -CommandName Write-Warning -Exactly -Times 0
        }
    }
}
