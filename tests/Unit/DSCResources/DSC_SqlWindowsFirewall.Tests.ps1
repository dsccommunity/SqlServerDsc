<#
    .SYNOPSIS
        Unit test for DSC_SqlWindowsFirewall DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlWindowsFirewall'
    $moduleBase = (Get-Module -Name 'SqlServerDsc').ModuleBase
    $resourcePath = "$moduleBase/DSCResources/$dscResourceName/$dscResourceName.psm1"

    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'
    $script:resourceModule = Import-Module -Name $resourcePath -PassThru -ErrorAction 'Stop'
    $ErrorActionPreference = $previousErrorActionPreference

    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Mock:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-Invoke:ModuleName'] = $dscResourceName
    $PSDefaultParameterValues['Should-NotInvoke:ModuleName'] = $dscResourceName
}

Describe 'DSC_SqlWindowsFirewall command metadata' {
    Context 'When checking Get-TargetResource metadata' -Tag 'Get' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Test-TargetResource metadata' -Tag 'Test' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-TargetResource metadata' -Tag 'Set' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'Ensure'
                MockExpectedValues = @('Present', 'Absent')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }
    }

    Context 'When checking Test-IsFirewallRuleInDesiredState metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-IsFirewallRuleInDesiredState').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Test-IsFirewallRuleInDesiredState'
                MockParameterName  = 'Enabled'
                MockExpectedValues = @('True', 'False')
            }
            @{
                MockCommandName    = 'Test-IsFirewallRuleInDesiredState'
                MockParameterName  = 'Profile'
                MockExpectedValues = @('Any', 'Domain', 'Private', 'Public', 'NotApplicable')
            }
            @{
                MockCommandName    = 'Test-IsFirewallRuleInDesiredState'
                MockParameterName  = 'Direction'
                MockExpectedValues = @('Inbound', 'Outbound')
            }
            @{
                MockCommandName    = 'Test-IsFirewallRuleInDesiredState'
                MockParameterName  = 'Protocol'
                MockExpectedValues = @('TCP', 'UDP', 'ICMPv4', 'ICMPv6')
            }
        ) {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                    Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

                Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-IsFirewallRuleInDesiredState').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }

    Context 'When checking Get-SQLPath metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SQLPath').ParameterSets.Count | Should-Be 1
            }
        }
    }
}

