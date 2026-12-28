[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-StartupLogRegistry' -Tag 'Private' {
    Context 'When checking command metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-StartupLogRegistry').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-StartupLogRegistry').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('StartupLogRegistry') -IgnoreOrder
            }
        }
    }

    Context 'When the remote service uses separate credentials' {
        It 'Should skip registry access under the process identity' {
            InModuleScope -ScriptBlock {
                $mockService = [Microsoft.SqlServer.Management.Smo.Wmi.Service]::CreateTypeInstance()
                $mockService.Name = 'MSSQL$TEST'
                $mockService.Parent = [Microsoft.SqlServer.Management.Smo.Wmi.ManagedComputer]::new()
                $mockService.Parent.Name = 'remote-' + [System.Environment]::MachineName
                $mockService.Parent.ConnectionSettings = [Microsoft.SqlServer.Management.Smo.Wmi.WmiConnectionInfo]::CreateTypeInstance()
                $mockService.Parent.ConnectionSettings.Username = 'OtherUser'

                Set-StrictMode -Version 1.0
                $result = Get-StartupLogRegistry -ServiceObject $mockService -WarningVariable registryWarnings

                $result | Should-BeNull
                $registryWarnings.Count | Should-Be 1
            }
        }
    }
}
