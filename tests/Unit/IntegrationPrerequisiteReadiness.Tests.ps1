<#
    .SYNOPSIS
        Tests SQL Agent readiness without service changes.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Pester runtime variables are consumed by mocks and test blocks.')]
param ()

BeforeAll {
    $script:readinessModuleName = 'IntegrationPrerequisiteReadiness'
    Import-Module (Join-Path $PSScriptRoot '../TestHelpers/IntegrationPrerequisiteReadiness.psm1') -Force

    $PSDefaultParameterValues['Mock:ModuleName'] = $script:readinessModuleName
    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:readinessModuleName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $script:readinessModuleName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $script:readinessModuleName

    Mock Get-IntegrationReadinessTime {
        & (Get-Module 'IntegrationPrerequisiteReadiness') { $script:mockTime }
    }
    Mock Start-Sleep {
        & (Get-Module 'IntegrationPrerequisiteReadiness') {
            param ($DelayMilliseconds)
            $script:mockTime += $DelayMilliseconds / 1000
        } $Milliseconds
    }
}

AfterAll {
    $PSDefaultParameterValues.Remove('Mock:ModuleName')
    $PSDefaultParameterValues.Remove('InModuleScope:ModuleName')
    $PSDefaultParameterValues.Remove('Should-Invoke:ModuleName')
    $PSDefaultParameterValues.Remove('Should-NotInvoke:ModuleName')
    Remove-Module $script:readinessModuleName
}

Describe 'IntegrationPrerequisiteReadiness' {
    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTime = 0.0
        }
    }

    Context 'When waiting for SQL Agent application readiness' {
        BeforeAll {
            Mock Get-SqlIntegrationAgentState {
                [PSCustomObject] @{ ServiceStatus = 4; IsStarting = 0 }
            }
        }

        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockAgentReads = 0
                $script:mockAgentParameters = @{
                    ServerName = 'test-server'
                    InstanceName = 'MSSQLSERVER'
                    Credential = [System.Management.Automation.PSCredential]::new('test-user', [System.Security.SecureString]::new())
                }
            }
        }

        It 'Should return immediately for a ready no-job instance without emitting data' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                @(Wait-SqlIntegrationAgent @script:mockAgentParameters).Count | Should-Be 0
                Should-Invoke Get-SqlIntegrationAgentState -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ServerName -eq 'test-server' -and $InstanceName -eq 'MSSQLSERVER' -and
                    [object]::ReferenceEquals($Credential, $script:mockAgentParameters.Credential) -and
                    $OperationTimeoutSeconds -gt 0 -and $OperationTimeoutSeconds -le 5
                }
                Should-NotInvoke Start-Sleep -Scope It
            }
        }

        It 'Should wait through Running while the startup flag remains set' {
            Mock Get-SqlIntegrationAgentState {
                $mockReadCount = & (Get-Module 'IntegrationPrerequisiteReadiness') {
                    $script:mockAgentReads++
                    $script:mockAgentReads
                }
                [PSCustomObject] @{ ServiceStatus = 4; IsStarting = [int] ($mockReadCount -lt 3) }
            }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Wait-SqlIntegrationAgent @script:mockAgentParameters -TimeoutSeconds 10 -PollIntervalSeconds 1
                Should-Invoke Get-SqlIntegrationAgentState -Exactly -Times 3 -Scope It
                Should-Invoke Start-Sleep -Exactly -Times 2 -Scope It
            }
        }

        It 'Should reject a stopped service despite a clear flag and old sessions' {
            Mock Get-SqlIntegrationAgentState {
                [PSCustomObject] @{ ServiceStatus = 1; IsStarting = 0; OldSessionCount = 2 }
            }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters -TimeoutSeconds 5 -PollIntervalSeconds 2 } |
                    Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage '*test-server*MSSQLSERVER*status*1*'
            }
        }

        It 'Should report persistent startup at timeout' {
            Mock Get-SqlIntegrationAgentState { [PSCustomObject] @{ ServiceStatus = 4; IsStarting = 1 } }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters -TimeoutSeconds 5 -PollIntervalSeconds 2 } |
                    Should-Throw -ExceptionType ([System.TimeoutException]) -ExceptionMessage '*test-server*MSSQLSERVER*starting*1*'
            }
        }

        It 'Should preserve permission failures without retrying' {
            Mock Get-SqlIntegrationAgentState { throw [System.UnauthorizedAccessException]::new('probe permission denied') }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters } |
                    Should-Throw -ExceptionType ([System.UnauthorizedAccessException]) -ExceptionMessage 'probe permission denied'
                Should-Invoke Get-SqlIntegrationAgentState -Exactly -Times 1 -Scope It
                Should-NotInvoke Start-Sleep -Scope It
            }
        }

        It 'Should preserve unrelated query failures without retrying' {
            Mock Get-SqlIntegrationAgentState { throw [System.InvalidOperationException]::new('unexpected query failure') }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters } |
                    Should-Throw -ExceptionType ([System.InvalidOperationException]) -ExceptionMessage 'unexpected query failure'
                Should-NotInvoke Start-Sleep -Scope It
            }
        }

        It 'Should fail closed on an unknown startup flag' {
            Mock Get-SqlIntegrationAgentState { [PSCustomObject] @{ ServiceStatus = 4; IsStarting = $null } }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters } |
                    Should-Throw -ExceptionType ([System.InvalidOperationException]) -ExceptionMessage '*invalid*state*'
                Should-NotInvoke Start-Sleep -Scope It
            }
        }

        It 'Should fail closed on multiple Agent observations' {
            Mock Get-SqlIntegrationAgentState {
                [PSCustomObject] @{ ServiceStatus = 4; IsStarting = 0 }
                [PSCustomObject] @{ ServiceStatus = 4; IsStarting = 0 }
            }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters } |
                    Should-Throw -ExceptionType ([System.InvalidOperationException]) -ExceptionMessage '*invalid*state*'
            }
        }

        It 'Should cap final sleep and SQL operation timeouts to the remaining budget' {
            Mock Get-SqlIntegrationAgentState { [PSCustomObject] @{ ServiceStatus = 4; IsStarting = 1 } }
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                { Wait-SqlIntegrationAgent @script:mockAgentParameters -TimeoutSeconds 5 -PollIntervalSeconds 3 } |
                    Should-Throw -ExceptionType ([System.TimeoutException])
                Should-Invoke Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Milliseconds -eq 3000 }
                Should-Invoke Start-Sleep -Exactly -Times 1 -Scope It -ParameterFilter { $Milliseconds -eq 2000 }
                Should-Invoke Get-SqlIntegrationAgentState -Exactly -Times 1 -Scope It -ParameterFilter { $OperationTimeoutSeconds -eq 2 }
                Should-Invoke Get-SqlIntegrationAgentState -Exactly -Times 1 -Scope It -ParameterFilter { $OperationTimeoutSeconds -eq 1 }
            }
        }
    }
}