Describe 'SqlWindowsFirewall\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                SourcePath = $TestDrive
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When using the instance <MockInstanceName>' -ForEach @(
        @{
            MockInstanceName = 'MSSQLSERVER'
        }
        @{
            MockInstanceName = 'TEST'
        }
    ) {
        BeforeEach {
            <#
                Pester only holds the inner-most foreach-variable in the $_-table,
                so it vill hold variables MockFeatures and MockSqlMajorVersion from
                the next Context-block. This adds this context-blocks foreach-variable
                to the $_-table so it is available.
            #>
            $_.MockInstanceName = $MockInstanceName

            InModuleScope -Parameters $_ -ScriptBlock {
                $script:mockGetTargetResourceParameters.InstanceName = $MockInstanceName
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'SQLENGINE'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'SQLEngine'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed (the service is missing)' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @()
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should not return $null for the read parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.DatabaseEngineFirewall | Should-BeFalsy
                        $result.BrowserFirewall | Should-BeFalsy
                        $result.ReportingServicesFirewall | Should-BeFalsy
                        $result.AnalysisServicesFirewall | Should-BeFalsy
                        $result.IntegrationServicesFirewall | Should-BeFalsy
                    }
                }

                It 'Should not return any installed features' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Features | Should-BeFalsy
                    }
                }

                It 'Should return state as absent' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        if ($MockInstanceName -eq 'MSSQLSERVER')
                        {
                            $mockServiceName = 'MSSQLSERVER'
                        }
                        else
                        {
                            $mockServiceName = 'MSSQL${0}' -f $MockInstanceName
                        }

                        return @(
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockServiceName -PassThru -Force
                            )
                        )
                    }

                    Mock -CommandName Get-SQLPath -MockWith {
                        return 'C:\Program Files\Microsoft SQL Server'
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Database Engine instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.DatabaseEngineFirewall | Should-BeTrue
                            $result.BrowserFirewall | Should-BeTrue
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'SQLENGINE'
                        }
                    }

                    It 'Should return state as present' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Present'
                        }
                    }
                }

                Context 'When firewall rules for SQL Engine is disabled and SQL Browser is enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Database Engine instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.DatabaseEngineFirewall | Should-BeFalse
                            $result.BrowserFirewall | Should-BeTrue
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'SQLENGINE'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rules for SQL Engine is enabled and SQL Browser is disabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Database Engine instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.DatabaseEngineFirewall | Should-BeTrue
                            $result.BrowserFirewall | Should-BeFalse
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'SQLENGINE'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rules for both SQL Engine and SQL Browser are disabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Database Engine instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.DatabaseEngineFirewall | Should-BeFalse
                            $result.BrowserFirewall | Should-BeFalse
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'SQLENGINE'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'AS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'As'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed (the service is missing)' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @()
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should not return $null for the read parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.DatabaseEngineFirewall | Should-BeFalsy
                        $result.BrowserFirewall | Should-BeFalsy
                        $result.ReportingServicesFirewall | Should-BeFalsy
                        $result.AnalysisServicesFirewall | Should-BeFalsy
                        $result.IntegrationServicesFirewall | Should-BeFalsy
                    }
                }

                It 'Should not return any installed features' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Features | Should-BeFalsy
                    }
                }

                It 'Should return state as absent' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        if ($MockInstanceName -eq 'MSSQLSERVER')
                        {
                            $mockServiceName = 'MSSQLServerOLAPService'
                        }
                        else
                        {
                            $mockServiceName = 'MSOLAP${0}' -f $MockInstanceName
                        }

                        return @(
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockServiceName -PassThru -Force
                            )
                        )
                    }

                    Mock -CommandName Get-SQLPath -MockWith {
                        return 'C:\Program Files\Microsoft SQL Server'
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Analysis Services instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.AnalysisServicesFirewall | Should-BeTrue
                            $result.BrowserFirewall | Should-BeTrue
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'AS'
                        }
                    }

                    It 'Should return state as present' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Present'
                        }
                    }
                }

                Context 'When firewall rules for Analysis Services is disabled and SQL Browser is enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Analysis Services instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.AnalysisServicesFirewall | Should-BeFalse
                            $result.BrowserFirewall | Should-BeTrue
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'AS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rules for Analysis Services is enabled and SQL Browser is disabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Analysis Services instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.AnalysisServicesFirewall | Should-BeTrue
                            $result.BrowserFirewall | Should-BeFalse
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'AS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rules for both Analysis Services and SQL Browser are disabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq ('SQL Server Analysis Services instance {0}' -f $MockInstanceName)
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Browser'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.AnalysisServicesFirewall | Should-BeFalse
                            $result.BrowserFirewall | Should-BeFalse
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'AS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'RS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'Rs'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed (the service is missing)' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @()
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should not return $null for the read parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.DatabaseEngineFirewall | Should-BeFalsy
                        $result.BrowserFirewall | Should-BeFalsy
                        $result.ReportingServicesFirewall | Should-BeFalsy
                        $result.AnalysisServicesFirewall | Should-BeFalsy
                        $result.IntegrationServicesFirewall | Should-BeFalsy
                    }
                }

                It 'Should not return any installed features' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Features | Should-BeFalsy
                    }
                }

                It 'Should return state as absent' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        if ($MockInstanceName -eq 'MSSQLSERVER')
                        {
                            $mockServiceName = 'ReportServer'
                        }
                        else
                        {
                            $mockServiceName = 'ReportServer${0}' -f $MockInstanceName
                        }

                        return @(
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockServiceName -PassThru -Force
                            )
                        )
                    }

                    Mock -CommandName Get-SQLPath -MockWith {
                        return 'C:\Program Files\Microsoft SQL Server'
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 80'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 443'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.ReportingServicesFirewall | Should-BeTrue
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'RS'
                        }
                    }

                    It 'Should return state as present' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Present'
                        }
                    }
                }

                Context 'When firewall rule for SQL Server Reporting Services port 80 is disabled and and port 443 is enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 80'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 443'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.ReportingServicesFirewall | Should-BeFalse
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'RS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rule for SQL Server Reporting Services port 80 is enabled and and port 443 is disabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 80'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 443'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.ReportingServicesFirewall | Should-BeFalse
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'RS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rules for SQL Server Reporting Services port 80 and and port 443 is disabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 80'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Reporting Services 443'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.ReportingServicesFirewall | Should-BeFalse
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                            $result.IntegrationServicesFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'RS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'IS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'Is'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed (the service is missing)' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @()
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should not return $null for the read parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.DatabaseEngineFirewall | Should-BeFalsy
                        $result.BrowserFirewall | Should-BeFalsy
                        $result.ReportingServicesFirewall | Should-BeFalsy
                        $result.AnalysisServicesFirewall | Should-BeFalsy
                        $result.IntegrationServicesFirewall | Should-BeFalsy
                    }
                }

                It 'Should not return any installed features' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Features | Should-BeFalsy
                    }
                }

                It 'Should return state as absent' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        $mockServiceName = 'MsDtsServer{0}0' -f $MockSqlMajorVersion

                        return @(
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockServiceName -PassThru -Force
                            )
                        )
                    }

                    Mock -CommandName Get-SQLPath -MockWith {
                        return 'C:\Program Files\Microsoft SQL Server'
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Application'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Port'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.IntegrationServicesFirewall | Should-BeTrue
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'IS'
                        }
                    }

                    It 'Should return state as present' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Present'
                        }
                    }
                }

                Context 'When firewall rule for SQL Server Integration Services application is not in desired state and port 135 is in desired state' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Application'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Port'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.IntegrationServicesFirewall | Should-BeFalse
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'IS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rule for SQL Server Integration Services application is in desired state and port 135 is not in desired state' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Application'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Port'
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.IntegrationServicesFirewall | Should-BeFalse
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'IS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }

                Context 'When firewall rule for SQL Server Integration Services application and port 135 is not in desired state' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Application'
                        }

                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $false
                        } -ParameterFilter {
                            $DisplayName -eq 'SQL Server Integration Services Port'
                        }
                    }
                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.IntegrationServicesFirewall | Should-BeFalse
                            $result.ReportingServicesFirewall | Should-BeFalsy
                            $result.AnalysisServicesFirewall | Should-BeFalsy
                            $result.BrowserFirewall | Should-BeFalsy
                            $result.DatabaseEngineFirewall | Should-BeFalsy
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'IS'
                        }
                    }

                    It 'Should return state as absent' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Absent'
                        }
                    }
                }
            }
        }

        Context 'When using the features ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'RS,AS,SQLENGINE,IS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using another order and lower-case to test that casing and order does not matter.
                MockFeatures        = 'Is,Rs,As,SQLEngine'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the features are not installed (the service is missing)' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        return @()
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should return the same values as passed as parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                    }
                }

                It 'Should not return $null for the read parameters' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.DatabaseEngineFirewall | Should-BeFalsy
                        $result.BrowserFirewall | Should-BeFalsy
                        $result.ReportingServicesFirewall | Should-BeFalsy
                        $result.AnalysisServicesFirewall | Should-BeFalsy
                        $result.IntegrationServicesFirewall | Should-BeFalsy
                    }
                }

                It 'Should not return any installed features' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Features | Should-BeFalsy
                    }
                }

                It 'Should return state as absent' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-Service -MockWith {
                        if ($MockInstanceName -eq 'MSSQLSERVER')
                        {
                            $mockDatabaseServiceName = 'MSSQLSERVER'
                            $mockReportServiceName = 'ReportServer'
                            $mockAnalysisServiceName = 'MSSQLServerOLAPService'
                        }
                        else
                        {
                            $mockDatabaseServiceName = 'MSSQL${0}' -f $MockInstanceName
                            $mockReportServiceName = 'ReportServer${0}' -f $MockInstanceName
                            $mockAnalysisServiceName = 'MSOLAP${0}' -f $MockInstanceName
                        }

                        $mockIntegrationServiceName = 'MsDtsServer{0}0' -f $MockSqlMajorVersion

                        return @(
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockIntegrationServiceName -PassThru -Force
                            )
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockDatabaseServiceName -PassThru -Force
                            )
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockReportServiceName -PassThru -Force
                            )
                            (
                                New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockAnalysisServiceName -PassThru -Force
                            )
                        )
                    }

                    Mock -CommandName Get-SQLPath -MockWith {
                        return 'C:\Program Files\Microsoft SQL Server'
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockGetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are enabled' {
                    BeforeAll {
                        Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                            return $true
                        }
                    }

                    It 'Should return the same values as passed as parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        }
                    }

                    It 'Should not return correct value for read parameters' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.IntegrationServicesFirewall | Should-BeTrue
                            $result.ReportingServicesFirewall | Should-BeTrue
                            $result.AnalysisServicesFirewall | Should-BeTrue
                            $result.BrowserFirewall | Should-BeTrue
                            $result.DatabaseEngineFirewall | Should-BeTrue
                        }
                    }

                    It 'Should return correct installed feature' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Features | Should-Be 'SQLENGINE,RS,AS,IS'
                        }
                    }

                    It 'Should return state as present' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $result = Get-TargetResource @mockGetTargetResourceParameters

                            $result.Ensure | Should-Be 'Present'
                        }
                    }
                }
            }
        }

        Context 'When passing credentials in the parameter SourceCredential' {
            BeforeAll {
                Mock -CommandName Get-FileVersion -MockWith {
                    return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                }

                Mock -CommandName Get-Service -MockWith {
                    return @()
                }

                Mock -CommandName New-SmbMapping
                Mock -CommandName Remove-SmbMapping
            }

            BeforeEach {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $script:mockGetTargetResourceParameters.Features = 'SQLENGINE'
                }
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockGetTargetResourceParameters.Features = 'SQLENGINE'
                    $script:mockGetTargetResourceParameters.SourceCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @(
                        'COMPANY\SqlAdmin',
                        ('dummyPassword' | ConvertTo-SecureString -AsPlainText -Force)
                    )

                    $null = Get-TargetResource @mockGetTargetResourceParameters
                }

                Should-Invoke New-SmbMapping -Exactly -Scope It -Times 1
                Should-Invoke Remove-SmbMapping -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the default instance has a standalone Reporting Services installed' {
        BeforeAll {
            Mock -CommandName Get-FileVersion -MockWith {
                return @{ ProductVersion = '14.0.0.0' }
            }

            Mock -CommandName Get-Service -MockWith {
                return @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SQLServerReportingServices' -PassThru -Force
                    )
                )
            }

            Mock -CommandName Test-IsFirewallRuleInDesiredState -MockWith {
                return $true
            }
        }

        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockGetTargetResourceParameters.InstanceName = 'MSSQLSERVER'
                $script:mockGetTargetResourceParameters.Features = 'RS'
            }
        }

        It 'Should return the feature as installed and the state as present' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-TargetResource @mockGetTargetResourceParameters

                $result.Features | Should-Be 'RS'
                $result.ReportingServicesFirewall | Should-BeTrue
                $result.Ensure | Should-Be 'Present'
            }
        }
    }

    Context 'When only the SQL Server Browser rule exists for the database engine' {
        BeforeAll {
            Mock -CommandName Get-FileVersion -MockWith {
                return @{ ProductVersion = '16.0.0.0' }
            }

            Mock -CommandName Get-Service -MockWith {
                return @{ Name = 'MSSQLSERVER' }
            }

            Mock -CommandName Get-SQLPath -MockWith {
                return $TestDrive
            }

            Mock -CommandName Get-NetFirewallRule -MockWith {
                if ($DisplayName -eq 'SQL Server Browser')
                {
                    return New-CimInstance -ClassName 'MSFT_NetFirewallRule' -Namespace 'root/standardcimv2' -ClientOnly -Property @{
                        DisplayName = 'SQL Server Browser'
                        Enabled     = $true
                        Profile     = 'Any'
                        Direction   = 1 # Inbound
                    }
                }
            }

            Mock -CommandName Get-NetFirewallServiceFilter -MockWith {
                return @{ Service = 'SQLBrowser' }
            }
        }

        It 'Should report Absent and report the shared Browser rule as present' {
            InModuleScope -ScriptBlock {
                $result = Get-TargetResource -SourcePath $TestDrive -Features 'SQLENGINE' -InstanceName 'MSSQLSERVER'

                $result.Ensure | Should-Be 'Absent'
                $result.DatabaseEngineFirewall | Should-BeFalse
                $result.BrowserFirewall | Should-BeTrue
            }
        }
    }
}

