<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

# Tests only the parts of the code that does not already get tested thru the other tests.
Describe 'SqlServerDsc.Common\Copy-ItemWithRobocopy' -Tag 'CopyItemWithRobocopy' {
    BeforeAll {
        $mockRobocopyExecutableName = 'Robocopy.exe'
        $mockRobocopyExecutableVersionWithoutUnbufferedIO = '6.2.9200.00000'
        $mockRobocopyExecutableVersionWithUnbufferedIO = '6.3.9600.16384'
        $mockRobocopyExecutableVersion = ''     # Set dynamically during runtime
        $mockRobocopyArgumentSilent = '/njh /njs /ndl /nc /ns /nfl'
        $mockRobocopyArgumentCopySubDirectoriesIncludingEmpty = '/e'
        $mockRobocopyArgumentDeletesDestinationFilesAndDirectoriesNotExistAtSource = '/purge'
        $mockRobocopyArgumentUseUnbufferedIO = '/J'
        $mockRobocopyArgumentSourcePath = 'C:\Source\SQL2016'
        $mockRobocopyArgumentDestinationPath = 'D:\Temp'
        $mockRobocopyArgumentSourcePathWithSpaces = 'C:\Source\SQL2016 STD SP1'
        $mockRobocopyArgumentDestinationPathWithSpaces = 'D:\Temp\DSC SQL2016'

        $mockGetCommand = {
            return @(
                (
                    New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockRobocopyExecutableName -PassThru |
                        Add-Member -MemberType ScriptProperty -Name FileVersionInfo -Value {
                            return @( ( New-Object -TypeName Object |
                                        Add-Member -MemberType NoteProperty -Name 'ProductVersion' -Value $mockRobocopyExecutableVersion -PassThru -Force
                                    ) )
                            } -PassThru -Force
                )
            )
        }

        $mockStartSqlSetupProcessExpectedArgument = ''  # Set dynamically during runtime
        $mockStartSqlSetupProcessExitCode = 0  # Set dynamically during runtime

        $mockStartSqlSetupProcess_Robocopy = {
            if ( $ArgumentList -cne $mockStartSqlSetupProcessExpectedArgument )
            {
                throw "Expected arguments was not the same as the arguments in the function call.`nExpected: '$mockStartSqlSetupProcessExpectedArgument' `n But was: '$ArgumentList'"
            }

            return New-Object -TypeName Object |
                Add-Member -MemberType NoteProperty -Name 'ExitCode' -Value 0 -PassThru -Force
        }

        $mockStartSqlSetupProcess_Robocopy_WithExitCode = {
            return New-Object -TypeName Object |
                Add-Member -MemberType NoteProperty -Name 'ExitCode' -Value $mockStartSqlSetupProcessExitCode -PassThru -Force
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Copy-ItemWithRobocopy').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Copy-ItemWithRobocopy'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Path] <string> [-DestinationPath] <string> [<CommonParameters>]'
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

    Context 'When Copy-ItemWithRobocopy is called it should return the correct arguments' {
        BeforeEach {
            Mock -CommandName Get-Command -MockWith $mockGetCommand
            Mock -CommandName Start-Process -MockWith $mockStartSqlSetupProcess_Robocopy
            $mockRobocopyArgumentSourcePathQuoted = '"{0}"' -f $mockRobocopyArgumentSourcePath
            $mockRobocopyArgumentDestinationPathQuoted = '"{0}"' -f $mockRobocopyArgumentDestinationPath
        }


        It 'Should use Unbuffered IO when copying' {
            $mockRobocopyExecutableVersion = $mockRobocopyExecutableVersionWithUnbufferedIO

            $mockStartSqlSetupProcessExpectedArgument =
            $mockRobocopyArgumentSourcePathQuoted,
            $mockRobocopyArgumentDestinationPathQuoted,
            $mockRobocopyArgumentCopySubDirectoriesIncludingEmpty,
            $mockRobocopyArgumentDeletesDestinationFilesAndDirectoriesNotExistAtSource,
            $mockRobocopyArgumentUseUnbufferedIO,
            $mockRobocopyArgumentSilent -join ' '

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should not use Unbuffered IO when copying' {
            $mockRobocopyExecutableVersion = $mockRobocopyExecutableVersionWithoutUnbufferedIO

            $mockStartSqlSetupProcessExpectedArgument =
            $mockRobocopyArgumentSourcePathQuoted,
            $mockRobocopyArgumentDestinationPathQuoted,
            $mockRobocopyArgumentCopySubDirectoriesIncludingEmpty,
            $mockRobocopyArgumentDeletesDestinationFilesAndDirectoriesNotExistAtSource,
            '',
            $mockRobocopyArgumentSilent -join ' '

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }
    }

    Context 'When Copy-ItemWithRobocopy throws an exception it should return the correct error messages' {
        BeforeAll {
            $mockRobocopyArgumentSourcePath = 'C:\Source\SQL2016'
            $mockRobocopyArgumentDestinationPath = 'D:\Temp\DSCSQL2016'
            $mockRobocopyExecutableName = 'Robocopy.exe'
            $mockRobocopyExecutableVersion = ''     # Set dynamically during runtime
        }

        BeforeEach {
            $mockRobocopyExecutableVersion = $mockRobocopyExecutableVersionWithUnbufferedIO

            Mock -CommandName Get-Command -MockWith {
                return @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockRobocopyExecutableName -PassThru |
                            Add-Member -MemberType ScriptProperty -Name FileVersionInfo -Value {
                                return @( ( New-Object -TypeName Object |
                                            Add-Member -MemberType NoteProperty -Name 'ProductVersion' -Value $mockRobocopyExecutableVersion -PassThru -Force
                                        ) )
                                } -PassThru -Force
                    )
                )
            }

            Mock -CommandName Start-Process -MockWith {
                return New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name 'ExitCode' -Value $mockStartSqlSetupProcessExitCode -PassThru -Force
            }
        }

        It 'Should throw the correct error message when error code is 8' {
            $mockStartSqlSetupProcessExitCode = 8

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $mockLocalizedString = InModuleScope -ScriptBlock {
                $script:localizedData.RobocopyErrorCopying
            }

            $mockErrorMessage = Get-InvalidOperationRecord -Message (
                $mockLocalizedString -f $mockStartSqlSetupProcessExitCode
            )

            $mockErrorMessage.Exception.Message | Should-BeTruthy

            $null = { Copy-ItemWithRobocopy @copyItemWithRobocopyParameter } | Should-Throw -ExceptionMessage $mockErrorMessage

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should throw the correct error message when error code is 16' {
            $mockStartSqlSetupProcessExitCode = 16

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }


            $mockLocalizedString = InModuleScope -ScriptBlock {
                $script:localizedData.RobocopyErrorCopying
            }

            $mockErrorMessage = Get-InvalidOperationRecord -Message (
                $mockLocalizedString -f $mockStartSqlSetupProcessExitCode
            )

            $mockErrorMessage.Exception.Message | Should-BeTruthy

            $null = { Copy-ItemWithRobocopy @copyItemWithRobocopyParameter } | Should-Throw -ExceptionMessage $mockErrorMessage

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should throw the correct error message when error code is greater than 7 (but not 8 or 16)' {
            $mockStartSqlSetupProcessExitCode = 9

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $mockLocalizedString = InModuleScope -ScriptBlock {
                $script:localizedData.RobocopyFailuresCopying
            }

            $mockErrorMessage = Get-InvalidResultRecord -Message (
                $mockLocalizedString -f $mockStartSqlSetupProcessExitCode
            )

            $mockErrorMessage | Should-BeTruthy

            $null = { Copy-ItemWithRobocopy @copyItemWithRobocopyParameter } | Should-Throw -ExceptionMessage $mockErrorMessage

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }
    }

    Context 'When Copy-ItemWithRobocopy is called and finishes successfully it should return the correct exit code' {
        BeforeEach {
            $mockRobocopyExecutableVersion = $mockRobocopyExecutableVersionWithUnbufferedIO

            Mock -CommandName Get-Command -MockWith $mockGetCommand
            Mock -CommandName Start-Process -MockWith $mockStartSqlSetupProcess_Robocopy_WithExitCode
        }

        AfterEach {
            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should finish successfully with exit code 1' {
            $mockStartSqlSetupProcessExitCode = 1

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should finish successfully with exit code 2' {
            $mockStartSqlSetupProcessExitCode = 2

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'

            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should finish successfully with exit code 3' {
            $mockStartSqlSetupProcessExitCode = 3

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePath
                DestinationPath = $mockRobocopyArgumentDestinationPath
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'
        }
    }

    Context 'When Copy-ItemWithRobocopy is called with spaces in paths and finishes successfully it should return the correct exit code' {
        BeforeEach {
            $mockRobocopyExecutableVersion = $mockRobocopyExecutableVersionWithUnbufferedIO

            Mock -CommandName Get-Command -MockWith $mockGetCommand
            Mock -CommandName Start-Process -MockWith $mockStartSqlSetupProcess_Robocopy_WithExitCode
        }

        AfterEach {
            Should-Invoke -CommandName Get-Command -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Start-Process -Exactly -Scope It -Times 1
        }

        It 'Should finish successfully with exit code 1' {
            $mockStartSqlSetupProcessExitCode = 1

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePathWithSpaces
                DestinationPath = $mockRobocopyArgumentDestinationPathWithSpaces
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'
        }

        It 'Should finish successfully with exit code 2' {
            $mockStartSqlSetupProcessExitCode = 2

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePathWithSpaces
                DestinationPath = $mockRobocopyArgumentDestinationPathWithSpaces
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'
        }

        It 'Should finish successfully with exit code 3' {
            $mockStartSqlSetupProcessExitCode = 3

            $copyItemWithRobocopyParameter = @{
                Path            = $mockRobocopyArgumentSourcePathWithSpaces
                DestinationPath = $mockRobocopyArgumentDestinationPathWithSpaces
            }

            $null = Copy-ItemWithRobocopy @copyItemWithRobocopyParameter -ErrorAction 'Stop'
        }
    }
}
