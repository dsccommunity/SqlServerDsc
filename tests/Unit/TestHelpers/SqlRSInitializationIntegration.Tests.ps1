BeforeAll {
    $integrationPath = Join-Path $PSScriptRoot '../../Integration/Commands/Initialize-SqlDscRS.Integration.Tests.ps1'
    $tokens = $null
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($integrationPath, [ref] $tokens, [ref] $parseErrors)
    if ($parseErrors.Count -gt 0) { throw $parseErrors[0] }
    $helper = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Invoke-SqlIntegrationRSInitialization' }, $true)
    if ($null -eq $helper) { throw 'Reporting Services initialization helper not found.' }
    . ([scriptblock]::Create($helper.Extent.Text))
    function Get-SqlDscRSConfiguration {
        [CmdletBinding()]
        param($InstanceName)
    }
    function Test-SqlDscRSInitialized {
        [CmdletBinding()]
        param([Parameter(ValueFromPipeline = $true)] $Configuration)
        process {}
    }
    function Initialize-SqlDscRS {
        [CmdletBinding()]
        param([Parameter(ValueFromPipeline = $true)] $Configuration, [switch] $Force)
        process {}
    }
}

Describe 'Reporting Services integration initialization' {
    BeforeEach {
        $script:configurationReads = 0
        $script:initializationAttempts = 0
        $script:alreadyInitialized = $false
        Mock -CommandName Get-SqlDscRSConfiguration -MockWith {
            $script:configurationReads++
            [PSCustomObject] @{ InstanceName = $InstanceName; IsInitialized = $script:alreadyInitialized; Generation = $script:configurationReads }
        }
        Mock -CommandName Test-SqlDscRSInitialized -MockWith { $Configuration.IsInitialized }
        Mock -CommandName Initialize-SqlDscRS
        Mock -CommandName Start-Sleep
    }

    It 'Should avoid initialization when runtime state is already initialized (<Instance>)' -ForEach @(
        @{ Instance = 'PBIRS' }
        @{ Instance = 'SSRS' }
    ) {
        $script:alreadyInitialized = $true
        (Invoke-SqlIntegrationRSInitialization -InstanceName $Instance).InstanceName | Should-Be $Instance
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 0
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }

    It 'Should initialize an uninitialized instance once with terminating errors' {
        $result = Invoke-SqlIntegrationRSInitialization -InstanceName 'PBIRS'
        $result.Generation | Should-Be 1
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 1 -ParameterFilter {
            $Force -and $ErrorAction -eq 'Stop' -and $Configuration.InstanceName -eq 'PBIRS'
        }
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }

    It 'Should retry cancellation using a freshly read configuration' {
        Mock -CommandName Initialize-SqlDscRS -MockWith {
            $script:initializationAttempts++
            if ($script:initializationAttempts -eq 1) { throw 'The remote procedure call was cancelled.' }
        }
        (Invoke-SqlIntegrationRSInitialization -InstanceName 'PBIRS').Generation | Should-Be 2
        Should-Invoke -CommandName Get-SqlDscRSConfiguration -Exactly -Times 2
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 1 -ParameterFilter { $Configuration.Generation -eq 2 }
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 1 -ParameterFilter { $Seconds -eq 5 }
    }

    It 'Should not initialize again when the canceled call actually completed' {
        Mock -CommandName Initialize-SqlDscRS -MockWith {
            $script:alreadyInitialized = $true
            throw 'The remote procedure call was cancelled.'
        }
        (Invoke-SqlIntegrationRSInitialization -InstanceName 'PBIRS').IsInitialized | Should-BeTrue
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 1
        Should-Invoke -CommandName Get-SqlDscRSConfiguration -Exactly -Times 2
    }

    It 'Should preserve the wrapped failure after three cancellations' {
        Mock -CommandName Initialize-SqlDscRS -MockWith {
            throw [System.InvalidOperationException]::new('Failed to initialize (ISRS0001)', [System.Exception]::new('The remote procedure call was cancelled.'))
        }
        { Invoke-SqlIntegrationRSInitialization -InstanceName 'PBIRS' } | Should-Throw -ExceptionMessage '*ISRS0001*'
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 3
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 2
    }

    It 'Should propagate unrelated initialization errors without retrying' {
        Mock -CommandName Initialize-SqlDscRS -MockWith { throw 'Access denied' }
        { Invoke-SqlIntegrationRSInitialization -InstanceName 'PBIRS' } | Should-Throw -ExceptionMessage '*Access denied*'
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 1
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }

    It 'Should propagate unrelated configuration-read errors immediately' {
        Mock -CommandName Get-SqlDscRSConfiguration -MockWith { throw 'Provider unavailable' }
        { Invoke-SqlIntegrationRSInitialization -InstanceName 'PBIRS' } | Should-Throw -ExceptionMessage '*Provider unavailable*'
        Should-Invoke -CommandName Initialize-SqlDscRS -Exactly -Times 0
        Should-Invoke -CommandName Start-Sleep -Exactly -Times 0
    }
}
