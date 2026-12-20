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

    Add-Type -Path "$PSScriptRoot/../Stubs/SMO.cs"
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
