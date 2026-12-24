<#
    .SYNOPSIS
        Unit test for DSC_SqlDatabaseMail DSC resource.

#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlDatabaseMail'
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

Describe 'DSC_SqlDatabaseMail command metadata' {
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
            @{
                MockCommandName    = 'Test-TargetResource'
                MockParameterName  = 'LoggingLevel'
                MockExpectedValues = @('Normal', 'Extended', 'Verbose')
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
            @{
                MockCommandName    = 'Set-TargetResource'
                MockParameterName  = 'LoggingLevel'
                MockExpectedValues = @('Normal', 'Extended', 'Verbose')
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
}

Describe 'DSC_SqlDatabaseMail\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        $mockAccountName = 'MyMail'
        $mockEmailAddress = 'NoReply@company.local'
        $mockReplyToAddress = $mockEmailAddress
        $mockProfileName = 'MyMailProfile'
        $mockMailServerName = 'mail.company.local'
        $mockDisplayName = $mockMailServerName
        $mockDescription = 'My mail description'
        $mockTcpPort = 25
        $mockUseDefaultCredentials = $false

        $mockDatabaseMailDisabledConfigValue = 0
        $mockDatabaseMailEnabledConfigValue = 1

        # Contains mocked object that is used between several mocks.
        $mailAccountObject = {
            New-Object -TypeName Object |
                Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockAccountName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'DisplayName' -Value $mockDisplayName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'EmailAddress' -Value $mockEmailAddress -PassThru |
                Add-Member -MemberType NoteProperty -Name 'ReplyToAddress' -Value $mockReplyToAddress -PassThru |
                Add-Member -MemberType NoteProperty -Name 'Description' -Value $mockDynamicDescription -PassThru |
                Add-Member -MemberType ScriptProperty -Name 'MailServers' -Value {
                    return @(
                        New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockMailServerName -PassThru |
                            Add-Member -MemberType NoteProperty -Name 'Port' -Value $mockTcpPort -PassThru -Force |
                            Add-Member -MemberType NoteProperty -Name 'UseDefaultCredentials' -Value $mockUseDefaultCredentials -PassThru -Force
                        )
                    } -PassThru -Force
        }

        $mailProfileObject = {
            return @(
                New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockProfileName -PassThru |
                    Add-Member -MemberType NoteProperty -Name 'Description' -Value $mockProfileName -PassThru -Force
            )
        }

        $mockConnectSQL = {
            return New-Object -TypeName Object |
                Add-Member -MemberType ScriptProperty -Name 'Configuration' -Value {
                    return New-Object -TypeName Object |
                        Add-Member -MemberType ScriptProperty -Name 'DatabaseMailEnabled' -Value {
                            return New-Object -TypeName Object |
                                Add-Member -MemberType NoteProperty -Name 'RunValue' -Value $mockDynamicDatabaseMailEnabledRunValue -PassThru -Force
                            } -PassThru -Force
                        } -PassThru |
                        Add-Member -MemberType ScriptProperty -Name 'Mail' -Value {
                            return New-Object -TypeName Object |
                                Add-Member -MemberType ScriptProperty -Name 'Accounts' -Value {
                                    # This executes the variable that contains the mock
                                    return @( & $mailAccountObject )
                                } -PassThru |
                                Add-Member -MemberType ScriptProperty -Name 'ConfigurationValues' -Value {
                                    return @{
                                        'LoggingLevel' = New-Object -TypeName Object |
                                            Add-Member -MemberType NoteProperty -Name 'Value' -Value $mockDynamicLoggingLevelValue -PassThru -Force
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType ScriptProperty -Name 'Profiles' -Value {
                                        # This executes the variable that contains the mock
                                        return @( & $mailProfileObject )
                                    } -PassThru -Force
                                } -PassThru |
                                Add-Member -MemberType ScriptProperty -Name 'JobServer' -Value {
                                    return New-Object -TypeName Object |
                                        Add-Member -MemberType NoteProperty -Name 'AgentMailType' -Value 'DatabaseMail' -PassThru |
                                        Add-Member -MemberType NoteProperty -Name 'DatabaseMailProfile' -Value $mockProfileName -PassThru -Force
                                    } -PassThru -Force
        }

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the configuration is absent' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

                $inModuleScopeParameters = @{
                    MockEmailAddress   = $mockEmailAddress
                    MockMailServerName = $mockMailServerName
                    MockProfileName    = $mockProfileName
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $script:mockGetTargetResourceParameters = $mockDefaultParameters.Clone()
                    $script:mockGetTargetResourceParameters.AccountName = 'MissingAccount'
                    $script:mockGetTargetResourceParameters.EmailAddress = $MockEmailAddress
                    $script:mockGetTargetResourceParameters.MailServerName = $MockMailServerName
                    $script:mockGetTargetResourceParameters.ProfileName = $MockProfileName
                }
            }

            It 'Should return the state as absent' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.Ensure | Should-Be 'Absent'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }

            It 'Should return $null for the rest of the properties' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.AccountName | Should-BeFalsy
                    $getTargetResourceResult.EmailAddress | Should-BeFalsy
                    $getTargetResourceResult.MailServerName | Should-BeFalsy
                    $getTargetResourceResult.LoggingLevel | Should-BeFalsy
                    $getTargetResourceResult.ProfileName | Should-BeFalsy
                    $getTargetResourceResult.DisplayName | Should-BeFalsy
                    $getTargetResourceResult.ReplyToAddress | Should-BeFalsy
                    $getTargetResourceResult.Description | Should-BeFalsy
                    $getTargetResourceResult.TcpPort | Should-BeFalsy
                    $getTargetResourceResult.UseDefaultCredentials | Should-BeFalsy
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the configuration is present' {
            BeforeAll {
                $mockDynamicLoggingLevelValue = $mockLoggingLevelNormalValue
                $mockDynamicDescription = $mockDescription
                $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailEnabledConfigValue

                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

                $inModuleScopeParameters = @{
                    MockAccountName    = $mockAccountName
                    MockEmailAddress   = $mockEmailAddress
                    MockMailServerName = $mockMailServerName
                    MockProfileName    = $mockProfileName
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $script:mockGetTargetResourceParameters = $mockDefaultParameters.Clone()
                    $script:mockGetTargetResourceParameters.AccountName = $MockAccountName
                    $script:mockGetTargetResourceParameters.EmailAddress = $MockEmailAddress
                    $script:mockGetTargetResourceParameters.MailServerName = $MockMailServerName
                    $script:mockGetTargetResourceParameters.ProfileName = $MockProfileName
                }
            }

            It 'Should return the state as present' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.Ensure | Should-Be 'Present'
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }

            It 'Should return the same values as passed as parameters' {
                InModuleScope -ScriptBlock {
                    $result = Get-TargetResource @mockGetTargetResourceParameters

                    $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                    $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }

            It 'Should return the correct values for the rest of the properties' {
                $inModuleScopeParameters = @{
                    MockAccountName       = $mockAccountName
                    MockEmailAddress      = $mockEmailAddress
                    MockMailServerName    = $mockMailServerName
                    MockProfileName       = $mockProfileName
                    MockLoggingLevel      = $mockLoggingLevelNormal
                    MockDisplayName       = $mockDisplayName
                    MockReplyToAddress    = $mockReplyToAddress
                    MockDescription       = $mockDescription
                    MockTcpPort           = $mockTcpPort
                    MockUseDefaultCredentials = $mockUseDefaultCredentials
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.AccountName | Should-Be $MockAccountName
                    $getTargetResourceResult.EmailAddress | Should-Be $MockEmailAddress
                    $getTargetResourceResult.MailServerName | Should-Be $MockMailServerName
                    $getTargetResourceResult.LoggingLevel | Should-Be $MockLoggingLevel
                    $getTargetResourceResult.ProfileName | Should-Be $MockProfileName
                    $getTargetResourceResult.DisplayName | Should-Be $MockDisplayName
                    $getTargetResourceResult.ReplyToAddress | Should-Be $MockReplyToAddress
                    $getTargetResourceResult.Description | Should-Be $MockDescription
                    $getTargetResourceResult.TcpPort | Should-Be $MockTcpPort
                    $getTargetResourceResult.UseDefaultCredentials | Should-Be $MockUseDefaultCredentials
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the current logging level is <LoggingLevel>' -ForEach @(
            @{
                LoggingLevel      = 'Normal'
                LoggingLevelValue = '1'
            },
            @{
                LoggingLevel      = 'Extended'
                LoggingLevelValue = '2'
            }
            @{
                LoggingLevel      = 'Verbose'
                LoggingLevelValue = '3'
            }
        ) {
            BeforeAll {
                $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailEnabledConfigValue
                $mockDynamicLoggingLevelValue = $LoggingLevelValue

                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

                $inModuleScopeParameters = @{
                    MockAccountName    = $mockAccountName
                    MockEmailAddress   = $mockEmailAddress
                    MockMailServerName = $mockMailServerName
                    MockProfileName    = $mockProfileName
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $script:mockGetTargetResourceParameters = $mockDefaultParameters.Clone()
                    $script:mockGetTargetResourceParameters.AccountName = $MockAccountName
                    $script:mockGetTargetResourceParameters.EmailAddress = $MockEmailAddress
                    $script:mockGetTargetResourceParameters.MailServerName = $MockMailServerName
                    $script:mockGetTargetResourceParameters.ProfileName = $MockProfileName
                }
            }

            It 'Should return the correct value for property LoggingLevel' {
                $inModuleScopeParameters = @{
                    MockLoggingLevel = $LoggingLevel
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.LoggingLevel | Should-Be $MockLoggingLevel
                }
            }
        }

        Context 'When the current description is returned as an empty string' {
            BeforeAll {
                $mockDynamicDescription = ''

                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
            }

            It 'Should return $null for property Description' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.Description | Should-BeFalsy
                }
            }
        }

        Context 'When the Database Mail feature is disabled' {
            BeforeAll {
                $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailDisabledConfigValue

                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                    $getTargetResourceResult.Ensure | Should-Be 'Absent'
                    $getTargetResourceResult.AccountName | Should-BeFalsy
                }
            }
        }
    }

    Context 'When the database mail account is not found' {
        BeforeAll {
            $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailEnabledConfigValue

            $inModuleScopeParameters = @{
                MockEmailAddress   = $mockEmailAddress
                MockMailServerName = $mockMailServerName
                MockProfileName    = $mockProfileName
            }

            InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                $script:mockGetTargetResourceParameters = $mockDefaultParameters.Clone()
                $script:mockGetTargetResourceParameters.AccountName = 'UnknownAccount'
                $script:mockGetTargetResourceParameters.EmailAddress = $MockEmailAddress
                $script:mockGetTargetResourceParameters.MailServerName = $MockMailServerName
                $script:mockGetTargetResourceParameters.ProfileName = $MockProfileName
            }

            Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
        }

        It 'Should return ''Absent'' for property Ensure' {
            InModuleScope -ScriptBlock {
                $getTargetResourceResult = Get-TargetResource @mockGetTargetResourceParameters

                $getTargetResourceResult.Ensure | Should-Be 'Absent'
            }
        }
    }
}

