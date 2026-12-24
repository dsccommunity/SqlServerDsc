[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscSetupLog' -Tag 'Public' {
    BeforeDiscovery {
        $searchFailures = @(
            @{ Scenario = 'before any files are found'; SearchPath = 'C:\SQL' }
            @{ Scenario = 'after an older file is found'; SearchPath = 'C:\SQLWithOlderLog' }
        )
    }

    Context 'When setup summary discovery fails <Scenario>' -ForEach $searchFailures {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }
            Mock -CommandName Get-ChildItem -MockWith {
                if ($Path -eq 'C:\SQLWithOlderLog')
                {
                    [PSCustomObject] @{
                        FullName      = 'C:\SQLWithOlderLog\150\Setup Bootstrap\Log\Summary.txt'
                        LastWriteTime = [System.DateTime]::new(2020, 1, 1)
                    }
                }

                $errorAction = 'Continue'

                if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                {
                    $errorAction = $PesterBoundParameters.ErrorAction
                }

                $errorParameters = @{
                    Exception    = [System.UnauthorizedAccessException]::new('Access denied during discovery')
                    ErrorId      = 'SetupLogSearchDenied'
                    Category     = 'PermissionDenied'
                    TargetObject = $Path[0]
                    ErrorAction  = $errorAction
                }

                Write-Error @errorParameters
            }
            Mock -CommandName Get-Content
        }

        It 'Should let a typed catch handle the access error without reading a summary' {
            $failure = $null
            $result = @(
                try
                {
                    Get-SqlDscSetupLog -Path $SearchPath -ErrorAction 'Stop'
                }
                catch [System.UnauthorizedAccessException]
                {
                    $failure = $_
                }
            )

            $failure.FullyQualifiedErrorId | Should-Be 'SetupLogSearchDenied,Get-SqlDscSetupLog'
            $failure.Exception.Message | Should-Be 'Access denied during discovery'
            $failure.CategoryInfo.Category | Should-Be 'PermissionDenied'
            $failure.TargetObject | Should-Be $SearchPath
            $result | Should-BeCollection -Count 0

            Should-Invoke -CommandName Test-Path -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-ChildItem -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-Content
        }
    }

    Context 'When reading the setup summary fails' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }
            Mock -CommandName Get-ChildItem -MockWith {
                return [PSCustomObject] @{
                    FullName      = 'C:\SQL\Setup Bootstrap\Log\Summary.txt'
                    LastWriteTime = [System.DateTime]::Now
                }
            }
            Mock -CommandName Get-Content -MockWith {
                'First line of the summary'
                $errorAction = 'Continue'

                if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                {
                    $errorAction = $PesterBoundParameters.ErrorAction
                }

                $errorParameters = @{
                    Exception    = [System.UnauthorizedAccessException]::new('Access denied while reading the summary')
                    ErrorId      = 'SetupLogReadDenied'
                    Category     = 'PermissionDenied'
                    TargetObject = $Path[0]
                    ErrorAction  = $errorAction
                }

                Write-Error @errorParameters
            }
        }

        It 'Should let a typed catch handle the access error without emitting any part of the summary' {
            $failure = $null
            $result = @(
                try
                {
                    Get-SqlDscSetupLog -Path $TestDrive -ErrorAction 'Stop'
                }
                catch [System.UnauthorizedAccessException]
                {
                    $failure = $_
                }
            )

            $failure.FullyQualifiedErrorId | Should-Be 'SetupLogReadDenied,Get-SqlDscSetupLog'
            $failure.Exception.Message | Should-Be 'Access denied while reading the summary'
            $failure.CategoryInfo.Category | Should-Be 'PermissionDenied'
            $failure.TargetObject | Should-Be 'C:\SQL\Setup Bootstrap\Log\Summary.txt'
            $result | Should-BeCollection -Count 0

            Should-Invoke -CommandName Test-Path -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-ChildItem -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-Content -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the setup log file exists' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }

            Mock -CommandName Get-ChildItem -MockWith {
                $mockFileInfo = New-Object -TypeName PSObject
                $mockFileInfo | Add-Member -MemberType NoteProperty -Name 'FullName' -Value 'C:\Program Files\Microsoft SQL Server\150\Setup Bootstrap\Log\Summary.txt'
                $mockFileInfo | Add-Member -MemberType NoteProperty -Name 'LastWriteTime' -Value ([DateTime]::Now)

                return $mockFileInfo
            }

            Mock -CommandName Get-Content -MockWith {
                return @(
                    'Overall summary:',
                    '  Final result:                  Passed',
                    '  Exit code (Decimal):           0'
                )
            }
        }

        It 'Should return the log content with header and footer using default parameters' {
            $result = Get-SqlDscSetupLog

            $result | Should-BeCollection -Count 5
            $result[0] | Should-MatchString 'SQL Server Setup.*Summary\.txt.*from'
            $result[1] | Should-Be 'Overall summary:'
            $result[2] | Should-Be '  Final result:                  Passed'
            $result[3] | Should-Be '  Exit code (Decimal):           0'
            $result[4] | Should-MatchString 'End of.*Summary\.txt'
        }

        It 'Should call Get-ChildItem with the correct default parameters' {
            $result = Get-SqlDscSetupLog

            Should-Invoke -CommandName Get-ChildItem -Exactly -ParameterFilter {
                $Path -eq 'C:\Program Files\Microsoft SQL Server' -and
                $Filter -eq 'Summary.txt' -and
                $Recurse -eq $true
            } -Times 1
        }

        It 'Should call Get-ChildItem with custom path' {
            $result = Get-SqlDscSetupLog -Path 'D:\SQLServer'

            Should-Invoke -CommandName Get-ChildItem -Exactly -ParameterFilter {
                $Path -eq 'D:\SQLServer' -and
                $Filter -eq 'Summary.txt' -and
                $Recurse -eq $true
            } -Times 1
        }



        It 'Should call Get-Content with the correct file path' {
            $result = Get-SqlDscSetupLog

            Should-Invoke -CommandName Get-Content -Exactly -ParameterFilter {
                $Path -eq 'C:\Program Files\Microsoft SQL Server\150\Setup Bootstrap\Log\Summary.txt'
            } -Times 1
        }
    }

    Context 'When multiple setup log files exist' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }

            Mock -CommandName Get-ChildItem -MockWith {
                $mockFileInfo1 = New-Object -TypeName PSObject
                $mockFileInfo1 | Add-Member -MemberType NoteProperty -Name 'FullName' -Value 'C:\Program Files\Microsoft SQL Server\150\Setup Bootstrap\Log\Summary.txt'
                $mockFileInfo1 | Add-Member -MemberType NoteProperty -Name 'LastWriteTime' -Value ([DateTime]::Now.AddDays(-1))

                $mockFileInfo2 = New-Object -TypeName PSObject
                $mockFileInfo2 | Add-Member -MemberType NoteProperty -Name 'FullName' -Value 'C:\Program Files\Microsoft SQL Server\160\Setup Bootstrap\Log\Summary.txt'
                $mockFileInfo2 | Add-Member -MemberType NoteProperty -Name 'LastWriteTime' -Value ([DateTime]::Now)

                return @($mockFileInfo1, $mockFileInfo2)
            }

            Mock -CommandName Get-Content -MockWith {
                return @('Most recent log content')
            }
        }

        It 'Should return the most recent log file' {
            $result = Get-SqlDscSetupLog

            $result[0] | Should-MatchString '160\\Setup Bootstrap\\Log\\Summary\.txt'

            Should-Invoke -CommandName Get-Content -Exactly -ParameterFilter {
                $Path -eq 'C:\Program Files\Microsoft SQL Server\160\Setup Bootstrap\Log\Summary.txt'
            } -Times 1
        }
    }

    Context 'When the setup log file does not exist' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }

            Mock -CommandName Get-ChildItem
            Mock -CommandName Get-Content
        }

        It 'Should emit zero items and no error after searching for the summary' {
            $result = @(Get-SqlDscSetupLog -ErrorVariable commandErrors)

            $result | Should-BeCollection -Count 0
            $commandErrors | Should-BeCollection -Count 0

            Should-Invoke -CommandName Test-Path -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-ChildItem -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-Content
        }
    }

    Context 'When the specified path does not exist' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $false
            }

            Mock -CommandName Get-ChildItem -MockWith {
                throw 'Get-ChildItem should not be called when path does not exist'
            }

            Mock -CommandName Write-Error
        }

        It 'Should return null without searching for files' {
            $result = Get-SqlDscSetupLog -Path 'C:\NonExistentPath' -ErrorAction 'SilentlyContinue'

            $result | Should-BeFalsy
        }

        It 'Should not call Get-ChildItem when path does not exist' {
            $result = Get-SqlDscSetupLog -Path 'C:\NonExistentPath' -ErrorAction 'SilentlyContinue'

            Should-Invoke -CommandName Get-ChildItem -Exactly -Times 0
        }

        It 'Should call Test-Path with the correct parameters' {
            $result = Get-SqlDscSetupLog -Path 'C:\NonExistentPath' -ErrorAction 'SilentlyContinue'

            Should-Invoke -CommandName Test-Path -Exactly -ParameterFilter {
                $Path -eq 'C:\NonExistentPath' -and
                $PathType -eq 'Container'
            } -Times 1
        }

        It 'Should call Write-Error with the correct parameters' {
            $result = Get-SqlDscSetupLog -Path 'C:\NonExistentPath' -ErrorAction 'SilentlyContinue'

            Should-Invoke -CommandName Write-Error -Exactly -ParameterFilter {
                $Message -match 'C:\\NonExistentPath' -and
                $Category -eq 'ObjectNotFound' -and
                $ErrorId -eq 'GSDSL0006' -and
                $TargetObject -eq 'C:\NonExistentPath'
            } -Times 1
        }
    }

    Context 'When the specified path does not exist and ErrorAction is Stop' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $false
            }

            Mock -CommandName Get-ChildItem -MockWith {
                throw 'Get-ChildItem should not be called when path does not exist'
            }
        }

        It 'Should throw a terminating error when using ErrorAction Stop' {
            $null = {
                Get-SqlDscSetupLog -Path 'C:\NonExistentPath' -ErrorAction 'Stop'
            } | Should-Throw -FullyQualifiedErrorId 'GSDSL0006,Get-SqlDscSetupLog'
        }
    }

    Context 'When filtering for Setup Bootstrap\Log directory' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }

            Mock -CommandName Get-ChildItem -MockWith {
                $mockFileInfo1 = New-Object -TypeName PSObject
                $mockFileInfo1 | Add-Member -MemberType NoteProperty -Name 'FullName' -Value 'C:\Program Files\Microsoft SQL Server\SomeOtherLocation\Summary.txt'
                $mockFileInfo1 | Add-Member -MemberType NoteProperty -Name 'LastWriteTime' -Value ([DateTime]::Now)

                $mockFileInfo2 = New-Object -TypeName PSObject
                $mockFileInfo2 | Add-Member -MemberType NoteProperty -Name 'FullName' -Value 'C:\Program Files\Microsoft SQL Server\150\Setup Bootstrap\Log\Summary.txt'
                $mockFileInfo2 | Add-Member -MemberType NoteProperty -Name 'LastWriteTime' -Value ([DateTime]::Now.AddMinutes(-5))

                return @($mockFileInfo1, $mockFileInfo2)
            }

            Mock -CommandName Get-Content -MockWith {
                return @('Bootstrap log content')
            }
        }

        It 'Should only return files from Setup Bootstrap\Log directory' {
            $result = Get-SqlDscSetupLog

            $result[0] | Should-MatchString 'Setup Bootstrap\\Log\\Summary\.txt'
            $result[0] | Should-NotMatchString 'SomeOtherLocation'
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscSetupLog').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscSetupLog'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[[-Path] <String>] [<CommonParameters>]'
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscSetupLog').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String[]') -IgnoreOrder
        }
    }
}
