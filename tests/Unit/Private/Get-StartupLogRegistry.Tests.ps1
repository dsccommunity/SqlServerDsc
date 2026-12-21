[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-StartupLogRegistry' -Tag 'Private' {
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
