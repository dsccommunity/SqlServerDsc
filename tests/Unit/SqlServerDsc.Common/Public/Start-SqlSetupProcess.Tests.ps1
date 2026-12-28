<#
    .SYNOPSIS
        Unit test for helper functions in module SqlServerDsc.Common.
#>

# Suppressing this rule because ConvertTo-SecureString is used to simplify the tests.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'SqlServerDsc.Common\Start-SqlSetupProcess' -Tag 'StartSqlSetupProcess' {
    BeforeAll {
        $mockPowerShellExecutable = if ($IsLinux -or $IsMacOS)
        {
            'pwsh'
        }
        else
        {
            'powershell.exe'
        }
    }
    Context 'When checking command metadata' {
        It 'Should support a timeout or a wait through completion' {
            $mockSets = (Get-Command -Name 'Start-SqlSetupProcess').ParameterSets

            Should-BeCollection -Actual $mockSets.Name -Expected @('Timeout', 'WaitForExit') -IgnoreOrder
            ($mockSets | Where-Object -Property Name -EQ 'WaitForExit').ToString() |
                Should-Be '[-FilePath] <string> [[-ArgumentList] <string>] -WaitForExit [<CommonParameters>]'
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on PowerShell' -Skip:($PSEdition -ne 'Core') -ForEach @(
            @{
                MockCommandName        = 'Start-SqlSetupProcess'
                MockParameterSetName   = 'Timeout'
                MockExpectedParameters = '[-FilePath] <string> [[-ArgumentList] <string>] [-Timeout] <uint> [<CommonParameters>]'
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

        It 'Should have the correct parameters in parameter set <MockParameterSetName> on Windows PowerShell' -Skip:($PSEdition -ne 'Desktop') -ForEach @(
            @{
                MockCommandName        = 'Start-SqlSetupProcess'
                MockParameterSetName   = 'Timeout'
                MockExpectedParameters = '[-FilePath] <string> [[-ArgumentList] <string>] [-Timeout] <uint32> [<CommonParameters>]'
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

    Context 'When starting a process successfully' {
        It 'Should wait for the process to finish and return its actual exit code without a timeout' {
            $mockParameters = @{
                FilePath     = $mockPowerShellExecutable
                ArgumentList = '-NonInteractive -NoProfile -Command "Start-Sleep -Milliseconds 250; exit 17"'
                WaitForExit  = $true
            }

            Start-SqlSetupProcess @mockParameters | Should-Be 17
        }

        It 'Should return exit code 0' {
            $startSqlSetupProcessParameters = @{
                FilePath     = $mockPowerShellExecutable
                ArgumentList = '-NonInteractive -NoProfile -Command &{Start-Sleep -Seconds 2}'
                Timeout      = 30
            }

            $processExitCode = Start-SqlSetupProcess @startSqlSetupProcessParameters
            $processExitCode | Should-Be 0
        }
    }

    Context 'When starting a process and the process does not finish before the timeout period' {
        It 'Should throw an error message' {
            $startSqlSetupProcessParameters = @{
                FilePath     = $mockPowerShellExecutable
                ArgumentList = '-NonInteractive -NoProfile -Command &{Start-Sleep -Seconds 4}'
                Timeout      = 2
            }

            $null = { Start-SqlSetupProcess @startSqlSetupProcessParameters } | Should-Throw -FullyQualifiedErrorId 'ProcessNotTerminated,Microsoft.PowerShell.Commands.WaitProcessCommand'
        }
    }
}