Describe 'SqlWindowsFirewall\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                Features     = 'SQLENGINE'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the firewall rules should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }

        Context 'When the firewall rules should be absent' {
            BeforeAll {
                Mock -CommandName Get-NetFirewallRule -MockWith {
                    return @(
                        @{ DisplayName = 'SQL Server Browser' }
                        @{ DisplayName = 'SQL Server Database Engine instance OTHER' }
                        @{ DisplayName = 'SQL Server Reporting Services 80' }
                    )
                }
            }

            It 'Should return $true when only shared or unrequested rules exist' {
                InModuleScope -ScriptBlock {
                    $result = Test-TargetResource -Ensure 'Absent' @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the firewall rules should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When the firewall rules should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{ Ensure = 'Absent' }
                }

                Mock -CommandName Get-NetFirewallRule -MockWith {
                    return @{
                        DisplayName = $MockRuleName
                        Enabled     = 'False'
                    }
                }
            }

            It 'Should return $false when only <MockRuleName> remains' -ForEach @(
                @{ MockFeatures = 'SQLENGINE, AS'; MockRuleName = 'SQL Server Database Engine instance MSSQLSERVER' }
                @{ MockFeatures = 'RS'; MockRuleName = 'SQL Server Reporting Services 443' }
                @{ MockFeatures = 'IS'; MockRuleName = 'SQL Server Integration Services Port' }
            ) {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $result = Test-TargetResource -Ensure 'Absent' -Features $MockFeatures -InstanceName 'mssqlserver'

                    $result | Should-BeFalse
                }
            }
        }
    }
}

