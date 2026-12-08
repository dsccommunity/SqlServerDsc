<#
    .SYNOPSIS
        Tests SQL Agent observation and the replication integration call boundary.
#>

[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Pester runtime values are consumed by mock and test blocks.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Test stub parameters model API signatures intercepted by Pester mocks.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'These test-only command stubs cannot change state and are intercepted by mocks.')]
param ()

BeforeAll {
    Import-Module "$PSScriptRoot/../TestHelpers/IntegrationPrerequisiteReadiness.psm1" -Force
    $script:agentModule = Get-Module IntegrationPrerequisiteReadiness
    & $script:agentModule {
        function script:Connect-SqlDscDatabaseEngine {
            [CmdletBinding()]
            param ($ServerName, $InstanceName, [System.Management.Automation.PSCredential] $Credential, $LoginType, $StatementTimeout)
            throw 'Unmocked connection.'
        }
        function script:Invoke-SqlDscQuery {
            [CmdletBinding()]
            param ($ServerObject, $DatabaseName, $Query, $StatementTimeout, [switch] $PassThru, [switch] $Force)
            throw 'Unmocked query.'
        }
    }
    Mock Connect-SqlDscDatabaseEngine -ModuleName IntegrationPrerequisiteReadiness { [PSCustomObject] @{ Marker = 'fake-server' } }
    Mock Invoke-SqlDscQuery -ModuleName IntegrationPrerequisiteReadiness {
        $result = [System.Data.DataSet]::new()
        $table = $result.Tables.Add('Agent')
        $null = $table.Columns.Add('ServiceStatus', [int])
        $null = $table.Columns.Add('IsStarting', [int])
        $null = $table.Rows.Add(4, 0)
        return ,$result
    }
    $script:credential = [pscredential]::new('test-user', [securestring]::new())

    $tokens = $null
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile(
        "$PSScriptRoot/../Integration/Resources/DSC_SqlReplication.Integration.Tests.ps1",
        [ref] $tokens, [ref] $parseErrors
    )
    $context = $ast.Find({
        param ($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
        $node.GetCommandName() -eq 'Context' -and $node.Extent.Text.Contains('_AddPublisher_Config')
    }, $true)
    $test = $context.CommandElements[-1].ScriptBlock.Find({
        param ($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
        $node.GetCommandName() -eq 'It' -and $node.CommandElements[1].Value -eq 'Should compile and apply the MOF without throwing'
    }, $true)
    $script:applyBody = $test.CommandElements[-1].ScriptBlock.GetScriptBlock()

    function New-Sp2TestConfiguration { param ($OutputPath, $ConfigurationData) }
    function Start-DscConfiguration {
        [CmdletBinding()]
        param ($Path, $ComputerName, [switch] $Wait, [switch] $Force)
        throw 'Unmocked DSC operation.'
    }
    Mock Start-DscConfiguration
    Mock Wait-SqlIntegrationAgent
}

AfterAll { Remove-Module IntegrationPrerequisiteReadiness }

Describe 'Agent SQL boundary' {
    It 'Should read one service row through the existing APIs with bounded calls and setup credentials' {
        $state = & $script:agentModule {
            param ([System.Management.Automation.PSCredential] $setupCredential)
            Get-SqlIntegrationAgentState -ServerName 'test-host' -InstanceName 'PUBCUSTOM' -Credential $setupCredential -OperationTimeoutSeconds 3
        } $script:credential
        $state.ServiceStatus | Should-Be 4
        $state.IsStarting | Should-Be 0
        Should-Invoke Connect-SqlDscDatabaseEngine -ModuleName IntegrationPrerequisiteReadiness -Exactly -Times 1 -Scope It -ParameterFilter {
            $ServerName -eq 'test-host' -and $InstanceName -eq 'PUBCUSTOM' -and
            $Credential.UserName -eq 'test-user' -and $StatementTimeout -eq 3 -and $LoginType -eq 'WindowsUser'
        }
        Should-Invoke Invoke-SqlDscQuery -ModuleName IntegrationPrerequisiteReadiness -Exactly -Times 1 -Scope It -ParameterFilter {
            $ServerObject.Marker -eq 'fake-server' -and $DatabaseName -eq 'master' -and
            $StatementTimeout -eq 3 -and $PassThru -and $Force -and
            $Query.Contains('xp_sqlagent_is_starting') -and $Query.Contains('sys.dm_server_services')
        }
    }

    It 'Should reject a missing service result table' {
        Mock Invoke-SqlDscQuery -ModuleName IntegrationPrerequisiteReadiness { [System.Data.DataSet]::new() }
        {
            & $script:agentModule {
                param ([System.Management.Automation.PSCredential] $setupCredential)
                Get-SqlIntegrationAgentState -ServerName 'test-host' -InstanceName 'PUBCUSTOM' -Credential $setupCredential -OperationTimeoutSeconds 3
            } $script:credential
        } | Should-Throw -ExceptionType ([System.InvalidOperationException]) -ExceptionMessage '*expected one*'
    }
}

Describe 'Publisher apply boundary' {
    BeforeEach {
        $script:configurationName = 'New-Sp2TestConfiguration'
        $script:ConfigurationData = @{
            AllNodes = @(@{ NodeName = 'test-host'; DefaultInstanceName = 'PUBCUSTOM'; InstanceName = 'DISTCUSTOM'; UserName = 'test-user'; Password = [guid]::NewGuid().ToString('N') })
        }
        & $script:agentModule { $script:gateObserved = $false }
    }

    It 'Should gate the configured publisher before applying exactly once' {
        Mock Wait-SqlIntegrationAgent {
            & (Get-Module IntegrationPrerequisiteReadiness) { $script:gateObserved = $true }
        }
        Mock Start-DscConfiguration {
            & (Get-Module IntegrationPrerequisiteReadiness) { $script:gateObserved } | Should-BeTrue
        }
        & $script:applyBody
        Should-Invoke Wait-SqlIntegrationAgent -Exactly -Times 1 -Scope It -ParameterFilter {
            $ServerName -eq 'test-host' -and $InstanceName -eq 'PUBCUSTOM' -and $Credential.UserName -eq 'test-user'
        }
        Should-Invoke Start-DscConfiguration -Exactly -Times 1 -Scope It
    }

    It 'Should not apply after a readiness timeout' {
        Mock Wait-SqlIntegrationAgent { throw [System.TimeoutException]::new('Agent not ready') }
        { & $script:applyBody } | Should-Throw -ExceptionType ([System.TimeoutException])
        Should-NotInvoke Start-DscConfiguration -Scope It
    }

    It 'Should not apply after an inspection permission failure' {
        Mock Wait-SqlIntegrationAgent { throw [System.UnauthorizedAccessException]::new('permission denied') }
        { & $script:applyBody } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])
        Should-NotInvoke Start-DscConfiguration -Scope It
    }

    It 'Should not apply without a configured publisher node' {
        $script:ConfigurationData = @{ AllNodes = @(@{ NodeName = '*' }) }
        { & $script:applyBody } | Should-Throw -ExceptionMessage '*No publisher node*'
        Should-NotInvoke Start-DscConfiguration -Scope It
        Should-NotInvoke Wait-SqlIntegrationAgent -Scope It
    }
}
