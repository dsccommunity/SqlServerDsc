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

    . "$PSScriptRoot/../../../.build/Test-ShouldRunDscResourceIntegrationTests.ps1"
}

AfterAll {
    $env:SqlServerDscCI = $script:previousSqlServerDscCI
}

Describe 'Test-ShouldRunDscResourceIntegrationTests' {
    Context 'When only the shared integration discovery script changes' {
        BeforeAll {
            Mock -CommandName Get-ChangedFiles -MockWith {
                'tests/Integration/Pester.BeforeContainer.ps1'
            }
        }

        It 'Should select the resource integration tests' {
            Test-ShouldRunDscResourceIntegrationTests | Should-BeTrue
        }
    }

    Context 'When only a resource test changes' {
        BeforeAll {
            Mock -CommandName Get-ChangedFiles -MockWith {
                'tests/Integration/Resources/DSC_SqlDatabase.Integration.Tests.ps1'
            }
        }

        It 'Should select the resource integration tests' {
            Test-ShouldRunDscResourceIntegrationTests | Should-BeTrue
        }
    }

    Context 'When only a command test changes' {
        BeforeAll {
            Mock -CommandName Get-ChangedFiles -MockWith {
                'tests/Integration/Commands/Get-SqlDscDatabase.Integration.Tests.ps1'
            }
        }

        It 'Should skip the resource integration tests' {
            Test-ShouldRunDscResourceIntegrationTests | Should-BeFalse
        }
    }
}