Describe 'SqlWindowsFirewall\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                SourcePath = $TestDrive
            }
        }

        Mock -CommandName Set-NetFirewallRule
        Mock -CommandName New-NetFirewallRule
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When using the instance <MockInstanceName>' -ForEach @(
        @{
            MockInstanceName = 'MSSQLSERVER'
        }
        @{
            MockInstanceName = 'TEST'
        }
    ) {
        BeforeAll {
            Mock -CommandName Test-TargetResource -MockWith {
                return $true
            }
        }

        BeforeEach {
            <#
                Pester only holds the inner-most foreach-variable in the $_-table,
                so it vill hold variables MockFeatures and MockSqlMajorVersion from
                the next Context-block. This adds this context-blocks foreach-variable
                to the $_-table so it is available.
            #>
            $_.MockInstanceName = $MockInstanceName

            InModuleScope -Parameters $_ -ScriptBlock {
                $script:mockSetTargetResourceParameters.InstanceName = $MockInstanceName
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'SQLENGINE'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'SQLEngine'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Features = ''
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should call the expected mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = Set-TargetResource @mockSetTargetResourceParameters

                        Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 0
                        Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are present for Database Engine and SQL Browser' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features               = 'SQLENGINE'
                                DatabaseEngineFirewall = $true
                                BrowserFirewall        = $true
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 0
                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                        }
                    }
                }

                Context 'When firewall rules are absent for Database Engine and present for SQL Browser' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features               = 'SQLENGINE'
                                DatabaseEngineFirewall = $false
                                BrowserFirewall        = $true
                            }
                        }

                        Mock -CommandName Get-SQLPath -MockWith {
                            return 'C:\Program Files\Microsoft SQL Server'
                        }
                    }

                    Context 'When firewall rule already exist' {
                        BeforeAll {
                            Mock -CommandName Get-NetFirewallRule -MockWith {
                                return @{
                                    DisplayName = 'SQL Server Database Engine instance {0}' -f $MockInstanceName
                                }
                            }
                        }

                        It 'Should call the expected mocks' {
                            InModuleScope -ScriptBlock {
                                Set-StrictMode -Version 1.0

                                $null = Set-TargetResource @mockSetTargetResourceParameters

                                Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 1
                                Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                            }
                        }
                    }

                    Context 'When firewall rule do not exist' {
                        BeforeAll {
                            Mock -CommandName Get-NetFirewallRule
                        }

                        It 'Should call the expected mocks' {
                            InModuleScope -ScriptBlock {
                                Set-StrictMode -Version 1.0

                                $null = Set-TargetResource @mockSetTargetResourceParameters

                                Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 0
                                Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 1
                            }
                        }
                    }
                }

                Context 'When firewall rules are present for Database Engine and absent for SQL Browser' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features               = 'SQLENGINE'
                                DatabaseEngineFirewall = $true
                                BrowserFirewall        = $false
                            }
                        }
                    }

                    Context 'When firewall rule do not exist' {
                        It 'Should call the expected mocks' {
                            InModuleScope -ScriptBlock {
                                Set-StrictMode -Version 1.0

                                $null = Set-TargetResource @mockSetTargetResourceParameters

                                Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 0
                                Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 1
                            }
                        }
                    }
                }

                Context 'When firewall rules for both SQL Engine and SQL Browser are disabled' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features               = 'SQLENGINE'
                                DatabaseEngineFirewall = $false
                                BrowserFirewall        = $false
                            }
                        }

                        Mock -CommandName Get-SQLPath -MockWith {
                            return 'C:\Program Files\Microsoft SQL Server'
                        }
                    }

                    Context 'When firewall rule for Database Engine already exist' {
                        BeforeAll {
                            Mock -CommandName Get-NetFirewallRule -MockWith {
                                return @{
                                    DisplayName = 'SQL Server Database Engine instance {0}' -f $MockInstanceName
                                }
                            }
                        }

                        It 'Should call the expected mocks' {
                            InModuleScope -ScriptBlock {
                                Set-StrictMode -Version 1.0

                                $null = Set-TargetResource @mockSetTargetResourceParameters

                                Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 1 #-Because 'the rule already exist for the Database Engine'
                                Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 1 #-Because 'no rule exist for the SQL Browser'
                            }
                        }
                    }

                    Context 'When firewall rule for Database Engine do not exist' {
                        BeforeAll {
                            Mock -CommandName Get-NetFirewallRule
                        }

                        It 'Should call the expected mocks' {
                            InModuleScope -ScriptBlock {
                                Set-StrictMode -Version 1.0

                                $null = Set-TargetResource @mockSetTargetResourceParameters

                                Should-Invoke -CommandName Set-NetFirewallRule -Exactly -Scope It -Times 0 #-Because 'no rules exist to change'
                                Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 2 #-Because 'no rule exist for either the Database Engine or SQL Browser'
                            }
                        }
                    }
                }
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'AS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'As'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Features = ''
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should call the expected mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = Set-TargetResource @mockSetTargetResourceParameters

                        Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are present for Analysis Services and SQL Browser' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                 = 'AS'
                                AnalysisServicesFirewall = $true
                                BrowserFirewall          = $true
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                        }
                    }
                }

                Context 'When firewall rules are absent for Analysis Services and present for SQL Browser' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                 = 'AS'
                                AnalysisServicesFirewall = $false
                                BrowserFirewall          = $true
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 1
                        }
                    }
                }

                Context 'When firewall rules are present for Analysis Services and absent for SQL Browser' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                 = 'AS'
                                AnalysisServicesFirewall = $true
                                BrowserFirewall          = $false
                            }
                        }
                    }

                    Context 'When firewall rule do not exist' {
                        It 'Should call the expected mocks' {
                            InModuleScope -ScriptBlock {
                                Set-StrictMode -Version 1.0

                                $null = Set-TargetResource @mockSetTargetResourceParameters

                                Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 1
                            }
                        }
                    }
                }

                Context 'When firewall rules for both Analysis Services and SQL Browser are disabled' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                 = 'AS'
                                AnalysisServicesFirewall = $false
                                BrowserFirewall          = $false
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 2 #-Because 'no rule exist for either Analysis Services or SQL Browser'
                        }
                    }
                }
            }
        }

        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'RS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'Rs'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Features = ''
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should call the expected mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = Set-TargetResource @mockSetTargetResourceParameters

                        Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are present for Reporting Services' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                  = 'RS'
                                ReportingServicesFirewall = $true
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                        }
                    }
                }

                Context 'When firewall rules are absent for Reporting Services' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                  = 'RS'
                                ReportingServicesFirewall = $false
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 2
                        }
                    }
                }
            }
        }


        Context 'When using the feature ''<MockFeatures>'' and major version ''<MockSqlMajorVersion>''' -ForEach @(
            <#
                Testing two major versions to verify Integration Services differences (i.e service name).
                No point in testing each supported SQL Server version, since there are no difference
                between the other major versions.
            #>
            @{
                MockFeatures        = 'IS'
                MockSqlMajorVersion = '11' # SQL Server 2012
            }
            @{
                # Using lower-case to test that casing does not matter.
                MockFeatures        = 'Is'
                MockSqlMajorVersion = '10' # SQL Server 2008 and 2008 R2
            }
        ) {
            Context 'When the feature is not installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Features = ''
                        }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                It 'Should call the expected mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $null = Set-TargetResource @mockSetTargetResourceParameters

                        Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                    }
                }
            }

            Context 'When the feature is installed' {
                BeforeAll {
                    Mock -CommandName Get-FileVersion -MockWith {
                        return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                    }
                }

                BeforeEach {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        $script:mockSetTargetResourceParameters.Features = $MockFeatures
                    }
                }

                Context 'When firewall rules are present for Integration Services' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                    = 'IS'
                                IntegrationServicesFirewall = $true
                            }
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 0
                        }
                    }
                }

                Context 'When firewall rules are absent for Integration Services' {
                    BeforeAll {
                        Mock -CommandName Get-TargetResource -MockWith {
                            return @{
                                Features                    = 'IS'
                                IntegrationServicesFirewall = $false
                            }
                        }

                        Mock -CommandName Get-SQLPath -MockWith {
                            return 'C:\Program Files\Microsoft SQL Server'
                        }
                    }

                    It 'Should call the expected mocks' {
                        InModuleScope -ScriptBlock {
                            Set-StrictMode -Version 1.0

                            $null = Set-TargetResource @mockSetTargetResourceParameters

                            Should-Invoke -CommandName New-NetFirewallRule -Exactly -Scope It -Times 2
                        }
                    }
                }
            }
        }

        Context 'When passing credentials in the parameter SourceCredential' {
            BeforeAll {
                Mock -CommandName Get-FileVersion -MockWith {
                    return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                }

                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Features = ''
                    }
                }

                Mock -CommandName New-SmbMapping
                Mock -CommandName Remove-SmbMapping
            }

            BeforeEach {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $script:mockSetTargetResourceParameters.Features = 'SQLENGINE'
                }
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSetTargetResourceParameters.Features = 'SQLENGINE'
                    $script:mockSetTargetResourceParameters.SourceCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @(
                        'COMPANY\SqlAdmin',
                        ('dummyPassword' | ConvertTo-SecureString -AsPlainText -Force)
                    )

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke New-SmbMapping -Exactly -Scope It -Times 1
                Should-Invoke Remove-SmbMapping -Exactly -Scope It -Times 1
            }
        }

        Context 'When Test-TargetResource returns false at the end of Set-TargetResource' {
            BeforeAll {
                Mock -CommandName Get-FileVersion -MockWith {
                    return @{ ProductVersion = "$MockSqlMajorVersion.0.0.0" }
                }

                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Features = ''
                    }
                }

                Mock -CommandName Test-TargetResource -MockWith {
                    return $false
                }
            }

            BeforeEach {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $script:mockSetTargetResourceParameters.Features = 'SQLENGINE'
                }
            }

            It 'Should call the correct mocks' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSetTargetResourceParameters.Features = 'SQLENGINE'

                    $mockErrorMessage = $script:localizedData.TestFailedAfterSet

                    $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }
            }
        }
    }

    Context 'When the firewall rules should be absent' {
        BeforeAll {
            Mock -CommandName Get-FileVersion -MockWith {
                return @{ ProductVersion = '16.0.0.0' }
            }

            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    Ensure   = 'Absent'
                    Features = ''
                }
            }

            Mock -CommandName Get-NetFirewallRule -MockWith {
                return $script:mockFirewallRules
            }

            Mock -CommandName Remove-NetFirewallRule -MockWith {
                $script:mockFirewallRules = @($script:mockFirewallRules | Where-Object -FilterScript {
                        $_.DisplayName -notin $InputObject.DisplayName
                    })
            }
        }

        BeforeEach {
            $script:mockFirewallRules = @(
                'SQL Server Database Engine instance TEST'
                'SQL Server Analysis Services instance TEST'
                'SQL Server Reporting Services 80'
                'SQL Server Reporting Services 443'
                'SQL Server Integration Services Application'
                'SQL Server Integration Services Port'
                'SQL Server Database Engine instance OTHER'
                'SQL Server Browser'
            ) | ForEach-Object -Process {
                New-CimInstance -ClassName 'MSFT_NetFirewallRule' -Namespace 'root/standardcimv2' -ClientOnly -Property @{
                    DisplayName = $_
                }
            }
        }

        It 'Should remove all six requested rules and keep the Browser and other instance rules' {
            InModuleScope -ScriptBlock {
                Set-TargetResource -Ensure 'Absent' -Features ' sqlengine, AS, RS, IS ' -InstanceName 'test' -SourcePath $TestDrive
            }

            $mockFirewallRules.Count | Should-Be 2
            $mockFirewallRules[0].DisplayName | Should-Be 'SQL Server Database Engine instance OTHER'
            $mockFirewallRules[1].DisplayName | Should-Be 'SQL Server Browser'

            Should-Invoke Remove-NetFirewallRule -Exactly -Scope It -Times 1
            Should-NotInvoke New-NetFirewallRule -Scope It
            Should-NotInvoke Set-NetFirewallRule -Scope It
            Should-NotInvoke Get-FileVersion -Scope It
        }

        It 'Should leave rules for unrequested features and do nothing on the second run' {
            InModuleScope -ScriptBlock {
                Set-TargetResource -Ensure 'Absent' -Features 'SQLENGINE' -InstanceName 'TEST'
                Set-TargetResource -Ensure 'Absent' -Features 'SQLENGINE' -InstanceName 'TEST'
            }

            $mockFirewallRules.Count | Should-Be 7
            ($mockFirewallRules.DisplayName -contains 'SQL Server Database Engine instance TEST') | Should-BeFalse

            Should-Invoke Remove-NetFirewallRule -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlWindowsFirewall/Get-SqlRootPath' -Tag 'Helper' {
    BeforeDiscovery {
        $mockTestCases = @(
            @{
                MockFeature         = 'AS'
                MockSqlMajorVersion = $null
            }
            @{
                # Lower-case to test that casing does not matter.
                MockFeature         = 'SQLEngine'
                MockSqlMajorVersion = $null
            }
            @{
                MockFeature         = 'IS'
                MockSqlMajorVersion = '12'
            }
        )
    }

    Context 'When getting path for feature ''<MockFeature>''' -ForEach $mockTestCases {
        BeforeAll {
            Mock -CommandName Get-ItemProperty -MockWith {
                return  @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'MSSQLSERVER' -Value 'MSSQL$TEST' -PassThru -Force
                    )
                )
            } -ParameterFilter {
                $Name -eq 'MSSQLSERVER'
            }

            Mock -CommandName Get-ItemProperty -MockWith {
                return @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'SQLBinRoot' -Value 'C:\Mocked\Path' -PassThru -Force
                    )
                )
            } -ParameterFilter {
                $Name -eq 'SQLBinRoot'
            }

            Mock -CommandName Get-ItemProperty -MockWith {
                return @(
                    (
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'SQLPath' -Value 'C:\Mocked\Path' -PassThru -Force
                    )
                )
            } -ParameterFilter {
                $Name -eq 'SQLPath'
            }
        }

        It 'Should return the the correct path' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $result = Get-SQLPath -Feature $MockFeature -InstanceName 'MSSQLSERVER' -SQLVersion $MockSqlMajorVersion

                $result | Should-Be 'C:\Mocked\Path'
            }
        }
    }
}