Describe 'DSC_SqlDatabaseMail\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        $mockAccountName = 'MyMail'
        $mockEmailAddress = 'NoReply@company.local'
        $mockReplyToAddress = $mockEmailAddress
        $mockProfileName = 'MyMailProfile'
        $mockMailServerName = 'mail.company.local'
        $mockDisplayName = $mockMailServerName
        $mockDescription = 'My mail description'
        $mockTcpPort = 25
        $mockUseDefaultCredentials = $false
        $mockLoggingLevel = 'Normal'

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName   = 'MSSQLSERVER'
                ServerName     = 'localhost'
                AccountName    = 'MyMail'
                EmailAddress   = 'NoReply@company.local'
                MailServerName = 'mail.company.local'
                ProfileName    = 'MyMailProfile'
            }
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the configuration is absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return the state as $true' {
                InModuleScope -ScriptBlock {
                    $testTargetResourceParameters = $script:mockDefaultParameters.Clone()
                    $testTargetResourceParameters.Ensure = 'Absent'
                    $testTargetResourceParameters.AccountName = 'MissingAccount'

                    $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters

                    $testTargetResourceResult | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the configuration is present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure                = 'Present'
                        ServerName            = $mockServerName
                        InstanceName          = $mockInstanceName
                        AccountName           = $mockAccountName
                        EmailAddress          = $mockEmailAddress
                        MailServerName        = $mockMailServerName
                        LoggingLevel          = $mockLoggingLevel
                        ProfileName           = $mockProfileName
                        DisplayName           = $mockDisplayName
                        ReplyToAddress        = $mockReplyToAddress
                        Description           = $mockDescription
                        TcpPort               = $mockTcpPort
                        UseDefaultCredentials = $mockUseDefaultCredentials
                    }
                }
            }

            It 'Should return the state as $true' {
                $inModuleScopeParameters = @{
                    MockLoggingLevel          = $mockLoggingLevel
                    MockDisplayName           = $mockDisplayName
                    MockReplyToAddress        = $mockReplyToAddress
                    MockDescription           = $mockDescription
                    MockTcpPort               = $mockTcpPort
                    MockUseDefaultCredentials = $mockUseDefaultCredentials
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $testTargetResourceParameters = $script:mockDefaultParameters.Clone()
                    $testTargetResourceParameters.LoggingLevel = $MockLoggingLevel
                    $testTargetResourceParameters.DisplayName = $MockDisplayName
                    $testTargetResourceParameters.ReplyToAddress = $MockReplyToAddress
                    $testTargetResourceParameters.Description = $MockDescription
                    $testTargetResourceParameters.TcpPort = $MockTcpPort
                    $testTargetResourceParameters.UseDefaultCredentials = $MockUseDefaultCredentials

                    $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters

                    $testTargetResourceResult | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the configuration should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return the state as $false' {
                InModuleScope -ScriptBlock {
                    $testTargetResourceParameters = $script:mockDefaultParameters.Clone()
                    $testTargetResourceParameters.Ensure = 'Absent'

                    $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters
                    $testTargetResourceResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the configuration should be present' {
            BeforeDiscovery {
                $testCase = @(
                    @{
                        Property      = 'EmailAddress'
                        PropertyValue = 'wrong@email.address'
                    }
                    @{
                        Property      = 'MailServerName'
                        PropertyValue = 'smtp.contoso.com'
                    }
                    @{
                        Property      = 'ProfileName'
                        PropertyValue = 'NewProfile'
                    }
                    @{
                        Property      = 'DisplayName'
                        PropertyValue = 'New display name'
                    }
                    @{
                        Property      = 'ReplyToAddress'
                        PropertyValue = 'new-reply@email.address'
                    }
                    @{
                        Property      = 'Description'
                        PropertyValue = 'New description'
                    }
                    @{
                        Property      = 'LoggingLevel'
                        PropertyValue = 'Extended'
                    }
                    @{
                        Property      = 'TcpPort'
                        PropertyValue = '2525'
                    }
                    @{
                        Property      = 'UseDefaultCredentials'
                        PropertyValue = $true
                    }
                )
            }

            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure                = 'Present'
                        ServerName            = $mockServerName
                        InstanceName          = $mockInstanceName
                        AccountName           = $mockAccountName
                        EmailAddress          = $mockEmailAddress
                        MailServerName        = $mockMailServerName
                        LoggingLevel          = 'Normal'
                        ProfileName           = $mockProfileName
                        DisplayName           = $mockDisplayName
                        ReplyToAddress        = $mockReplyToAddress
                        Description           = $mockDescription
                        TcpPort               = $mockTcpPort
                        UseDefaultCredentials = $mockUseDefaultCredentials
                    }
                }
            }

            It 'Should return the state as $false when <Property> is missing' -ForEach @(
                @{
                    Property      = 'AccountName'
                    PropertyValue = 'MissingAccountName'
                }
            ) {
                $inModuleScopeParameters = @{
                    Property      = $Property
                    PropertyValue = $PropertyValue
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $testTargetResourceParameters = $script:mockDefaultParameters.Clone()
                    $testTargetResourceParameters.$Property = $PropertyValue

                    $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters
                    $testTargetResourceResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }

            It 'Should return the state as $false when <Property> is wrong' -ForEach $testCase {
                $inModuleScopeParameters = @{
                    Property      = $Property
                    PropertyValue = $PropertyValue
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $testTargetResourceParameters = $script:mockDefaultParameters.Clone()
                    $testTargetResourceParameters.$Property = $PropertyValue

                    $testTargetResourceResult = Test-TargetResource @testTargetResourceParameters
                    $testTargetResourceResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }
    }
}

