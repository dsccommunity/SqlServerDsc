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

        BeforeDiscovery {
            $mockForceFailureCases = @(
                @{
                    MockFailedCommand = 'Get-SqlDscPreferredModule'
                    MockSkippedCommand = 'Get-Module'
                    ExpectedErrorId = 'ISDPM0001'
                }
                @{
                    MockFailedCommand = 'Get-Module'
                    MockSkippedCommand = 'Remove-Module'
                    ExpectedErrorId = 'MockModuleError'
                }
                @{
                    MockFailedCommand = 'Remove-Module'
                    MockSkippedCommand = 'Push-Location'
                    ExpectedErrorId = 'MockModuleError'
                }
            )
        }

        Context 'When <MockFailedCommand> fails during a force reload' -ForEach $mockForceFailureCases {
            BeforeAll {
                Mock -CommandName Get-Module -MockWith {
                    return $mockModule
                }

                $mockModuleError = [System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new('Module operation failed'),
                    'MockModuleError',
                    [System.Management.Automation.ErrorCategory]::InvalidOperation,
                    'SqlServer'
                )

                $expectedMessage = $mockModuleError.Exception.Message

                if ($ExpectedErrorId -eq 'ISDPM0001')
                {
                    $expectedMessage = InModuleScope -ScriptBlock {
                        $script:localizedData.PreferredModule_FailedFinding
                    }
                }

                Mock -CommandName $MockFailedCommand -MockWith {
                    # Preserve the common parameter when simulating a cmdlet error.
                    $mockErrorParameters = @{ ErrorRecord = $mockModuleError }

                    if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                    {
                        $mockErrorParameters.ErrorAction = $PesterBoundParameters.ErrorAction
                    }

                    Write-Error @mockErrorParameters
                }
            }

            It 'Should report the failure without importing and let the caller continue by default' {
                $result = Invoke-DefaultErrorAction -ScriptBlock { Import-SqlDscPreferredModule -Force }

                $result.Output.Count | Should-Be 0
                $result.Errors.Count | Should-Be 1
                ($result.Errors[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be $ExpectedErrorId
                $result.Errors[0].Exception.Message | Should-Be $expectedMessage
                $result.Errors[0].Exception.GetBaseException() | Should-Be $mockModuleError.Exception
                $result.Continued | Should-BeTrue

                Should-NotInvoke -CommandName $MockSkippedCommand
                Should-NotInvoke -CommandName Import-Module
            }

            It 'Should transfer control to catch without importing with ErrorAction Stop' {
                $result = @(
                    try
                    {
                        Import-SqlDscPreferredModule -Force -ErrorAction 'Stop'
                        'Unexpected continuation'
                    }
                    catch
                    {
                        $_
                    }
                )

                $result.Count | Should-Be 1
                $result[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                ($result[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be $ExpectedErrorId
                $result[0].Exception.Message | Should-Be $expectedMessage
                $result[0].Exception.GetBaseException() | Should-Be $mockModuleError.Exception

                Should-NotInvoke -CommandName $MockSkippedCommand
                Should-NotInvoke -CommandName Import-Module
            }
        }

        Context 'When the loaded modules cannot be queried without Force' {
            BeforeAll {
                Mock -CommandName Get-Module -MockWith {
                    throw 'Module lookup failed'
                }
            }

            It 'Should stop before importing' {
                $null = { Import-SqlDscPreferredModule -ErrorAction 'Stop' } |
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
                Mock -CommandName Push-Location -MockWith {
                    Microsoft.PowerShell.Management\Push-Location
                }

                Mock -CommandName Pop-Location -MockWith {
                    Microsoft.PowerShell.Management\Pop-Location
                }

                Mock -CommandName Import-Module -MockWith {
                    Set-Location -LiteralPath $TestDrive
                    throw [System.InvalidOperationException]::new('Import failed')
                }
            }

            BeforeEach {
                $previousLocation = (Get-Location).Path
            }

            AfterEach {
                Set-Location -LiteralPath $previousLocation
            }

            It 'Should restore the location and let the caller continue by default' {
                $result = Invoke-DefaultErrorAction -ScriptBlock { Import-SqlDscPreferredModule }

                $result.Output.Count | Should-Be 0
                $result.Errors.Count | Should-Be 1
                $result.Errors[0].Exception | Should-HaveType ([System.InvalidOperationException])
                $result.Errors[0].Exception.Message | Should-Be 'Import failed'
                $result.Continued | Should-BeTrue
                (Get-Location).Path | Should-Be $previousLocation
            }

            It 'Should restore the location and transfer control to a typed catch with ErrorAction Stop' {
                $result = @(
                    try
                    {
                        Import-SqlDscPreferredModule -ErrorAction 'Stop'
                        'Unexpected continuation'
                    }
                    catch [System.InvalidOperationException]
                    {
                        $_
                    }
                )

                $result.Count | Should-Be 1
                $result[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
                $result[0].Exception.Message | Should-Be 'Import failed'
                (Get-Location).Path | Should-Be $previousLocation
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
        Mock -CommandName Remove-Module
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

            Mock -CommandName Get-Module -MockWith {
                return $sqlServerModule
            }
        }

        It 'Should use the already loaded module' {
            $null = Import-SqlDscPreferredModule

            Should-NotInvoke -CommandName Remove-Module
            Should-NotInvoke -CommandName Import-Module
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

        It 'Should use the already loaded module' {
            $null = Import-SqlDscPreferredModule

            Should-NotInvoke -CommandName Remove-Module
            Should-NotInvoke -CommandName Import-Module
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
            Mock -CommandName Get-Module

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
            Should-NotInvoke -CommandName Remove-Module
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 1
        }
    }

    Context 'When forcing a reload of SQLPS after the requested module is unavailable' {
        BeforeAll {
            Mock -CommandName Import-Module -MockWith $mockImportModule

            $sqlpsModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SQLPS'
            }

            $mockLoadedSqlPsModule = New-MockObject -Type 'PSModuleInfo' -Properties @{
                Name = 'SQLPS'
                Version = [System.Version]::new(1, 0)
            }

            Mock -CommandName Get-Module -MockWith {
                return $mockLoadedSqlPsModule
            }

            Mock -CommandName Get-SqlDscPreferredModule -MockWith {
                return $sqlpsModule
            }

            $mockExpectedModuleNameToImport = 'SQLPS'
        }

        It 'Should remove the loaded SQLPS module and import the preferred version' {
            $result = @(Import-SqlDscPreferredModule -Name 'OtherModule' -Force)

            $result.Count | Should-Be 0
            Should-Invoke -CommandName Get-SqlDscPreferredModule -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-Module -Exactly -Scope It -Times 1 -ParameterFilter {
                $Name -contains 'SQLPS' -and $Name -contains 'OtherModule' -and $Name -contains 'SQLASCmdlets'
            }
            Should-Invoke -CommandName Remove-Module -Exactly -Scope It -Times 1 -ParameterFilter {
                $ModuleInfo.Count -eq 1 -and $ModuleInfo[0] -eq $mockLoadedSqlPsModule
            }
            Should-Invoke -CommandName Push-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Pop-Location -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Import-Module -Exactly -Scope It -Times 1
        }
    }
}
