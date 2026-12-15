<#
    .SYNOPSIS
        Unit test for StartupParameter class.
#>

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

    $env:SqlServerDscCI = $true

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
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

    Remove-Item -Path 'env:SqlServerDscCI'
}

Describe 'StartupParameters' -Tag 'StartupParameters' {
    Context 'When checking the stored length of SQLArg2' {
        BeforeAll {
            if (-not ('SqlStartupRegistryProbe' -as [System.Type]))
            {
                Add-Type -Path "$PSScriptRoot/../../TestHelpers/SqlStartupRegistryProbe.cs" -ErrorAction 'Stop'
            }

            # The last two bytes are in the buffer for both cases.
            $mockBytes = [System.Text.Encoding]::Unicode.GetBytes('-l' + ('a' * 79) + [System.Char] 0)
        }

        It 'Should detect a stored UTF-16 terminator' {
            $result = [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBytes, 164)

            $result.ByteCount | Should-Be 164
            $result.Terminated | Should-BeTrue
        }

        It 'Should ignore zero bytes beyond the returned length' {
            $result = [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBytes, 162)

            $result.ByteCount | Should-Be 162
            $result.Terminated | Should-BeFalse
        }

        It 'Should reject an incomplete code unit or an invalid byte count' {
            { [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBytes, 163) } | Should-Throw
            { [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBytes, 166) } | Should-Throw
            { [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBytes, 0) } | Should-Throw
        }

        It 'Should reject an unexpected registry type or argument' {
            $mockOtherArgument = [System.Text.Encoding]::Unicode.GetBytes('-eX')

            { [SqlStartupRegistryProbe]::Inspect('SQLArg2', 3, $mockBytes, 164) } | Should-Throw
            $other = [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockOtherArgument, 6)
            $other.IsLogArgument | Should-BeFalse
        }

        It 'Should only allow repair of the exact unterminated log argument' {
            $mockArgument = '-lC:\Å\mastlog.ldf'
            $mockBuffer = [System.Text.Encoding]::Unicode.GetBytes($mockArgument + [System.Char] 0)
            $length = $mockBuffer.Length - 2
            $missing = [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBuffer, $length)
            $complete = [SqlStartupRegistryProbe]::Inspect('SQLArg2', 1, $mockBuffer, $mockBuffer.Length)
            $other = [SqlStartupRegistryProbe]::Inspect('SQLArg3', 1, $mockBuffer, $length)

            $missing.CanRepair($mockArgument) | Should-BeTrue
            $missing.CanRepair($mockArgument.ToUpperInvariant()) | Should-BeFalse
            $complete.CanRepair($mockArgument) | Should-BeFalse
            $complete.Matches($mockArgument) | Should-BeTrue
            $other.CanRepair($mockArgument) | Should-BeFalse
        }
    }

    Context 'When validating the startup string before Alter' {
        It 'Should reject a control character before assignment' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { [StartupParameters]::AssertReplayInput('-lfile.ldf' + [System.Char] 0) } |
                    Should-Throw -ExceptionMessage '*hasControlCharacters=True*'
            }
        }

        It 'Should reject an ordinal difference after assignment' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { [StartupParameters]::AssertReplayAssignment('-lFile.ldf', '-lfile.ldf') } |
                    Should-Throw -ExceptionMessage '*smoMatchesSerialized=False*'
            }
        }
    }

    Context 'When instantiating the class' {
        It 'Should not throw an error' {
            $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                [StartupParameters]::new()
            }
        }

        It 'Should be of the correct type' {
            $mockStartupParametersInstance.GetType().Name | Should-Be 'StartupParameters'
        }
    }

    Context 'When setting and reading single values' {
        It 'Should be able to set value in instance' {
            $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                $startupParametersInstance = [StartupParameters]::new()

                $startupParametersInstance.DataFilePath = $TestDrive
                $startupParametersInstance.LogFilePath = $TestDrive
                $startupParametersInstance.ErrorLogPath = $TestDrive
                $startupParametersInstance.TraceFlag = 4199
                $startupParametersInstance.InternalTraceFlag = 8688

                return $startupParametersInstance
            }
        }

        It 'Should be able read the values from instance' {
            $mockStartupParametersInstance | Should-BeTruthy

            $mockStartupParametersInstance.DataFilePath | Should-Be $TestDrive
            $mockStartupParametersInstance.LogFilePath | Should-Be $TestDrive
            $mockStartupParametersInstance.ErrorLogPath | Should-Be $TestDrive
            $mockStartupParametersInstance.TraceFlag | Should-Be 4199
            $mockStartupParametersInstance.InternalTraceFlag | Should-Be 8688
        }
    }

    Context 'When setting and reading multiple values' {
        It 'Should be able to set value in instance' {
            $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                $startupParametersInstance = [StartupParameters]::new()

                $startupParametersInstance.DataFilePath = @($TestDrive, 'C:\Temp')
                $startupParametersInstance.LogFilePath = @($TestDrive, 'C:\Temp')
                $startupParametersInstance.ErrorLogPath = @($TestDrive, 'C:\Temp')
                $startupParametersInstance.TraceFlag = @(4199, 3226)
                $startupParametersInstance.InternalTraceFlag = @(8678, 8688)

                return $startupParametersInstance
            }
        }

        It 'Should be able read the values from instance' {
            $mockStartupParametersInstance | Should-BeTruthy

            $mockStartupParametersInstance.DataFilePath | Should-BeCollection -Count 2
            $mockStartupParametersInstance.DataFilePath | Should-ContainCollection $TestDrive
            $mockStartupParametersInstance.DataFilePath | Should-ContainCollection 'C:\Temp'

            $mockStartupParametersInstance.LogFilePath | Should-BeCollection -Count 2
            $mockStartupParametersInstance.LogFilePath | Should-ContainCollection $TestDrive
            $mockStartupParametersInstance.LogFilePath | Should-ContainCollection 'C:\Temp'

            $mockStartupParametersInstance.ErrorLogPath | Should-BeCollection -Count 2
            $mockStartupParametersInstance.ErrorLogPath | Should-ContainCollection $TestDrive
            $mockStartupParametersInstance.ErrorLogPath | Should-ContainCollection 'C:\Temp'

            $mockStartupParametersInstance.TraceFlag | Should-BeCollection -Count 2
            $mockStartupParametersInstance.TraceFlag | Should-ContainCollection 4199
            $mockStartupParametersInstance.TraceFlag | Should-ContainCollection 3226

            $mockStartupParametersInstance.InternalTraceFlag | Should-BeCollection -Count 2
            $mockStartupParametersInstance.InternalTraceFlag | Should-ContainCollection 8678
            $mockStartupParametersInstance.InternalTraceFlag | Should-ContainCollection 8688
        }
    }

    Context 'When parsing startup parameters' {
        Context 'When there are only default startup parameters' {
            It 'Should parse the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::Parse('-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf')

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance | Should-BeTruthy
            }

            It 'Should have the correct value for <MockPropertyName>' -ForEach @(
                @{
                    MockPropertyName = 'DataFilePath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                }
                @{
                    MockPropertyName = 'LogFilePath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                }
                @{
                    MockPropertyName = 'ErrorLogPath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                }
            ) {
                $mockStartupParametersInstance.$MockPropertyName | Should-Be $MockExpectedValue
            }

            It 'Should have the correct value for TraceFlag' {
                $mockStartupParametersInstance.TraceFlag | Should-BeFalsy
                $mockStartupParametersInstance.TraceFlag | Should-BeCollection -Count 0
            }

            It 'Should have the correct value for InternalTraceFlag' {
                $mockStartupParametersInstance.InternalTraceFlag | Should-BeFalsy
                $mockStartupParametersInstance.InternalTraceFlag | Should-BeCollection -Count 0
            }
        }

        Context 'When there are a single trace flag' {
            It 'Should parse the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::Parse('-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-T4199')

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance | Should-BeTruthy
            }

            It 'Should have the correct value for <MockPropertyName>' -ForEach @(
                @{
                    MockPropertyName = 'DataFilePath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                }
                @{
                    MockPropertyName = 'LogFilePath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                }
                @{
                    MockPropertyName = 'ErrorLogPath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                }
            ) {
                $mockStartupParametersInstance.$MockPropertyName | Should-Be $MockExpectedValue
            }

            It 'Should have the correct value for TraceFlag' {
                $mockStartupParametersInstance.TraceFlag | Should-BeCollection -Count 1
                $mockStartupParametersInstance.TraceFlag | Should-Be 4199
            }
        }

        Context 'When there are multiple trace flags' {
            It 'Should parse the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::Parse('-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-T4199;-T3226')

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance | Should-BeTruthy
            }

            It 'Should have the correct value for <MockPropertyName>' -ForEach @(
                @{
                    MockPropertyName = 'DataFilePath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf'
                }
                @{
                    MockPropertyName = 'LogFilePath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf'
                }
                @{
                    MockPropertyName = 'ErrorLogPath'
                    MockExpectedValue = 'C:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG'
                }
            ) {
                $mockStartupParametersInstance.$MockPropertyName | Should-Be $MockExpectedValue
            }

            It 'Should have the correct value for TraceFlag' {
                $mockStartupParametersInstance.TraceFlag | Should-BeCollection -Count 2
                $mockStartupParametersInstance.TraceFlag | Should-ContainCollection 4199
                $mockStartupParametersInstance.TraceFlag | Should-ContainCollection 3226
            }
        }

        Context 'When there are a single internal trace flag' {
            It 'Should parse the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::Parse('-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-t8688')

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance | Should-BeTruthy
            }

            # Evaluates that startup parameter '-t' is not also interpreted as '-T'.
            It 'Should have the correct value for TraceFlag' {
                $mockStartupParametersInstance.TraceFlag | Should-BeCollection -Count 0
            }

            It 'Should have the correct value for InternalTraceFlag' {
                $mockStartupParametersInstance.InternalTraceFlag | Should-BeCollection -Count 1
                $mockStartupParametersInstance.InternalTraceFlag | Should-Be 8688
            }
        }

        Context 'When there are multiple internal trace flags' {
            It 'Should parse the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::Parse('-dC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\master.mdf;-eC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\Log\ERRORLOG;-lC:\Program Files\Microsoft SQL Server\MSSQL16.SQL2022\MSSQL\DATA\log.ldf;-t8688;-t8678')

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance | Should-BeTruthy
            }

            It 'Should have the correct value for InternalTraceFlag' {
                $mockStartupParametersInstance.InternalTraceFlag | Should-BeCollection -Count 2
                $mockStartupParametersInstance.InternalTraceFlag | Should-ContainCollection 8688
                $mockStartupParametersInstance.InternalTraceFlag | Should-ContainCollection 8678
            }
        }
    }

    Context 'When converting startup parameters to string representation' {
        BeforeAll {
            $mockDefaultExpectedValue = '-d{0};-e{0};-l{0}' -f $TestDrive
        }

        Context 'When there are no trace flags' {
            It 'Should output the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::new()

                    $startupParametersInstance.DataFilePath = $TestDrive
                    $startupParametersInstance.LogFilePath = $TestDrive
                    $startupParametersInstance.ErrorLogPath = $TestDrive

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance.ToString() | Should-Be $mockDefaultExpectedValue
            }
        }

        Context 'When there are a single trace flag' {
            It 'Should output the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::new()

                    $startupParametersInstance.DataFilePath = $TestDrive
                    $startupParametersInstance.LogFilePath = $TestDrive
                    $startupParametersInstance.ErrorLogPath = $TestDrive
                    $startupParametersInstance.TraceFlag = 4199

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance.ToString() | Should-Be ($mockDefaultExpectedValue + ';-T4199')
            }
        }

        Context 'When there are a single trace flag' {
            It 'Should output the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::new()

                    $startupParametersInstance.DataFilePath = $TestDrive
                    $startupParametersInstance.LogFilePath = $TestDrive
                    $startupParametersInstance.ErrorLogPath = $TestDrive
                    $startupParametersInstance.TraceFlag = @(4199, 3226)

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance.ToString() | Should-BeLikeString ($mockDefaultExpectedValue + '*')
                $mockStartupParametersInstance.ToString() | Should-MatchString -CaseSensitive ';-T4199'
                $mockStartupParametersInstance.ToString() | Should-MatchString -CaseSensitive ';-T3226'
            }
        }

        Context 'When there are a single internal trace flag' {
            It 'Should output the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::new()

                    $startupParametersInstance.DataFilePath = $TestDrive
                    $startupParametersInstance.LogFilePath = $TestDrive
                    $startupParametersInstance.ErrorLogPath = $TestDrive
                    $startupParametersInstance.InternalTraceFlag = 8688

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance.ToString() | Should-Be ($mockDefaultExpectedValue + ';-t8688')
            }
        }

        Context 'When there are multiple internal trace flags' {
            It 'Should output the values correctly' {
                $script:mockStartupParametersInstance = InModuleScope -ScriptBlock {
                    $startupParametersInstance = [StartupParameters]::new()

                    $startupParametersInstance.DataFilePath = $TestDrive
                    $startupParametersInstance.LogFilePath = $TestDrive
                    $startupParametersInstance.ErrorLogPath = $TestDrive
                    $startupParametersInstance.InternalTraceFlag = @(8688, 8678)

                    return $startupParametersInstance
                }

                $mockStartupParametersInstance.ToString() | Should-BeLikeString ($mockDefaultExpectedValue + '*')
                $mockStartupParametersInstance.ToString() | Should-MatchString -CaseSensitive ';-t8688'
                $mockStartupParametersInstance.ToString() | Should-MatchString -CaseSensitive ';-t8678'
            }

            It 'Should not have set any ''-T'' parameters' {
                $mockStartupParametersInstance.ToString() | Should-NotMatchString -CaseSensitive ';-T8688'
                $mockStartupParametersInstance.ToString() | Should-NotMatchString -CaseSensitive ';-T8678'
            }
        }
    }
}
