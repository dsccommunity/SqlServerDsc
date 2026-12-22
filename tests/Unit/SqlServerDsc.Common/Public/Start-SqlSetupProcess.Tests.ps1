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
    Context 'When starting a process successfully' {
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