Describe 'SqlWindowsFirewall/Test-IsFirewallRuleInDesiredState' -Tag 'Helper' {
    Context 'When the firewall rule does not exist' {
        BeforeAll {
            Mock -CommandName Get-NetFirewallRule -MockWith {
                return @()
            }
        }

        It 'Should return $false' {
            InModuleScope -ScriptBlock {
                $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled $true -Profile 'Any' -Direction 'Inbound'

                $result | Should-BeFalse
            }
        }
    }

    Context 'When the firewall rule exist' {
        BeforeAll {
            Mock -CommandName Get-NetFirewallRule -MockWith {
                return @(
                    @{
                        DisplayName = 'RuleName'
                        Enabled     = 'True'
                        Profile     = 'Any'
                        Direction   = 'Inbound'
                    }
                )
            }
        }

        Context 'When the property Enabled does not match' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'False' -Profile 'Any' -Direction 'Inbound'

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When the property Profile does not match' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Domain' -Direction 'Inbound'

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When the property Direction does not match' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Outbound'

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When neither the parameter Program, Service, Protocol, and LocalPort is specified in the call' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound'

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When the parameter Program is specified in the call' {
            BeforeAll {
                Mock -CommandName Get-NetFirewallRule -MockWith {
                    return @(
                        (
                            New-CimInstance -ClassName 'MSFT_NetFirewallRule' -Property @{
                                DisplayName = 'RuleName'
                                Enabled     = $true
                                Profile     = 'Any'
                                Direction   = 1 # 1 = Inbound, 2 = Outbound
                            } -Namespace 'root/standardcimv2' -ClientOnly
                        )
                    )
                }

                Mock -CommandName Get-NetFirewallApplicationFilter -MockWith {
                    return @(
                        @{
                            Program = 'ProgramName'
                        }
                    )
                }
            }

            Context 'When the program specified does not match' {
                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Program 'WrongProgramName'

                        $result | Should-BeFalse
                    }
                }
            }

            Context 'When the program specified do match' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Program 'ProgramName'

                        $result | Should-BeTrue
                    }
                }
            }
        }

        Context 'When the parameter Service is specified in the call' {
            BeforeAll {
                Mock -CommandName Get-NetFirewallRule -MockWith {
                    return @(
                        (
                            New-CimInstance -ClassName 'MSFT_NetFirewallRule' -Property @{
                                DisplayName = 'RuleName'
                                Enabled     = $true
                                Profile     = 'Any'
                                Direction   = 1 # 1 = Inbound, 2 = Outbound
                            } -Namespace 'root/standardcimv2' -ClientOnly
                        )
                    )
                }

                Mock -CommandName Get-NetFirewallServiceFilter -MockWith {
                    return @(
                        @{
                            Service = 'ServiceName'
                        }
                    )
                }
            }

            Context 'When the service specified does not match' {
                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Service 'WrongServiceName'

                        $result | Should-BeFalse
                    }
                }
            }

            Context 'When the service specified do match' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Service 'ServiceName'

                        $result | Should-BeTrue
                    }
                }
            }
        }

        Context 'When just the parameter Protocol is specified in the call' {
            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Protocol 'TCP'

                    $result | Should-BeFalse
                }
            }
        }

        Context 'When both the parameter Protocol And LocalPort is specified in the call' {
            BeforeAll {
                Mock -CommandName Get-NetFirewallRule -MockWith {
                    return @(
                        (
                            New-CimInstance -ClassName 'MSFT_NetFirewallRule' -Property @{
                                DisplayName = 'RuleName'
                                Enabled     = $true
                                Profile     = 'Any'
                                Direction   = 1 # 1 = Inbound, 2 = Outbound
                            } -Namespace 'root/standardcimv2' -ClientOnly
                        )
                    )
                }

                Mock -CommandName Get-NetFirewallPortFilter -MockWith {
                    return @(
                        @{
                            Protocol  = 'TCP'
                            LocalPort = '1433'
                        }
                    )
                }
            }

            Context 'When the protocol and local port specified does not match' {
                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Protocol 'TCP' -LocalPort '1434'

                        $result | Should-BeFalse
                    }
                }
            }

            Context 'When the protocol and local port specified do match' {
                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        $result = Test-IsFirewallRuleInDesiredState -DisplayName 'RuleName' -Enabled 'True' -Profile 'Any' -Direction 'Inbound' -Protocol 'TCP' -LocalPort '1433'

                        $result | Should-BeTrue
                    }
                }
            }
        }
    }
}