Describe 'DSC_SqlDatabaseMail\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        $mockServerName = 'localhost'
        $mockInstanceName = 'MSSQLSERVER'
        $mockAccountName = 'MyMail'
        $mockEmailAddress = 'NoReply@company.local'
        $mockReplyToAddress = $mockEmailAddress
        $mockProfileName = 'MyMailProfile'
        $mockMailServerName = 'mail.company.local'
        $mockDisplayName = $mockMailServerName
        $mockDescription = 'My mail description'
        $mockTcpPort = 25
        $mockUseDefaultCredentials = $false

        $mockDatabaseMailDisabledConfigValue = 0
        $mockDatabaseMailEnabledConfigValue = 1

        $mockAgentMailTypeDatabaseMail = 'DatabaseMail'
        $mockAgentMailTypeSqlAgentMail = 'SQLAgentMail'

        $mockLoggingLevelNormal = 'Normal'
        $mockLoggingLevelNormalValue = '1'
        $mockLoggingLevelExtended = 'Extended'
        $mockLoggingLevelExtendedValue = '2'
        $mockLoggingLevelVerbose = 'Verbose'
        $mockLoggingLevelVerboseValue = '3'

        $mockMissingAccountName = 'MissingAccount'

        # Default parameters that are used for the It-blocks.
        $mockDefaultParameters = @{
            InstanceName   = $mockInstanceName
            ServerName     = $mockServerName
            AccountName    = $mockAccountName
            EmailAddress   = $mockEmailAddress
            MailServerName = $mockMailServerName
            ProfileName    = $mockProfileName
        }

        # Contains mocked object that is used between several mocks.
        $mailAccountObject = {
            New-Object -TypeName Object |
                Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockAccountName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'DisplayName' -Value $mockDisplayName -PassThru |
                Add-Member -MemberType NoteProperty -Name 'EmailAddress' -Value $mockEmailAddress -PassThru |
                Add-Member -MemberType NoteProperty -Name 'ReplyToAddress' -Value $mockReplyToAddress -PassThru |
                Add-Member -MemberType NoteProperty -Name 'Description' -Value $mockDynamicDescription -PassThru |
                Add-Member -MemberType ScriptProperty -Name 'MailServers' -Value {
                return @(
                    New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockMailServerName -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'Port' -Value $mockTcpPort -PassThru |
                        Add-Member -MemberType NoteProperty -Name 'UseDefaultCredentials' -Value $mockUseDefaultCredentials -PassThru |
                        Add-Member -MemberType ScriptMethod -Name 'Rename' -Value {
                            InModuleScope -ScriptBlock {
                                $script:MailServerRenameMethodCallCount += 1
                            }
                    } -PassThru |
                        Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                            InModuleScope -ScriptBlock {
                                $script:MailServerAlterMethodCallCount += 1
                            }
                    } -PassThru -Force
                )
            } -PassThru |
                Add-Member -MemberType ScriptMethod -Name 'Create' -Value {
                    InModuleScope -ScriptBlock {
                        $script:MailAccountCreateMethodCallCount += 1
                    }
            } -PassThru |
                Add-Member -MemberType ScriptMethod -Name 'Drop' -Value {
                    InModuleScope -ScriptBlock {
                        $script:MailAccountDropMethodCallCount += 1
                    }
            } -PassThru |
                Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                    InModuleScope -ScriptBlock {
                        $script:MailAccountAlterMethodCallCount += 1
                    }
                } -PassThru -Force
        }

        $mockNewObject_MailAccount = {
            # This executes the variable that contains the mock
            return @( & $mailAccountObject )
        }

        $mailProfileObject = {
            return @(
                New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $mockProfileName -PassThru |
                    Add-Member -MemberType NoteProperty -Name 'Description' -Value $mockProfileName -PassThru |
                    Add-Member -MemberType ScriptMethod -Name 'Create' -Value {
                        InModuleScope -ScriptBlock {
                            $script:MailProfileCreateMethodCallCount += 1
                        }
                } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                        InModuleScope -ScriptBlock {
                            $script:MailProfileAlterMethodCallCount += 1
                        }
                } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name 'Drop' -Value {
                        InModuleScope -ScriptBlock {
                            $script:MailProfileDropMethodCallCount += 1
                        }
                    } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name 'AddPrincipal' -Value {
                        InModuleScope -ScriptBlock {
                            $script:MailProfileAddPrincipalMethodCallCount += 1
                        }
                } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name 'AddAccount' -Value {
                        InModuleScope -ScriptBlock {
                            $script:MailProfileAddAccountMethodCallCount += 1
                        }
                } -PassThru -Force
            )
        }

        $mockNewObject_MailProfile = {
            # This executes the variable that contains the mock
            return @( & $mailProfileObject )
        }

        $mockConnectSQL = {
            return New-Object -TypeName Object |
                Add-Member -MemberType ScriptProperty -Name 'Configuration' -Value {
                return New-Object -TypeName Object |
                    Add-Member -MemberType ScriptProperty -Name 'DatabaseMailEnabled' -Value {
                    return New-Object -TypeName Object |
                        Add-Member -MemberType NoteProperty -Name 'RunValue' -Value $mockDynamicDatabaseMailEnabledRunValue -PassThru -Force
                } -PassThru -Force
            } -PassThru |
                Add-Member -MemberType ScriptProperty -Name 'Mail' -Value {
                return New-Object -TypeName Object |
                    Add-Member -MemberType ScriptProperty -Name 'Accounts' -Value {
                    # This executes the variable that contains the mock
                    return @( & $mailAccountObject )
                } -PassThru |
                    Add-Member -MemberType ScriptProperty -Name 'ConfigurationValues' -Value {
                    return @{
                        'LoggingLevel' = New-Object -TypeName Object |
                            Add-Member -MemberType NoteProperty -Name 'Value' -Value $mockDynamicLoggingLevelValue -PassThru |
                            Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                                InModuleScope -ScriptBlock {
                                    $script:LoggingLevelAlterMethodCallCount += 1
                                }
                        } -PassThru -Force
                    }
                } -PassThru |
                    Add-Member -MemberType ScriptProperty -Name 'Profiles' -Value {
                    # This executes the variable that contains the mock
                    return @( & $mailProfileObject )
                } -PassThru -Force
            } -PassThru |
                Add-Member -MemberType ScriptProperty -Name 'JobServer' -Value {
                return New-Object -TypeName Object |
                    Add-Member -MemberType NoteProperty -Name 'AgentMailType' -Value $mockDynamicAgentMailType -PassThru |
                    Add-Member -MemberType NoteProperty -Name 'DatabaseMailProfile' -Value $mockDynamicDatabaseMailProfile -PassThru |
                    Add-Member -MemberType ScriptMethod -Name 'Alter' -Value {
                        InModuleScope -ScriptBlock {
                            $script:JobServerAlterMethodCallCount += 1
                        }
                } -PassThru -Force
            } -PassThru -Force
        }

        $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailEnabledConfigValue
        $mockDynamicLoggingLevelValue = $mockLoggingLevelNormalValue
        $mockDynamicDescription = $mockDescription
        $mockDynamicAgentMailType = $mockAgentMailTypeDatabaseMail
        $mockDynamicDatabaseMailProfile = $mockProfileName

        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
                AccountName    = 'MyMail'
                EmailAddress   = 'NoReply@company.local'
                MailServerName = 'mail.company.local'
                ProfileName    = 'MyMailProfile'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            # Reset all method call counts before each It-block.
            $script:MailAccountCreateMethodCallCount = 0
            $script:MailServerRenameMethodCallCount = 0
            $script:MailServerAlterMethodCallCount = 0
            $script:MailAccountAlterMethodCallCount = 0
            $script:MailProfileCreateMethodCallCount = 0
            $script:MailProfileAlterMethodCallCount = 0
            $script:MailProfileAddPrincipalMethodCallCount = 0
            $script:MailProfileAddAccountMethodCallCount = 0
            $script:JobServerAlterMethodCallCount = 0
            $script:LoggingLevelAlterMethodCallCount = 0
            $script:MailProfileDropMethodCallCount = 0
            $script:MailAccountDropMethodCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the configuration should be absent' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

                $mockDynamicExpectedAccountName = $mockMissingAccountName
                $mockDynamicDatabaseMailProfile = $null
                $mockDynamicAgentMailType = $mockAgentMailTypeSqlAgentMail
            }

            AfterAll {
                $mockDynamicExpectedAccountName = $mockAccountName
                $mockDynamicDatabaseMailProfile = $mockProfileName
                $mockDynamicAgentMailType = $mockAgentMailTypeDatabaseMail
            }

            It 'Should call the correct methods without throwing' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = $mockDefaultParameters.Clone()
                    $setTargetResourceParameters.Ensure = 'Absent'
                    $setTargetResourceParameters.AccountName = 'MissingAccount'
                    $setTargetResourceParameters.ProfileName = 'MissingProfile'

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                    $script:MailAccountCreateMethodCallCount | Should-Be 0
                    $script:MailServerRenameMethodCallCount | Should-Be 0
                    $script:MailServerAlterMethodCallCount | Should-Be 0
                    $script:MailAccountAlterMethodCallCount | Should-Be 0
                    $script:MailProfileCreateMethodCallCount | Should-Be 0
                    $script:MailProfileAlterMethodCallCount | Should-Be 0
                    $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                    $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                    $script:JobServerAlterMethodCallCount | Should-Be 0
                    $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                    $script:MailProfileDropMethodCallCount | Should-Be 0
                    $script:MailAccountDropMethodCallCount | Should-Be 0
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }

        Context 'When the configuration should be present' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
            }

            It 'Should call the correct methods without throwing' {
                $inModuleScopeParameters = @{
                    MockLoggingLevel          = $mockLoggingLevelNormal
                    MockDisplayName           = $mockDisplayName
                    MockReplyToAddress        = $mockReplyToAddress
                    MockDescription           = $mockDescription
                    MockTcpPort               = $mockTcpPort
                    MockUseDefaultCredentials = $mockUseDefaultCredentials
                }

                InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                    $setTargetResourceParameters = $mockDefaultParameters.Clone()
                    $setTargetResourceParameters['DisplayName'] = $MockDisplayName
                    $setTargetResourceParameters['ReplyToAddress'] = $MockReplyToAddress
                    $setTargetResourceParameters['Description'] = $MockDescription
                    $setTargetResourceParameters['LoggingLevel'] = $MockLoggingLevel
                    $setTargetResourceParameters['TcpPort'] = $MockTcpPort
                    $setTargetResourceParameters['UseDefaultCredentials'] = $MockUseDefaultCredentials

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                    $script:MailAccountCreateMethodCallCount | Should-Be 0
                    $script:MailServerRenameMethodCallCount | Should-Be 0
                    $script:MailServerAlterMethodCallCount | Should-Be 0
                    $script:MailAccountAlterMethodCallCount | Should-Be 0
                    $script:MailProfileCreateMethodCallCount | Should-Be 0
                    $script:MailProfileAlterMethodCallCount | Should-Be 0
                    $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                    $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                    $script:JobServerAlterMethodCallCount | Should-Be 0
                    $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                    $script:MailProfileDropMethodCallCount | Should-Be 0
                    $script:MailAccountDropMethodCallCount | Should-Be 0
                }

                Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the configuration should be absent' {
            BeforeAll {
                Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
            }

            It 'Should return the state as $false' {
                InModuleScope -ScriptBlock {
                    $setTargetResourceParameters = $mockDefaultParameters.Clone()
                    $setTargetResourceParameters.Ensure = 'Absent'

                    $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                    $script:JobServerAlterMethodCallCount | Should-Be 1
                    $script:MailProfileDropMethodCallCount | Should-Be 1
                    $script:MailAccountDropMethodCallCount | Should-Be 1
                }
            }
        }

        Context 'When the configuration should be present' {
            Context 'When Database Mail XPs is enabled but fails evaluation' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

                    $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailDisabledConfigValue
                }

                AfterAll {
                    $mockDynamicDatabaseMailEnabledRunValue = $mockDatabaseMailEnabledConfigValue
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        $null = {
                            $mockErrorRecord = Get-InvalidOperationRecord -Message $script:localizedData.DatabaseMailDisabled

                            $setTargetResourceParameters = $mockDefaultParameters.Clone()

                            Set-TargetResource @setTargetResourceParameters
                        } | Should-Throw $mockErrorRecord.Exception.Message
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When account name and profile name is missing' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable

                    Mock -CommandName New-Object -MockWith $mockNewObject_MailAccount -ParameterFilter {
                        $TypeName -eq 'Microsoft.SqlServer.Management.SMO.Mail.MailAccount'
                    } -Verifiable

                    Mock -CommandName New-Object -MockWith $mockNewObject_MailProfile -ParameterFilter {
                        $TypeName -eq 'Microsoft.SqlServer.Management.SMO.Mail.MailProfile'
                    } -Verifiable
                }

                It 'Should call the correct methods without throwing' {
                    InModuleScope -ScriptBlock {
                        $setTargetResourceParameters = $mockDefaultParameters.Clone()
                        $setTargetResourceParameters['AccountName'] = 'MissingAccount'
                        $setTargetResourceParameters['ProfileName'] = 'MissingProfile'
                        # Also passing TcpPort when passing in MailServerName to add to code coverage
                        $setTargetResourceParameters['TcpPort'] = 2525
                        $setTargetResourceParameters['UseDefaultCredentials'] = $true

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:MailAccountCreateMethodCallCount | Should-Be 1
                        $script:MailServerRenameMethodCallCount | Should-Be 1
                        $script:MailServerAlterMethodCallCount | Should-Be 1
                        $script:MailAccountAlterMethodCallCount | Should-Be 0
                        $script:MailProfileCreateMethodCallCount | Should-Be 1
                        $script:MailProfileAlterMethodCallCount | Should-Be 1
                        $script:MailProfileAddPrincipalMethodCallCount | Should-Be 1
                        $script:MailProfileAddAccountMethodCallCount | Should-Be 1
                        $script:JobServerAlterMethodCallCount | Should-Be 1
                        $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When properties are not in desired state' {
                BeforeDiscovery {
                    $testCase = @(
                        @{
                            Property      = 'EmailAddress'
                            PropertyValue = 'wrong@email.address'
                        }
                        @{
                            Property      = 'MailServerName'
                            PropertyValue = 'smtp.contoso.com'
                        }
                        @{
                            Property      = 'DisplayName'
                            PropertyValue = 'New display name'
                        }
                        @{
                            Property      = 'ReplyToAddress'
                            PropertyValue = 'new-reply@email.address'
                        }
                        @{
                            Property      = 'Description'
                            PropertyValue = 'New description'
                        }
                        @{
                            Property      = 'LoggingLevel'
                            PropertyValue = 'Extended'
                        }
                        @{
                            Property      = 'LoggingLevel'
                            PropertyValue = 'Verbose'
                        }
                        @{
                            Property      = 'TcpPort'
                            PropertyValue = '2525'
                        }
                        @{
                            Property      = 'UseDefaultCredentials'
                            PropertyValue = $true
                        }
                    )
                }

                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL -Verifiable
                }

                It 'Should call the correct methods when <Property> should be changed to the value ''<PropertyValue>''' -ForEach $testCase {
                    $inModuleScopeParameters = @{
                        Property      = $Property
                        PropertyValue = $PropertyValue
                    }

                    InModuleScope -Parameters $inModuleScopeParameters -ScriptBlock {
                        $setTargetResourceParameters = $mockDefaultParameters.Clone()

                        $setTargetResourceParameters.$Property = $PropertyValue

                        $null = Set-TargetResource @setTargetResourceParameters -ErrorAction 'Stop'

                        $script:MailAccountCreateMethodCallCount | Should-Be 0

                        if ($Property -eq 'MailServerName')
                        {
                            $script:MailServerRenameMethodCallCount | Should-Be 1
                            $script:MailServerAlterMethodCallCount | Should-Be 1
                            $script:MailAccountAlterMethodCallCount | Should-Be 0
                            $script:MailProfileCreateMethodCallCount | Should-Be 0
                            $script:MailProfileAlterMethodCallCount | Should-Be 0
                            $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                            $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                            $script:JobServerAlterMethodCallCount | Should-Be 0
                            $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                        }
                        elseif ($Property -eq 'TcpPort')
                        {
                            $script:MailServerRenameMethodCallCount | Should-Be 0
                            $script:MailServerAlterMethodCallCount | Should-Be 1
                            $script:MailAccountAlterMethodCallCount | Should-Be 0
                            $script:MailProfileCreateMethodCallCount | Should-Be 0
                            $script:MailProfileAlterMethodCallCount | Should-Be 0
                            $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                            $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                            $script:JobServerAlterMethodCallCount | Should-Be 0
                            $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                        }
                        elseif ($Property -eq 'UseDefaultCredentials')
                        {
                            $script:MailServerRenameMethodCallCount | Should-Be 0
                            $script:MailServerAlterMethodCallCount | Should-Be 1
                            $script:MailAccountAlterMethodCallCount | Should-Be 0
                            $script:MailProfileCreateMethodCallCount | Should-Be 0
                            $script:MailProfileAlterMethodCallCount | Should-Be 0
                            $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                            $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                            $script:JobServerAlterMethodCallCount | Should-Be 0
                            $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                        }
                        elseif ($Property -eq 'LoggingLevel')
                        {
                            $script:MailServerRenameMethodCallCount | Should-Be 0
                            $script:MailServerAlterMethodCallCount | Should-Be 0
                            $script:MailAccountAlterMethodCallCount | Should-Be 0
                            $script:MailProfileCreateMethodCallCount | Should-Be 0
                            $script:MailProfileAlterMethodCallCount | Should-Be 0
                            $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                            $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                            $script:JobServerAlterMethodCallCount | Should-Be 0
                            $script:LoggingLevelAlterMethodCallCount | Should-Be 1
                        }
                        else
                        {
                            $script:MailServerRenameMethodCallCount | Should-Be 0
                            $script:MailServerAlterMethodCallCount | Should-Be 0
                            $script:MailAccountAlterMethodCallCount | Should-Be 1
                            $script:MailProfileCreateMethodCallCount | Should-Be 0
                            $script:MailProfileAlterMethodCallCount | Should-Be 0
                            $script:MailProfileAddPrincipalMethodCallCount | Should-Be 0
                            $script:MailProfileAddAccountMethodCallCount | Should-Be 0
                            $script:JobServerAlterMethodCallCount | Should-Be 0
                            $script:LoggingLevelAlterMethodCallCount | Should-Be 0
                        }
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }
        }
    }
}
