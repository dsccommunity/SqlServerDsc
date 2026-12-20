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

Describe 'StartupLogRegistry' -Tag 'StartupLogRegistry' {
    Context 'When using the Windows registry' -Skip:([System.Environment]::OSVersion.Platform -ne 'Win32NT') {
        BeforeAll {
            $registryType = InModuleScope -ScriptBlock { [StartupLogRegistry] }
            $argument = '-lC:\Data\mastlog.ldf'
            $sqlRoot = 'SOFTWARE\Microsoft\Microsoft SQL Server'
            $parametersPath = "$sqlRoot\MSSQL.TEST\MSSQLServer\Parameters"
            $testRoot = (Convert-Path -LiteralPath 'TestRegistry:\' -ErrorAction 'Stop') -replace '^HKEY_CURRENT_USER\\'
        }

        BeforeEach {
            # Use a separate key for each test. Pester removes the tree after the tests.
            $fixturePath = "$testRoot\$([System.Guid]::NewGuid())"
            $hive = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($fixturePath)
            $instances = $hive.CreateSubKey("$sqlRoot\Instance Names\SQL")
            $instances.SetValue('TEST', 'MSSQL.TEST')
            $parameters = $null
            $reader = $null
        }

        AfterEach {
            if ($reader)
            {
                $reader.Dispose()
            }
            elseif ($hive)
            {
                $hive.Dispose()
            }

            if ($parameters)
            {
                $parameters.Dispose()
            }

            if ($instances)
            {
                $instances.Dispose()
            }
        }

        Context 'When constructing the reader without a Parameters key' {
            It 'Should fail before returning a reader' {
                { $registryType::new($hive, 'TEST') } | Should-Throw -ExceptionMessage '*SLR0004*'
            }
        }

        Context 'When Read finds duplicate log arguments' {
            It 'Should reject the arguments only after construction' {
                $parameters = $hive.CreateSubKey($parametersPath)
                $parameters.SetValue('SQLArg2', $argument)
                $parameters.SetValue('SQLArg4', '-lC:\Other\mastlog.ldf')
                $reader = $registryType::new($hive, 'TEST')

                { $reader.Read() } | Should-Throw -ExceptionMessage '*SLR0002*'
            }
        }

        Context 'When Read finds only a binary value with a log path' {
            It 'Should reject the value as a startup log argument' {
                $parameters = $hive.CreateSubKey($parametersPath)
                $bytes = [System.Text.Encoding]::Unicode.GetBytes($argument)
                $parameters.SetValue('SQLArg5', $bytes, [Microsoft.Win32.RegistryValueKind]::Binary)
                $reader = $registryType::new($hive, 'TEST')

                { $reader.Read() } | Should-Throw -ExceptionMessage '*SLR0002*'
            }
        }

        Context 'When RestoreTerminator checks an unterminated log argument' {
            BeforeEach {
                $parameters = $hive.CreateSubKey($parametersPath)
                $parameters.SetValue('SQLArg0', '-dmaster.mdf')

                # REG_SZ writes require a terminator. Store the exact bytes as REG_BINARY
                # and simulate only the reported type on this reader until the real write.
                $bytes = [System.Text.Encoding]::Unicode.GetBytes($argument)
                $parameters.SetValue('SQLArg5', $bytes, [Microsoft.Win32.RegistryValueKind]::Binary)
                $reader = $registryType::new($hive, 'TEST')
                $reader | Add-Member -Force -MemberType ScriptMethod -Name QueryValue -Value {
                    param
                    (
                        [Parameter()]
                        [Microsoft.Win32.RegistryKey]
                        $Key,

                        [Parameter()]
                        [System.String]
                        $Name,

                        [Parameter()]
                        [System.Byte[]]
                        $Buffer
                    )

                    $value = $this.psbase.QueryValue($Key, $Name, $Buffer)
                    if ($Name -eq 'SQLArg5' -and $value.Kind -eq [Microsoft.Win32.RegistryValueKind]::Binary)
                    {
                        $value.Kind = [Microsoft.Win32.RegistryValueKind]::String
                    }

                    return $value
                }
            }

            Context 'When the log argument is unchanged' {
                It 'Should restore exactly one UTF-16 terminator on the original value' {
                    $before = $reader.Read()
                    $before.Name | Should-Be 'SQLArg5'
                    $before.Value | Should-BeString -CaseSensitive $argument
                    $before.Terminated | Should-BeFalse

                    $reader.RestoreTerminator($argument)

                    $expected = [System.Text.Encoding]::Unicode.GetBytes($argument + [System.Char] 0)
                    $actual = [System.Byte[]]::new($expected.Length)
                    [System.UInt32] $length = $actual.Length
                    [System.UInt32] $kind = 0
                    $native = $registryType::GetNativeMethods()
                    $queryStatus = $native::RegQueryValueExW(
                        $parameters.Handle, 'SQLArg5', [System.IntPtr]::Zero, [ref] $kind, $actual, [ref] $length
                    )

                    $queryStatus | Should-Be 0
                    $kind | Should-Be 1
                    $length | Should-Be $expected.Length
                    [System.BitConverter]::ToString($actual) | Should-BeString ([System.BitConverter]::ToString($expected))
                    $reader.Read().Terminated | Should-BeTrue
                    $parameters.GetValue('SQLArg0') | Should-Be '-dmaster.mdf'
                }
            }

            Context 'When the log argument changes before the writable reread' {
                It 'Should reject a change before the writable reread and preserve the new value' {
                    $before = $reader.Read()
                    $before.Terminated | Should-BeFalse
                    $replacement = '-lC:\Other\mastlog.ldf'
                    $parameters.SetValue('SQLArg5', $replacement)

                    { $reader.RestoreTerminator($before.Value) } | Should-Throw -ExceptionMessage '*SSDSP0004*'

                    $parameters.GetValue('SQLArg5') | Should-BeString -CaseSensitive $replacement
                }
            }
        }

        Context 'When Dispose closes the reader' {
            It 'Should close the supplied hive handle' {
                $parameters = $hive.CreateSubKey($parametersPath)
                $reader = $registryType::new($hive, 'TEST')
                $handle = $hive.Handle
                $handle.IsClosed | Should-BeFalse

                $reader.Dispose()

                $handle.IsClosed | Should-BeTrue
                { $reader.Read() } | Should-Throw
            }
        }
    }

    Context 'When loading the registry API' {
        It 'Should expose the Unicode registry query' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $native = [StartupLogRegistry]::GetNativeMethods()

                $native.GetMethod('RegQueryValueExW') | Should-BeTruthy
            }
        }
    }

    Context 'When reading the raw bytes of the startup log argument' {
        BeforeAll {
            $registryType = InModuleScope -ScriptBlock { [StartupLogRegistry] }
            $mockArgument = '-l' + ('a' * 75) + '.ldf'
            $mockBytes = [System.Text.Encoding]::Unicode.GetBytes($mockArgument + [System.Char] 0)
        }

        It 'Should recognize the terminator at the end of the actual value' {
            $result = $registryType::Inspect('SQLArg5', 1, $mockBytes, 164)

            $result.Name | Should-Be 'SQLArg5'
            $result.Value | Should-BeString -CaseSensitive $mockArgument
            $result.Terminated | Should-BeTrue
        }

        It 'Should ignore zero bytes beyond the returned length' {
            $result = $registryType::Inspect('SQLArg5', 1, $mockBytes, 162)

            $result.Value | Should-BeString -CaseSensitive $mockArgument
            $result.Terminated | Should-BeFalse
        }

        It 'Should preserve non-ASCII UTF-16 code units' {
            $argument = '-l' + [System.Char] 0x00C5 + [System.Char] 0x6771 + '.ldf'
            $bytes = [System.Text.Encoding]::Unicode.GetBytes($argument)

            $result = $registryType::Inspect('SQLArg1', 1, $bytes, $bytes.Length)

            $result.Value | Should-BeString -CaseSensitive $argument
            $result.Terminated | Should-BeFalse
        }

        It 'Should ignore other argument types and invalid lengths' {
            $other = [System.Text.Encoding]::Unicode.GetBytes('-eERRORLOG')
            $registryType::Inspect('SQLArg0', 1, $other, $other.Length) | Should-BeNull
            $registryType::Inspect('SQLArg2', 3, $mockBytes, 164) | Should-BeNull
            $registryType::Inspect('SQLArg2', 1, $mockBytes, 163) | Should-BeNull
            $registryType::Inspect('SQLArg2', 1, $mockBytes, 166) | Should-BeNull
        }

        It 'Should reject an embedded null character' {
            $bytes = [System.Text.Encoding]::Unicode.GetBytes('-lfile' + [System.Char] 0 + '.ldf')
            { $registryType::Inspect('SQLArg2', 1, $bytes, $bytes.Length) } | Should-Throw
        }
    }
}
