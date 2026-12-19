[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }
}

BeforeAll {
    $script:previousSqlServerDscCI = $env:SqlServerDscCI
    $env:SqlServerDscCI = $true

    $script:moduleName = 'CommonTestHelper'
    Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -Force -ErrorAction 'Stop'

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

Describe 'Install-SqlServerModuleForCI' {
    BeforeEach {
        $mockState = @{ AvailableVersion = $null }

        Mock -CommandName Get-Module -ParameterFilter { $ListAvailable -and $FullyQualifiedName } -MockWith {
            if ($mockState.AvailableVersion -eq $FullyQualifiedName[0].RequiredVersion)
            {
                return @{ Version = $mockState.AvailableVersion }
            }
        }

        Mock -CommandName Install-PSResource -MockWith {
            $mockState.AvailableVersion = [System.Version] $Version
        }
        Mock -CommandName Start-Sleep
        Mock -CommandName Write-Warning
    }

    Context 'When the requested version is missing' {
        It 'Should install SqlServer <ExpectedVersion> only once' -ForEach @(
            @{ ExpectedVersion = '21.1.18256' }
            @{ ExpectedVersion = '22.2.0' }
            @{ ExpectedVersion = '22.4.5.1' }
        ) {
            Install-SqlServerModuleForCI -Version $ExpectedVersion -ErrorAction 'Stop'
            Install-SqlServerModuleForCI -Version $ExpectedVersion -ErrorAction 'Stop'

            $mockState.AvailableVersion | Should-Be ([System.Version] $ExpectedVersion)
            Should-Invoke -CommandName Install-PSResource -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the required version is already available' {
        It 'Should skip installation' {
            $mockState.AvailableVersion = [System.Version] '22.4.5.1'

            Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop'

            Should-NotInvoke -CommandName Install-PSResource -Scope It
        }
    }

    Context 'When installation fails' {
        It 'Should recover a transient Gallery failure before verifying the installed version' {
            Mock -CommandName Install-PSResource -MockWith {
                if (-not $mockState.Attempted)
                {
                    $mockState.Attempted = $true
                    $mockException = [System.Exception]::new('Injected Gallery failure.')
                    $mockException | Add-Member -NotePropertyName StatusCode -NotePropertyValue 503
                    throw $mockException
                }

                $mockState.AvailableVersion = [System.Version] $Version
            }

            Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop'

            $mockState.AvailableVersion | Should-Be ([System.Version] '22.4.5.1')
            Should-Invoke -CommandName Install-PSResource -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Seconds -eq 5 }
        }

        It 'Should propagate the error and allow a later call to retry' {
            Mock -CommandName Install-PSResource -MockWith {
                if (-not $mockState.Attempted)
                {
                    $mockState.Attempted = $true
                    throw 'Download failed'
                }

                $mockState.AvailableVersion = [System.Version] $Version
            }

            { Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop' } | Should-Throw
            Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop'

            Should-Invoke -CommandName Install-PSResource -Exactly -Times 2 -Scope It
        }

        It 'Should fail if the installed version is incorrect' {
            Mock -CommandName Install-PSResource -MockWith {
                $mockState.AvailableVersion = [System.Version] '22.2.0'
            }

            { Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop' } | Should-Throw

            Should-Invoke -CommandName Install-PSResource -Exactly -Times 1 -Scope It
        }
    }
}
