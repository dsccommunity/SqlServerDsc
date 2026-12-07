BeforeAll {
    . "$PSScriptRoot/../../TestHelpers/Write-SqlStartupParameterDiagnostic.ps1"
    function Get-SqlDscManagedComputerService
    {
        [CmdletBinding()]
        param($InstanceName, $ServiceType)
    }
}

Describe 'SQL startup parameter diagnostics' {
    BeforeEach {
        Mock Get-SqlDscManagedComputerService { [PSCustomObject] @{ StartupParameters = '-lC:\mastlog.ldf' } }
        Mock Get-ItemProperty {
            if ($LiteralPath -like '*Instance Names*')
            {
                return [PSCustomObject] @{ DSCSQLTEST = 'MSSQL15.DSCSQLTEST' }
            }
            [PSCustomObject] @{ SQLArg0 = '-lC:\mastlog.ldf'; PSPath = 'metadata' }
        }
    }

    It 'Should retain different provider and registry values without changing either' {
        Mock Get-SqlDscManagedComputerService { [PSCustomObject] @{ StartupParameters = '-lC:\mastlog.ldf' + [char]0x4D4C } }
        $records = @(Write-SqlStartupParameterDiagnostic -InstanceName DSCSQLTEST -Phase Before 6>&1)
        $records.Count | Should-Be 1
        $snapshot = $records[0].MessageData | ConvertFrom-Json
        $snapshot.ProviderStartupParameters | Should-Be ('-lC:\mastlog.ldf' + [char]0x4D4C)
        $snapshot.RegistryStartupParameters.SQLArg0 | Should-Be '-lC:\mastlog.ldf'
        @($snapshot.RegistryStartupParameters.PSObject.Properties).Count | Should-Be 1
        $snapshot.Phase | Should-Be Before
        Should-Invoke Get-ItemProperty -Times 1 -Exactly -ParameterFilter {
            $LiteralPath -eq 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSSQL15.DSCSQLTEST\MSSQLServer\Parameters'
        }
    }

    It 'Should still capture registry values when the provider read fails' {
        Mock Get-SqlDscManagedComputerService { throw 'provider unavailable' }
        $snapshot = (Write-SqlStartupParameterDiagnostic -InstanceName DSCSQLTEST -Phase After 6>&1).MessageData | ConvertFrom-Json
        $snapshot.ProviderReadError | Should-Be 'provider unavailable'
        $snapshot.RegistryStartupParameters.SQLArg0 | Should-Be '-lC:\mastlog.ldf'
    }

    It 'Should still capture provider values when registry lookup fails' {
        Mock Get-ItemProperty { throw 'registry unavailable' }
        $snapshot = (Write-SqlStartupParameterDiagnostic -InstanceName DSCSQLTEST -Phase After 6>&1).MessageData | ConvertFrom-Json
        $snapshot.RegistryReadError | Should-Be 'registry unavailable'
        $snapshot.ProviderStartupParameters | Should-Be '-lC:\mastlog.ldf'
    }

    It 'Should report a missing instance mapping without reading a guessed registry path' {
        Mock Get-ItemProperty { [PSCustomObject] @{ OtherInstance = 'MSSQL15.OtherInstance' } }
        $snapshot = (Write-SqlStartupParameterDiagnostic -InstanceName DSCSQLTEST -Phase Before 6>&1).MessageData | ConvertFrom-Json
        $snapshot.RegistryReadError | Should-Be 'SQL instance registry mapping was not found.'
        Should-Invoke Get-ItemProperty -Exactly -Times 1
    }
}
