<#
    .SYNOPSIS
        Unit test for DSC_SqlLogin DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
# Suppressing this rule because tests are mocking passwords in clear text.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlLogin'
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

Describe 'DSC_SqlLogin command metadata' {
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
                MockParameterName  = 'LoginType'
                MockExpectedValues = @(
                    'WindowsUser'
                    'WindowsGroup'
                    'SqlLogin'
                    'Certificate'
                    'AsymmetricKey'
                    'ExternalUser'
                    'ExternalGroup'
                )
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
                MockParameterName  = 'LoginType'
                MockExpectedValues = @(
                    'WindowsUser'
                    'WindowsGroup'
                    'SqlLogin'
                    'Certificate'
                    'AsymmetricKey'
                    'ExternalUser'
                    'ExternalGroup'
                )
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

    Context 'When checking Update-SQLServerLogin metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Update-SQLServerLogin').ParameterSets.Count | Should-Be 1
            }
        }
    }

    Context 'When checking New-SQLServerLogin metadata' {
        It 'Should have exactly two parameter sets' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'New-SQLServerLogin').ParameterSets.Count | Should-Be 2
            }
        }
    }

    Context 'When checking Remove-SQLServerLogin metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Remove-SQLServerLogin').ParameterSets.Count | Should-Be 1
            }
        }
    }

    Context 'When checking Set-SQLServerLoginPassword metadata' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-SQLServerLoginPassword').ParameterSets.Count | Should-Be 1
            }
        }
    }
}

Describe 'SqlLogin\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the login should be present' {
            Context 'When login is of type <MockLoginType>' -ForEach @(
                @{
                    MockLoginType = 'WindowsUser'
                    MockLoginName = 'Windows\User1'
                }
                @{
                    MockLoginType = 'SqlLogin'
                    MockLoginName = 'SqlLogin1'
                }
                @{
                    MockLoginType = 'WindowsGroup'
                    MockLoginName = 'Windows\Group1'
                }
            ) {
                BeforeEach {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                $mockLoginObject = New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value $MockLoginName -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'LoginType' -Value $MockLoginType -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'DefaultDatabase' -Value 'master' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'Language' -Value 'us_english' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'Sid' -Value ([byte[]] -split ('B76150A66B38F64FAE9470091789AA66' -replace '..', '0x$& ')) -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'IsDisabled' -Value $true -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'MustChangePassword' -Value $true -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'PasswordExpirationEnabled' -Value $true -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'PasswordPolicyEnforced' -Value $true -PassThru -Force

                                return @{
                                    $MockLoginName = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockGetTargetResourceParameters.Name = $MockLoginName

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Present'
                        $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.LoginType | Should-Be $MockLoginType
                        $result.Disabled | Should-BeTrue
                        $result.DefaultDatabase | Should-Be 'master'
                        $result.Language | Should-Be 'us_english'
                        [System.BitConverter]::ToString($result.Sid) | Should-Be 'B7-61-50-A6-6B-38-F6-4F-AE-94-70-09-17-89-AA-66'

                        if ($MockLoginType -eq 'SqlLogin')
                        {
                            $result.LoginMustChangePassword | Should-BeTrue
                            $result.LoginPasswordExpirationEnabled | Should-BeTrue
                            $result.LoginPasswordPolicyEnforced | Should-BeTrue
                        }
                        else
                        {
                            <#
                                This is a bug in the code, these should always be returned
                                in the hashtable. This is put here so the tests wil be fixed
                                when the code is fixed.
                            #>
                            $result | Should-NotContainCollection 'LoginMustChangePassword'
                            $result | Should-NotContainCollection 'LoginPasswordExpirationEnabled'
                            $result | Should-NotContainCollection 'LoginPasswordPolicyEnforced'
                        }
                    }
                }
            }
        }

        Context 'When the login should be absent' {
            Context 'When login is of type <MockLoginType>' -ForEach @(
                @{
                    MockLoginType = 'WindowsUser'
                    MockLoginName = 'Windows\MissingUser'
                }
                @{
                    MockLoginType = 'SqlLogin'
                    MockLoginName = 'MissingSqlLogin'
                }
                @{
                    MockLoginType = 'WindowsGroup'
                    MockLoginName = 'Windows\MissingGroup'
                }
            ) {
                BeforeAll {
                    $mockConnectSQL = {
                        <#
                            Mock at least one login exist, the tests should not return
                            this. If just an empty array was mocked we wouldn't know
                            if the evaluation works that looks up the correct (in this
                            case, the missing) login name.
                        #>
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                $mockLoginObject = New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value 'Login1' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'LoginType' -Value 'SqlLogin' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'DefaultDatabase' -Value 'master' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'Language' -Value 'us_english' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'Sid' -Value ([byte[]] -split ('B76150A66B38F64FAE9470091789AA66' -replace '..', '0x$& ')) -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'IsDisabled' -Value $true -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'MustChangePassword' -Value $true -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'PasswordExpirationEnabled' -Value $true -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'PasswordPolicyEnforced' -Value $true -PassThru -Force

                                return @{
                                    'Login1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockGetTargetResourceParameters.Name = $MockLoginName

                        $result = Get-TargetResource @mockGetTargetResourceParameters

                        $result.Ensure | Should-Be 'Absent'
                        $result.ServerName | Should-Be $mockGetTargetResourceParameters.ServerName
                        $result.InstanceName | Should-Be $mockGetTargetResourceParameters.InstanceName
                        $result.Name | Should-Be $mockGetTargetResourceParameters.Name
                        $result.LoginType | Should-BeFalsy
                        $result.Disabled | Should-BeNull
                        $result.DefaultDatabase | Should-BeFalsy
                        $result.Language | Should-BeFalsy
                        $result.Sid | Should-BeFalsy

                        if ($MockLoginType -eq 'SqlLogin')
                        {
                            $result.LoginMustChangePassword | Should-BeNull
                            $result.LoginPasswordExpirationEnabled | Should-BeNull
                            $result.LoginPasswordPolicyEnforced | Should-BeNull
                        }
                        else
                        {
                            <#
                                This is a bug in the code, these should always be returned
                                in the hashtable. This is put here so the tests wil be fixed
                                when the code is fixed.
                            #>
                            $result | Should-NotContainCollection 'LoginMustChangePassword'
                            $result | Should-NotContainCollection 'LoginPasswordExpirationEnabled'
                            $result | Should-NotContainCollection 'LoginPasswordPolicyEnforced'
                        }
                    }
                }
            }
        }
    }
}

Describe 'SqlLogin\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the login should be present' {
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

                    $mockTestTargetResourceParameters.Name = 'Windows\Login1'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the login should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Ensure = 'Absent'
                    $mockTestTargetResourceParameters.Name = 'Windows\Login1'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeTrue
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When evaluating the login credentials for a SQL login' {
            Context 'When connection is successful for a SQL login''s credentials' {
                BeforeAll {
                    Mock -CommandName Connect-SQL
                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockTestTargetResourceParameters.Name, $mockPassword)

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                        [string]::IsNullOrEmpty($DatabaseName)
                    } -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to True for a SQL login (and the account is disabled)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockAccountDisabledException = New-Object -TypeName 'System.Exception' -ArgumentList 'Account disabled'
                        $mockAccountDisabledException | Add-Member -Name 'Number' -Value 18470 -MemberType 'NoteProperty'

                        throw $mockAccountDisabledException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $true
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $true
                        $mockTestTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockTestTargetResourceParameters.Name, $mockPassword)

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeTrue
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is not passed for a SQL login (and the account is disabled)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockAccountDisabledException = [System.Exception]::new('Account disabled')
                        $mockAccountDisabledException | Add-Member -Name 'Number' -Value 18470 -MemberType 'NoteProperty'

                        throw $mockAccountDisabledException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $true
                        }
                    }
                }

                It 'Should return $true' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        Set-StrictMode -Version 1.0
                        $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                        $mockResult | Should-BeTrue
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the login should be present' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Absent'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters.Name = 'Windows\Login1'

                    Set-StrictMode -Version 1.0
                    $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                    $mockResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the login should be absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    $mockTestTargetResourceParameters.Ensure = 'Absent'
                    $mockTestTargetResourceParameters.Name = 'Windows\Login1'

                    Set-StrictMode -Version 1.0
                    $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                    $mockResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the property <MockPropertyName> is set to <MockPropertyValue> and is not in desired state' -ForEach @(
            @{
                MockPropertyName = 'LoginType'
                MockPropertyValue = 'WindowsGroup'
            }
            @{
                MockPropertyName = 'Disabled'
                MockPropertyValue = $true
            }
            @{
                MockPropertyName = 'Disabled'
                MockPropertyValue = $false
            }
            @{
                MockPropertyName = 'DefaultDatabase'
                MockPropertyValue = 'database1'
            }
            @{
                MockPropertyName = 'Language'
                MockPropertyValue = 'Français'
            }
        ) {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        DefaultDatabase = 'master'
                        Language = 'us_english'
                        <#
                            Switch the value of the property to the opposite of what
                            will be specified in the call to Test-TargetResource.
                            The value will only be used when the property Disabled
                            is passed to Test-TargetResource.
                        #>
                        Disabled = -not $MockPropertyValue
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $mockTestTargetResourceParameters.Name = 'Login1'
                    $mockTestTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                    Set-StrictMode -Version 1.0
                    $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                    $mockResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When the property <MockPropertyName> is set to <MockPropertyValue> for a SQL login is not in desired state' -ForEach @(
            @{
                MockPropertyName = 'LoginPasswordExpirationEnabled'
                MockPropertyValue = $true
            }
            @{
                MockPropertyName = 'LoginPasswordPolicyEnforced'
                MockPropertyValue = $true
            }
            @{
                MockPropertyName = 'LoginPasswordExpirationEnabled'
                MockPropertyValue = $false
            }
            @{
                MockPropertyName = 'LoginPasswordPolicyEnforced'
                MockPropertyValue = $false
            }
        ) {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        Ensure = 'Present'
                        <#
                            Switch the value of the property to the opposite of what
                            will be specified in the call to Test-TargetResource.
                        #>
                        LoginPasswordPolicyEnforced = -not $MockPropertyValue
                        LoginPasswordExpirationEnabled = -not $MockPropertyValue
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -Parameters $_ -ScriptBlock {
                    $mockTestTargetResourceParameters.Name = 'Login1'
                    $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                    $mockTestTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                    Set-StrictMode -Version 1.0
                    $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                    $mockResult | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When evaluating the login credentials for a SQL login' {
            Context 'When the parameter Disabled is set to True for a SQL login (if login fails the login credentials are not in desired state)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        if ($LoginType -ne 'SqlLogin')
                        {
                            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'Login1')
                            $mockLogin.IsDisabled = $true
                            $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
                            $mockLogin | Add-Member -NotePropertyName HasAccess -NotePropertyValue $true
                            $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $false
                            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
                            $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value { return }
                            $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value { return 0 }
                            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                            $mockServer.Logins = @{ Login1 = $mockLogin }
                            $mockServer.ConnectionContext = $mockConnection

                            return $mockServer
                        }

                        $mockLoginFailedException = New-Object System.Exception 'Login failed'
                        $mockLoginFailedException | Add-Member -Name 'Number' -Value 18456 -MemberType NoteProperty

                        throw $mockLoginFailedException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $true
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $true
                        $mockTestTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockTestTargetResourceParameters.Name, $mockPassword)

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to False for a SQL login (if login fails the login credentials are not in desired state)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        if ($LoginType -ne 'SqlLogin')
                        {
                            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'Login1')
                            $mockLogin.IsDisabled = $false
                            $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
                            $mockLogin | Add-Member -NotePropertyName HasAccess -NotePropertyValue $true
                            $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $false
                            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
                            $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value { return }
                            $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value { return [System.Int32] ($args[0] -notmatch 'IsIntegratedSecurityOnly') }
                            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                            $mockServer.Logins = @{ Login1 = $mockLogin }
                            $mockServer.ConnectionContext = $mockConnection

                            return $mockServer
                        }

                        $mockLoginFailedException = New-Object System.Exception 'Login failed'
                        $mockLoginFailedException | Add-Member -Name 'Number' -Value 18456 -MemberType NoteProperty

                        throw $mockLoginFailedException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $false
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockTestTargetResourceParameters.Name, $mockPassword)

                        $result = Test-TargetResource @mockTestTargetResourceParameters

                        $result | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to True for a SQL login (and an unexpected exception is thrown)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockException = [System.Exception]::new('Something went wrong')
                        $mockException | Add-Member -Name 'Number' -Value 1 -MemberType NoteProperty

                        throw $mockException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $true
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $true
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.PasswordValidationError

                        Set-StrictMode -Version 1.0
                        $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $mockErrorMessage + '*')
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to False for a SQL login (and the password must be changed)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockLoginFailedException = [System.Exception]::new('Login failed. The password of the account must be changed')
                        $mockLoginFailedException | Add-Member -Name 'Number' -Value 18488 -MemberType NoteProperty

                        throw $mockLoginFailedException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $false
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $false
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        Set-StrictMode -Version 1.0
                        $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                        $mockResult | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to False for a SQL login (and the password has expired)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockLoginFailedException = [System.Exception]::new('Login failed. The password of the account has expired')
                        $mockLoginFailedException | Add-Member -Name 'Number' -Value 18487 -MemberType NoteProperty

                        throw $mockLoginFailedException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $false
                        }
                    }
                }

                It 'Should return $false' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $false
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        Set-StrictMode -Version 1.0
                        $mockResult = Test-TargetResource @mockTestTargetResourceParameters

                        $mockResult | Should-BeFalse
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to True for a SQL login (and the password must be changed)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockLoginFailedException = [System.Exception]::new('Login failed. The password of the account must be changed')
                        $mockLoginFailedException | Add-Member -Name 'Number' -Value 18488 -MemberType NoteProperty

                        throw $mockLoginFailedException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $true
                        }
                    }
                }

                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $true
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.PasswordValidationError

                        Set-StrictMode -Version 1.0
                        $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $mockErrorMessage + '*')
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to True for a SQL login (and the password has expired)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockLoginFailedException = [System.Exception]::new('Login failed. The password of the account has expired')
                        $mockLoginFailedException | Add-Member -Name 'Number' -Value 18487 -MemberType NoteProperty

                        throw $mockLoginFailedException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $true
                        }
                    }
                }

                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $true
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.PasswordValidationError

                        Set-StrictMode -Version 1.0
                        $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $mockErrorMessage + '*')
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to False for a SQL login (and the database cannot be opened)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        $mockException = [System.Exception]::new('The target database is in an availability group and is not accessible for queries')
                        $mockException | Add-Member -Name 'Number' -Value 976 -MemberType NoteProperty

                        throw $mockException
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $false
                        }
                    }
                }

                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $false
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.PasswordValidationError

                        Set-StrictMode -Version 1.0
                        $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $mockErrorMessage + '*')
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }

            Context 'When the parameter Disabled is set to False for a SQL login (and the connection fails without an error number)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
                        throw [System.ArgumentException]::new('Use of key ''Failover Partner'' requires the key ''Initial Catalog'' to be present.')
                    }

                    Mock -CommandName Get-TargetResource -MockWith {
                        return @{
                            Ensure    = 'Present'
                            LoginType = 'SqlLogin'
                            Disabled  = $false
                        }
                    }
                }

                It 'Should throw the correct error' {
                    InModuleScope -ScriptBlock {
                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $false
                        $mockTestTargetResourceParameters.LoginCredential = [System.Management.Automation.PSCredential]::new($mockTestTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.PasswordValidationError

                        Set-StrictMode -Version 1.0
                        $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $mockErrorMessage + '*')
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
        }
    }

    BeforeDiscovery {
        $mockLoginFailureCases = foreach ($mockNumber in @(976, 4060, 4064, 18486, 17892, 50000))
        {
            foreach ($mockOrder in @(@(18456, $mockNumber), @($mockNumber, 18456)))
            {
                @{
                    MockFirst  = $mockOrder[0]
                    MockSecond = $mockOrder[1]
                    MockRetry  = $mockNumber -in @(976, 4060, 4064)
                }
            }
        }
    }

    Context 'When SQL Server reports <MockFirst> and <MockSecond>' -ForEach $mockLoginFailureCases {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    Ensure    = 'Present'
                    LoginType = 'SqlLogin'
                }
            }

            Mock -CommandName Update-SQLServerLogin
            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
                    $mockLogin.LoginType = 'SqlLogin'
                    $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
                    $mockLogin | Add-Member -NotePropertyName HasAccess -NotePropertyValue $true
                    $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $false
                    $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServer.Logins = @{ SqlLogin1 = $mockLogin }

                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue $mockFirst
                $mockFailure | Add-Member -NotePropertyName Errors -NotePropertyValue @(
                    @{ Number = $mockFirst }
                    @{ Number = $mockSecond }
                )
                throw [System.InvalidOperationException]::new('Connection failed', $mockFailure)
            }
        }

        It 'Should stop without changing policy or resetting the password' {
            InModuleScope -ScriptBlock {
                $mockParameters = @{
                    Name            = 'SqlLogin1'
                    LoginType       = 'SqlLogin'
                    InstanceName    = 'MSSQLSERVER'
                    ServerName      = 'localhost'
                    LoginCredential = [PSCredential]::new('SqlLogin1', [securestring]::new())
                }

                Set-StrictMode -Version 1.0
                $null = { Test-TargetResource @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordValidationError + '*Login failed*')
            }

            Should-NotInvoke -CommandName Update-SQLServerLogin

            if ($mockRetry)
            {
                Should-Invoke -CommandName Connect-SQL -ParameterFilter { $DatabaseName -eq 'master' } -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-Invoke -CommandName Connect-SQL -Exactly -Times 1 -Scope It
            }
        }
    }

    BeforeDiscovery {
        $mockAccessCases = @(
            @{
                MockAccess   = 0
                MockSuppress = $false
                MockWarn     = $false
            }
            @{
                MockAccess   = 0
                MockSuppress = $true
                MockWarn     = $false
            }
            @{
                MockAccess   = 2
                MockSuppress = $false
                MockWarn     = $false
            }
            @{
                MockAccess   = 2
                MockSuppress = $true
                MockWarn     = $false
            }
            @{
                MockAccess   = 3
                MockSuppress = $false
                MockWarn     = $false
            }
            @{
                MockAccess   = 3
                MockSuppress = $true
                MockWarn     = $false
            }
            @{
                MockAccess   = 1
                MockSuppress = $false
                MockWarn     = $false
            }
            @{
                MockAccess   = -1
                MockSuppress = $false
                MockWarn     = $true
            }
            @{
                MockAccess   = -1
                MockSuppress = $true
                MockWarn     = $false
            }
        )
    }

    Context 'When effective access is <MockAccess> and warning suppression is <MockSuppress>' -ForEach $mockAccessCases {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    Ensure    = 'Present'
                    LoginType = 'SqlLogin'
                }
            }

            Mock -CommandName Write-Warning
            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
                    $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
                    $mockLogin | Add-Member -NotePropertyName HasAccess -NotePropertyValue $false
                    $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $false
                    $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
                    $mockConnection | Add-Member -NotePropertyName Access -NotePropertyValue $mockAccess
                    $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value { return }
                    $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                        if ($args[0] -match 'IsIntegratedSecurityOnly')
                        {
                            return 0
                        }

                        return $this.Access
                    }

                    $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
                    $mockServer.ConnectionContext = $mockConnection

                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue 18456
                throw $mockFailure
            }
        }

        It 'Should stop only for confirmed missing permission and warn only for uncertain access by default' {
            $mockParameters = @{
                Name            = 'SqlLogin1'
                LoginType       = 'SqlLogin'
                InstanceName    = 'MSSQLSERVER'
                ServerName      = 'localhost'
                LoginCredential = [PSCredential]::new('SqlLogin1', [securestring]::new())
            }

            if ($mockSuppress)
            {
                $mockParameters.SuppressPasswordResetWarning = $true
            }

            InModuleScope -Parameters @{
                mockAccess     = $mockAccess
                mockParameters = $mockParameters
            } -ScriptBlock {
                Set-StrictMode -Version 1.0

                if ($mockAccess -eq 0)
                {
                    $null = { Test-TargetResource @mockParameters } |
                        Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.ConnectSql_Denied + '*')
                }
                elseif ($mockAccess -eq 2)
                {
                    $null = { Test-TargetResource @mockParameters } |
                        Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.ConnectEndpoint_Denied)
                }
                elseif ($mockAccess -eq 3)
                {
                    $null = { Test-TargetResource @mockParameters } |
                        Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.ConnectEndpoint_NotVisible)
                }
                else
                {
                    $mockResult = Test-TargetResource @mockParameters

                    $mockResult | Should-BeFalse
                }
            }

            if ($mockWarn)
            {
                Should-Invoke -CommandName Write-Warning -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-NotInvoke -CommandName Write-Warning
            }
        }
    }

    Context 'When the sign-in fails with error 18456 and the access is checked' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    Ensure    = 'Present'
                    LoginType = 'SqlLogin'
                }
            }

            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue 18456
                throw $mockFailure
            }
        }

        BeforeEach {
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
            $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
            $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $false
            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
            $mockConnection | Add-Member -NotePropertyName Query -NotePropertyValue $null
            $mockConnection | Add-Member -NotePropertyName Disconnects -NotePropertyValue 0
            $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value { $this.Disconnects++ }
            $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                param ($Query)

                if ($Query -match 'IsIntegratedSecurityOnly')
                {
                    return 0
                }

                $this.Query = $Query

                return 1
            }

            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
            $mockServer.ConnectionContext = $mockConnection

            $mockParameters = @{
                Name            = 'SqlLogin1'
                LoginType       = 'SqlLogin'
                InstanceName    = 'MSSQLSERVER'
                ServerName      = 'localhost'
                LoginCredential = [PSCredential]::new('SqlLogin1', [securestring]::new())
            }
        }

        It 'Should check access in master and not in the default database of the account' {
            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-TargetResource @mockParameters

                $mockResult | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                $LoginType -ne 'SqlLogin'
            } -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                $LoginType -ne 'SqlLogin' -and $DatabaseName -eq 'master'
            } -Exactly -Times 1 -Scope It
        }

        It 'Should treat only error 15406 as unknown access' {
            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-TargetResource @mockParameters

                $mockResult | Should-BeFalse
            }

            $mockCatch = [regex]::Match($mockConnection.Query, '(?s)BEGIN CATCH(.*)END CATCH').Groups[1].Value.Trim()

            $mockCatch | Should-BeString 'IF ERROR_NUMBER() <> 15406 THROW;'
        }

        It 'Should read the endpoint of its own connection before it impersonates the login' {
            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-TargetResource @mockParameters

                $mockResult | Should-BeFalse
            }

            $mockLookup, $mockImpersonation = $mockConnection.Query -split 'EXECUTE AS LOGIN', 2

            $mockLookup | Should-MatchString 'SELECT @endpoint = QUOTENAME\(e\.name\)'
            $mockLookup | Should-MatchString 'e\.endpoint_id = s\.endpoint_id'
            $mockLookup | Should-MatchString 's\.session_id = @@SPID'
            $mockImpersonation | Should-MatchString "HAS_PERMS_BY_NAME\(@endpoint, 'ENDPOINT', 'CONNECT'\) WHEN 1 THEN 1 WHEN 0 THEN 2 END"
            $mockImpersonation | Should-MatchString 'WHEN @endpoint IS NULL THEN 3'
        }

        It 'Should check access in a session of its own and close it' {
            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-TargetResource @mockParameters

                $mockResult | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                $LoginType -ne 'SqlLogin' -and $NonPooled
            } -Exactly -Times 1 -Scope It
            $mockConnection.Disconnects | Should-Be 1
        }

        It 'Should stop with a clear error if the login cannot be read' {
            $mockServer | Add-Member -MemberType ScriptProperty -Name Logins -Force -Value {
                throw [System.TimeoutException]::new('The query timed out')
            }

            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                $mockExpectedMessage = $script:localizedData.PasswordValidationError

                Set-StrictMode -Version 1.0
                $null = { Test-TargetResource @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockExpectedMessage*"
            }

            $mockConnection.Disconnects | Should-Be 1
        }

        It 'Should stop if the connection of the access check cannot close' {
            $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value {
                throw [System.TimeoutException]::new('private details')
            }

            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                $mockExpectedMessage = $script:localizedData.ConnectSql_DisconnectFailed -f 'TimeoutException'

                Set-StrictMode -Version 1.0
                $null = { Test-TargetResource @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockExpectedMessage"
            }
        }

        It 'Should report the access failure and the connection that cannot close' {
            $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                if ($args[0] -match 'IsIntegratedSecurityOnly')
                {
                    return 0
                }

                return 2
            }

            $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value {
                throw [System.TimeoutException]::new('private details')
            }

            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                $mockDenied = $script:localizedData.ConnectEndpoint_Denied
                $mockDisconnectFailed = $script:localizedData.ConnectSql_DisconnectFailed -f 'TimeoutException'

                Set-StrictMode -Version 1.0
                $mockErrorRecord = { Test-TargetResource @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockDenied"

                $mockErrorRecord.FullyQualifiedErrorId | Should-BeLikeString 'TSLC0014*'
                $mockErrorRecord.TargetObject | Should-Be 'SqlLogin1'
                $mockErrorRecord.ErrorDetails.Message | Should-BeLikeString "*: $mockDenied $mockDisconnectFailed"
            }
        }

        It 'Should not use the connection pool to sign in as the login' {
            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-TargetResource @mockParameters

                $mockResult | Should-BeFalse
            }

            Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                $LoginType -eq 'SqlLogin' -and $NonPooled
            } -Exactly -Times 1 -Scope It
        }
    }

    BeforeDiscovery {
        $mockDirectDenyCases = @(
            @{
                MockRole     = 'public'
                MockSuppress = $false
                MockDenied   = $true
                MockWarn     = $false
            }
            @{
                MockRole     = 'public'
                MockSuppress = $true
                MockDenied   = $true
                MockWarn     = $false
            }
            @{
                MockRole     = 'sysadmin'
                MockSuppress = $false
                MockDenied   = $false
                MockWarn     = $true
            }
            @{
                MockRole     = 'sysadmin'
                MockSuppress = $true
                MockDenied   = $false
                MockWarn     = $false
            }
        )
    }

    Context 'When the account cannot impersonate a denied member of <MockRole> and warning suppression is <MockSuppress>' -ForEach $mockDirectDenyCases {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    Ensure    = 'Present'
                    LoginType = 'SqlLogin'
                }
            }

            Mock -CommandName Write-Warning
            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
                    $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
                    $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $true
                    $mockLogin | Add-Member -NotePropertyName MockRole -NotePropertyValue $mockRole
                    $mockLogin | Add-Member -MemberType ScriptMethod -Name ListMembers -Force -Value { return $this.MockRole }
                    $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
                    $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value { return }
                    $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                        if ($args[0] -match 'IsIntegratedSecurityOnly')
                        {
                            return 0
                        }

                        return -1
                    }

                    $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                    $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
                    $mockServer.ConnectionContext = $mockConnection

                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue 18456
                throw $mockFailure
            }
        }

        It 'Should stop only for a login outside sysadmin' {
            $mockParameters = @{
                Name                         = 'SqlLogin1'
                LoginType                    = 'SqlLogin'
                InstanceName                 = 'MSSQLSERVER'
                ServerName                   = 'localhost'
                LoginCredential              = [PSCredential]::new('SqlLogin1', [securestring]::new())
                SuppressPasswordResetWarning = $mockSuppress
            }

            InModuleScope -Parameters @{
                mockDenied     = $mockDenied
                mockParameters = $mockParameters
            } -ScriptBlock {
                Set-StrictMode -Version 1.0

                if ($mockDenied)
                {
                    $null = { Test-TargetResource @mockParameters } |
                        Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.ConnectSql_Denied)
                }
                else
                {
                    $mockResult = Test-TargetResource @mockParameters

                    $mockResult | Should-BeFalse
                }
            }

            if ($mockWarn)
            {
                Should-Invoke -CommandName Write-Warning -Exactly -Times 1 -Scope It
            }
            else
            {
                Should-NotInvoke -CommandName Write-Warning
            }
        }
    }

    BeforeDiscovery {
        $mockCheckFailureCases = foreach ($mockSuppress in @($false, $true))
        {
            @{
                MockFailure  = 'the query times out'
                MockStep     = 'Query'
                MockDetail   = 'TimeoutException'
                MockReverts  = 1
                MockSuppress = $mockSuppress
            }
            @{
                MockFailure  = 'the role lookup fails'
                MockStep     = 'Roles'
                MockDetail   = 'TimeoutException'
                MockReverts  = 1
                MockSuppress = $mockSuppress
            }
            @{
                MockFailure  = 'the server returns no result'
                MockStep     = 'Null'
                MockDetail   = 'HAS_PERMS_BY_NAME'
                MockReverts  = 0
                MockSuppress = $mockSuppress
            }
            @{
                MockFailure  = 'the query and REVERT both fail'
                MockStep     = 'Revert'
                MockDetail   = 'TimeoutException'
                MockReverts  = 1
                MockSuppress = $mockSuppress
            }
        }
    }

    Context 'When <MockFailure> for a directly denied login and warning suppression is <MockSuppress>' -ForEach $mockCheckFailureCases {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    Ensure    = 'Present'
                    LoginType = 'SqlLogin'
                }
            }

            Mock -CommandName Write-Warning
            Mock -CommandName Update-SQLServerLogin
            Mock -CommandName Set-SQLServerLoginPassword
            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue 18456
                throw $mockFailure
            }
        }

        BeforeEach {
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
            $mockLogin.LoginType = 'SqlLogin'
            $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
            $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $true
            $mockLogin | Add-Member -MemberType ScriptMethod -Name ListMembers -Force -Value {
                throw [System.TimeoutException]::new('private details')
            }

            $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
            $mockConnection | Add-Member -NotePropertyName Step -NotePropertyValue $mockStep
            $mockConnection | Add-Member -NotePropertyName Reverts -NotePropertyValue 0
            $mockConnection | Add-Member -NotePropertyName Disconnects -NotePropertyValue 0
            $mockConnection | Add-Member -MemberType ScriptMethod -Name Disconnect -Force -Value { $this.Disconnects++ }
            $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                if ($args[0] -match 'IsIntegratedSecurityOnly')
                {
                    return 0
                }

                switch ($this.Step)
                {
                    'Roles' { return -1 }
                    'Null' { return [System.DBNull]::Value }
                    default { throw [System.TimeoutException]::new('private details') }
                }
            }

            $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteNonQuery -Value {
                $this.Reverts++

                if ($this.Step -eq 'Revert')
                {
                    throw [System.InvalidOperationException]::new('private details')
                }
            }

            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
            $mockServer.ConnectionContext = $mockConnection

            $mockParameters = @{
                Name                         = 'SqlLogin1'
                LoginType                    = 'SqlLogin'
                InstanceName                 = 'MSSQLSERVER'
                ServerName                   = 'localhost'
                LoginCredential              = [PSCredential]::new('SqlLogin1', [securestring]::new())
                SuppressPasswordResetWarning = $mockSuppress
            }
        }

        It 'Should stop without driver details, restore the connection and give no warning' {
            InModuleScope -Parameters @{
                mockStep       = $mockStep
                mockDetail     = $mockDetail
                mockParameters = $mockParameters
            } -ScriptBlock {
                $mockExpectedMessage = if ($mockStep -eq 'Revert')
                {
                    $script:localizedData.ConnectSql_CheckAndRevertFailed -f $mockDetail, 'InvalidOperationException'
                }
                else
                {
                    $script:localizedData.ConnectSql_CheckFailed -f $mockDetail
                }

                Set-StrictMode -Version 1.0
                $null = { Test-TargetResource @mockParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockExpectedMessage"
            }

            $mockConnection.Reverts | Should-Be $mockReverts
            $mockConnection.Disconnects | Should-Be 1
            Should-NotInvoke -CommandName Write-Warning
        }

        It 'Should not reach Set if the caller continues after errors' {
            # Pester runs each test inside try. A separate pipeline has no enclosing try.
            $mockPipeline = [System.Management.Automation.PowerShell]::Create('CurrentRunspace')

            try
            {
                $null = $mockPipeline.AddScript({
                        param ($mockModule, $mockParameters)

                        & $mockModule {
                            param ($mockParameters)

                            $ErrorActionPreference = 'Continue'

                            if (-not (Test-TargetResource @mockParameters))
                            {
                                Set-TargetResource @mockParameters
                            }

                            'The caller continued.'
                        } $mockParameters
                    }).AddArgument($script:resourceModule).AddArgument($mockParameters)

                $mockOutput = $mockPipeline.Invoke()
                $mockErrors = @($mockPipeline.Streams.Error)
            }
            finally
            {
                $mockPipeline.Dispose()
            }

            $mockOutput | Should-BeString 'The caller continued.'
            $mockErrors.Count | Should-Be 1
            Should-NotInvoke -CommandName Update-SQLServerLogin
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }
    }
}

Describe 'SqlLogin\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'MSSQLSERVER'
                ServerName   = 'localhost'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the login should be present' {
            Context 'When creating a new login of type <MockLoginType>' -ForEach @(
                @{
                    MockLoginType = 'WindowsUser'
                    MockLoginName = 'Windows\User1'
                }
                @{
                    MockLoginType = 'WindowsGroup'
                    MockLoginName = 'Windows\Group1'
                }
            ) {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = $MockLoginName
                        $mockSetTargetResourceParameters.LoginType = $MockLoginType

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq $MockLoginName
                    } -Scope It -Times 1

                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        -not $PesterBoundParameters.ContainsKey('LoginCreateOptions')
                    } -Scope It -Times 1

                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        -not $PesterBoundParameters.ContainsKey('LoginCreateOptions')
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type WindowsUser and specifying a default database' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'Windows\Login1'
                        $mockSetTargetResourceParameters.LoginType = 'WindowsUser'
                        $mockSetTargetResourceParameters.DefaultDatabase = 'NewDatabase'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'Windows\Login1' -and $Login.DefaultDatabase -eq 'NewDatabase'
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type WindowsUser and specifying a language' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                    Mock -CommandName Update-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'Windows\Login1'
                        $mockSetTargetResourceParameters.LoginType = 'WindowsUser'
                        $mockSetTargetResourceParameters.Language = 'Français'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'Windows\Login1' } -Scope It -Times 1
                    Should-Invoke -CommandName Update-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'Windows\Login1' -and $Login.Language -eq 'Français'
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type WindowsUser and specifying that it should be disabled' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

                    $mockLoginObject = {
                        # Using the stub class Login from the SMO.cs file.
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'Windows\Login1') |
                                    Add-Member -MemberType ScriptMethod -Name 'Disable' -Value {
                                        InModuleScope -ScriptBlock {
                                            $script:mockMethodDisableWasRun += 1
                                        }
                                    } -PassThru -Force
                    }

                    # The Connect-SQL mock body builds its object with `New-Object -TypeName Object`,
                    # which the SMO-typed filter below does not match. Pester 6 no longer falls
                    # through to the real command, so add a forwarding default that runs the real
                    # cmdlet for any unmatched New-Object call.
                    Mock -CommandName New-Object -MockWith {
                        & (Get-Command -Name 'New-Object' -CommandType Cmdlet) @PesterBoundParameters
                    }

                    Mock -CommandName New-Object -MockWith $mockLoginObject -ParameterFilter {
                        $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Login'
                    }

                    Mock -CommandName New-SQLServerLogin
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:mockMethodDisableWasRun = 0
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'Windows\Login1'
                        $mockSetTargetResourceParameters.LoginType = 'WindowsUser'
                        $mockSetTargetResourceParameters.Disabled = $true

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                        $script:mockMethodDisableWasRun | Should-Be 1
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-Object -Exactly -ParameterFilter {
                        $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Login'
                    } -Scope It -Times 1

                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'Windows\Login1'
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.LoginMustChangePassword = $true
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'SqlLogin1'
                    } -Scope It -Times 1

                    <#
                        When a SqlLogin is created there are additional parameters used.
                        This make sure the mock is called with the correct parameters.
                    #>
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $PesterBoundParameters.ContainsKey('LoginCreateOptions') -and $LoginCreateOptions -eq [Microsoft.SqlServer.Management.Smo.LoginCreateOptions]::MustChange
                    } -Scope It -Times 1

                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $PesterBoundParameters.ContainsKey('SecureString')
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin and specifying that the user do not need to change password' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.LoginMustChangePassword = $false
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'SqlLogin1'
                    } -Scope It -Times 1

                    <#
                        When a SqlLogin is created there are additional parameters used.
                        This make sure the mock is called with the correct parameters.
                    #>
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $PesterBoundParameters.ContainsKey('LoginCreateOptions') -and $LoginCreateOptions -eq [Microsoft.SqlServer.Management.Smo.LoginCreateOptions]::None
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin and specifying a default database' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.DefaultDatabase = 'NewDatabase'
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'SqlLogin1' -and $Login.DefaultDatabase -eq 'NewDatabase'
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin and specifying a language' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.Language = 'Français'
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'SqlLogin1' -and $Login.Language -eq 'Français'
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin and specifying a Sid' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.Sid = '0x17442048803848B58686603376A84216'
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'SqlLogin1' -and @(Compare-Object $login.Sid ([byte[]] -split ( '17442048803848B58686603376A84216' -replace '..', '0x$& ')) -SyncWindow 0).Length -eq 0
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin and specifying that it should be disabled' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL

                    $mockLoginObject = {
                        # Using the stub class Login from the SMO.cs file.
                        return New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'SqlLogin1') |
                                    Add-Member -MemberType ScriptMethod -Name 'Disable' -Value {
                                        InModuleScope -ScriptBlock {
                                            $script:mockMethodDisableWasRun += 1
                                        }
                                    } -PassThru -Force
                    }

                    # The Connect-SQL mock body and the test's credential setup build objects
                    # with `New-Object` for types the SMO-typed filter below does not match.
                    # Pester 6 no longer falls through to the real command, so add a forwarding
                    # default that runs the real cmdlet for any unmatched New-Object call.
                    Mock -CommandName New-Object -MockWith {
                        & (Get-Command -Name 'New-Object' -CommandType Cmdlet) @PesterBoundParameters
                    }

                    Mock -CommandName New-Object -MockWith $mockLoginObject -ParameterFilter {
                        $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Login'
                    }

                    Mock -CommandName New-SQLServerLogin
                }

                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:mockMethodDisableWasRun = 0
                    }
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.Disabled = $true
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                        $script:mockMethodDisableWasRun | Should-Be 1
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName New-Object -Exactly -ParameterFilter {
                        $TypeName -eq 'Microsoft.SqlServer.Management.Smo.Login'
                    } -Scope It -Times 1

                    Should-Invoke -CommandName New-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.Name -eq 'SqlLogin1'
                    } -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type SqlLogin and the login mode is wrong' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.IncorrectLoginMode -f 'localhost', 'MSSQLSERVER', 'Integrated'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-NotInvoke -CommandName New-SQLServerLogin -Scope It
                }
            }

            Context 'When creating a new login of type SqlLogin and not passing any credentials' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'

                        $mockErrorMessage = $script:localizedData.LoginCredentialNotFound -f 'SqlLogin1'

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When creating a new login of type <MockLoginType>' -ForEach @(
                @{
                    MockLoginType = 'Certificate'
                    MockLoginName = 'Certificate1'
                }
                @{
                    MockLoginType = 'AsymmetricKey'
                    MockLoginName = 'AsymmetricKey1'
                }
                @{
                    MockLoginType = 'ExternalUser'
                    MockLoginName = 'ExternalUser1'
                }
                @{
                    MockLoginType = 'ExternalGroup'
                    MockLoginName = 'ExternalGroup1'
                }
            ) {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Integrated' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                # Mocks no existing logins.
                                return @{}
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName New-SQLServerLogin
                }

                It 'Should throw the correct error message' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = $MockLoginName
                        $mockSetTargetResourceParameters.LoginType = $MockLoginType

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + ($script:localizedData.LoginTypeNotImplemented -f $MockLoginType))
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When the login should be absent' {
            Context 'When removing an existing login' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType 'NoteProperty' -Name 'LoginMode' -Value 'Mixed' -PassThru |
                            Add-Member -MemberType 'ScriptProperty' -Name 'Logins' -Value {
                                return @{
                                    # Using the stub class Login from the SMO.cs file.
                                    'SqlLogin1' = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'SqlLogin1')
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName Remove-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Ensure = 'Absent'
                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Remove-SQLServerLogin -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When updating a login of type WindowsUser' {
            Context 'When the property ''Disabled'' is not in desired state' -ForEach @(
                @{
                    MockPropertyValue = $true
                }
                @{
                    MockPropertyValue = $false
                }
            ) {
                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:mockMethodDisableWasRun = 0
                        $script:mockMethodEnableWasRun = 0
                    }

                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                $mockLoginObject = New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value 'Windows\Login1' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'LoginType' -Value 'WindowsUser' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'IsDisabled' -Value (-not $MockPropertyValue) -PassThru |
                                    Add-Member -MemberType ScriptMethod -Name 'Disable' -Value {
                                        InModuleScope -ScriptBlock {
                                            $script:mockMethodDisableWasRun += 1
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType ScriptMethod -Name 'Enable' -Value {
                                        InModuleScope -ScriptBlock {
                                            $script:mockMethodEnableWasRun += 1
                                        }
                                    } -PassThru -Force

                                return @{
                                    'Windows\Login1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'Windows\Login1'
                        $mockSetTargetResourceParameters.LoginType = 'WindowsUser'
                        $mockSetTargetResourceParameters.Disabled = $MockPropertyValue

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                        if ($MockPropertyValue)
                        {
                            $script:mockMethodDisableWasRun | Should-Be 1
                            $script:mockMethodEnableWasRun | Should-Be 0
                        }
                        else
                        {
                            $script:mockMethodDisableWasRun | Should-Be 0
                            $script:mockMethodEnableWasRun | Should-Be 1
                        }
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When the property <MockPropertyName> is not in desired state' -ForEach @(
                @{
                    MockPropertyName = 'DefaultDatabase'
                    MockPropertyValue = 'Database1'
                }
            ) {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                # Using the stub class Login from the SMO.cs file.
                                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'Windows\Login1')
                                $mockLoginObject.DefaultDatabase = 'master'
                                $mockLoginObject.Language = 'us_english'

                                return @{
                                    'Windows\Login1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName Update-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'Windows\Login1'
                        $mockSetTargetResourceParameters.LoginType = 'WindowsUser'
                        $mockSetTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Update-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.$MockPropertyName -eq $MockPropertyValue
                    } -Scope It -Times 1
                }
            }
        }

        Context 'When updating a login of type SqlLogin' {
            Context 'When the property <PropertyName> is set to <MockPropertyValue> and is not in desired state' -ForEach @(
                @{
                    MockPropertyName = 'LoginPasswordPolicyEnforced'
                    MockPropertyValue = $true
                }
                @{
                    MockPropertyName = 'LoginPasswordPolicyEnforced'
                    MockPropertyValue = $false
                }
                @{
                    MockPropertyName = 'LoginPasswordExpirationEnabled'
                    MockPropertyValue = $true
                }
                @{
                    MockPropertyName = 'LoginPasswordExpirationEnabled'
                    MockPropertyValue = $false
                }
            ) {
                BeforeEach {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                # Using the stub class Login from the SMO.cs file.
                                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'SqlLogin1')
                                $mockLoginObject.LoginType = 'SqlLogin'
                                $mockLoginObject.DefaultDatabase = 'master'
                                $mockLoginObject.Language = 'us_english'
                                # Switch the mock value to the opposite of what should be the desired state.
                                $mockLoginObject.PasswordPolicyEnforced = -not $MockPropertyValue
                                $mockLoginObject.PasswordExpirationEnabled = -not $MockPropertyValue

                                return @{
                                    'SqlLogin1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName Update-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Update-SQLServerLogin -Exactly -Scope It -Times 1
                }
            }

            Context 'When the property ''Disabled'' is not in desired state' -ForEach @(
                @{
                    MockPropertyValue = $true
                }
                @{
                    MockPropertyValue = $false
                }
            ) {
                BeforeEach {
                    InModuleScope -ScriptBlock {
                        $script:mockMethodDisableWasRun = 0
                        $script:mockMethodEnableWasRun = 0
                    }

                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                $mockLoginObject = New-Object -TypeName Object |
                                    Add-Member -MemberType NoteProperty -Name 'Name' -Value 'SqlLogin1' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'LoginType' -Value 'SqlLogin' -PassThru |
                                    Add-Member -MemberType NoteProperty -Name 'IsDisabled' -Value (-not $MockPropertyValue) -PassThru |
                                    Add-Member -MemberType ScriptMethod -Name 'Disable' -Value {
                                        InModuleScope -ScriptBlock {
                                            $script:mockMethodDisableWasRun += 1
                                        }
                                    } -PassThru |
                                    Add-Member -MemberType ScriptMethod -Name 'Enable' -Value {
                                        InModuleScope -ScriptBlock {
                                            $script:mockMethodEnableWasRun += 1
                                        }
                                    } -PassThru -Force

                                return @{
                                    'SqlLogin1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.Disabled = $MockPropertyValue

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'

                        if ($MockPropertyValue)
                        {
                            $script:mockMethodDisableWasRun | Should-Be 1
                            $script:mockMethodEnableWasRun | Should-Be 0
                        }
                        else
                        {
                            $script:mockMethodDisableWasRun | Should-Be 0
                            $script:mockMethodEnableWasRun | Should-Be 1
                        }
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When the property ''<MockPropertyName>'' is not in desired state' -ForEach @(
                @{
                    MockPropertyName = 'DefaultDatabase'
                    MockPropertyValue = 'Database1'
                }
                @{
                    MockPropertyName = 'Language'
                    MockPropertyValue = 'Français'
                }
            ) {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                # Using the stub class Login from the SMO.cs file.
                                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'SqlLogin1')
                                $mockLoginObject.LoginType = 'SqlLogin'
                                $mockLoginObject.DefaultDatabase = 'master'
                                $mockLoginObject.Language = 'us_english'

                                return @{
                                    'SqlLogin1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName Update-SQLServerLogin
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -Parameters $_ -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Update-SQLServerLogin -Exactly -ParameterFilter {
                        $Login.$MockPropertyName -eq $MockPropertyValue
                    } -Scope It -Times 1
                }
            }

            Context 'When the property ''MustChangePassword'' is not in desired state' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                # Using the stub class Login from the SMO.cs file.
                                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'SqlLogin1')
                                $mockLoginObject.LoginType = 'SqlLogin'
                                $mockLoginObject.MustChangePassword = $false

                                return @{
                                    'SqlLogin1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                }

                It 'Should throw the correct error message' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.LoginMustChangePassword = $true

                        $mockErrorMessage = $script:localizedData.MustChangePasswordCannotBeChanged

                        $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                }
            }

            Context 'When the property ''LoginCredential'' is passed' {
                BeforeAll {
                    $mockConnectSQL = {
                        return New-Object -TypeName Object |
                            Add-Member -MemberType ScriptProperty -Name 'Logins' -Value {
                                # Using the stub class Login from the SMO.cs file.
                                $mockLoginObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList ($null, 'SqlLogin1')
                                $mockLoginObject.LoginType = 'SqlLogin'

                                return @{
                                    'SqlLogin1' = $mockLoginObject
                                }
                            } -PassThru -Force
                    }

                    Mock -CommandName Connect-SQL -MockWith $mockConnectSQL
                    Mock -CommandName Set-SQLServerLoginPassword
                }

                It 'Should not throw and call the correct mocks' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                        $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockSetTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockSetTargetResourceParameters.Name, $mockPassword)

                        $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                    }

                    Should-Invoke -CommandName Connect-SQL -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-SQLServerLoginPassword -Exactly -Scope It -Times 1
                }

                Context 'When the password validation method is Login' {
                    BeforeAll {
                        Mock -CommandName Update-SQLServerLogin
                    }

                    It 'Should update the policy and set the password without a sign-in' {
                        InModuleScope -ScriptBlock {
                            $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                            $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                            $mockSetTargetResourceParameters.LoginPasswordPolicyEnforced = $true
                            $mockSetTargetResourceParameters.LoginCredential = [PSCredential]::new('SqlLogin1', [securestring]::new())

                            Set-StrictMode -Version 1.0
                            $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                        }

                        Should-Invoke -CommandName Update-SQLServerLogin -Exactly -Times 1 -Scope It
                        Should-Invoke -CommandName Set-SQLServerLoginPassword -Exactly -Times 1 -Scope It
                        Should-NotInvoke -CommandName Connect-SQL -ParameterFilter { $LoginType -eq 'SqlLogin' }
                    }
                }

                Context 'When the password does not match the hash' {
                    BeforeAll {
                        Mock -CommandName Get-SqlLoginPasswordState -MockWith { return 0 }
                    }

                    It 'Should compare once and set the password' {
                        InModuleScope -ScriptBlock {
                            $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                            $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                            $mockSetTargetResourceParameters.PasswordValidationMethod = 'PasswordHash'
                            $mockSetTargetResourceParameters.LoginCredential = [PSCredential]::new('SqlLogin1', [securestring]::new())

                            Set-StrictMode -Version 1.0
                            $null = Set-TargetResource @mockSetTargetResourceParameters -ErrorAction 'Stop'
                        }

                        Should-Invoke -CommandName Get-SqlLoginPasswordState -Exactly -Times 1 -Scope It
                        Should-Invoke -CommandName Set-SQLServerLoginPassword -Exactly -Times 1 -Scope It
                    }
                }

                Context 'When the password cannot be compared with the hash' {
                    BeforeAll {
                        Mock -CommandName Get-SqlLoginPasswordState
                        Mock -CommandName Update-SQLServerLogin
                    }

                    It 'Should stop before changing the policy' {
                        InModuleScope -ScriptBlock {
                            $mockSetTargetResourceParameters.Name = 'SqlLogin1'
                            $mockSetTargetResourceParameters.LoginType = 'SqlLogin'
                            $mockSetTargetResourceParameters.LoginPasswordPolicyEnforced = $true
                            $mockSetTargetResourceParameters.PasswordValidationMethod = 'PasswordHash'
                            $mockSetTargetResourceParameters.LoginCredential = [PSCredential]::new('SqlLogin1', [securestring]::new())

                            Set-StrictMode -Version 1.0
                            $null = { Set-TargetResource @mockSetTargetResourceParameters } |
                                Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordHash_Unavailable)
                        }

                        Should-Invoke -CommandName Get-SqlLoginPasswordState -Exactly -Times 1 -Scope It
                        Should-NotInvoke -CommandName Update-SQLServerLogin
                        Should-NotInvoke -CommandName Set-SQLServerLoginPassword
                        Should-Invoke -CommandName Connect-SQL -Exactly -Times 1 -Scope It
                    }
                }
            }
        }
    }

    Context 'When validation returns no result and the caller continues after errors' {
        BeforeAll {
            Mock -CommandName Test-SqlLoginCredential
            Mock -CommandName Update-SQLServerLogin
            Mock -CommandName Set-SQLServerLoginPassword
            Mock -CommandName Connect-SQL -MockWith {
                $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
                $mockLogin.LoginType = 'SqlLogin'
                $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
                $mockServer.Logins = @{ SqlLogin1 = $mockLogin }

                return $mockServer
            }
        }

        It 'Should stop before changing policy or resetting the password' {
            $mockParameters = @{
                Name                        = 'SqlLogin1'
                LoginType                   = 'SqlLogin'
                InstanceName                = 'MSSQLSERVER'
                ServerName                  = 'localhost'
                LoginCredential             = [PSCredential]::new('SqlLogin1', [securestring]::new())
                LoginPasswordPolicyEnforced = $true
                PasswordValidationMethod    = 'PasswordHash'
            }

            <#
                Pester runs each test inside try, which would hide a failure to
                stop. A separate pipeline has no enclosing try.
            #>
            $mockPipeline = [System.Management.Automation.PowerShell]::Create('CurrentRunspace')

            try
            {
                $null = $mockPipeline.AddScript({
                        param ($mockModule, $mockParameters)

                        & $mockModule {
                            param ($mockParameters)

                            $ErrorActionPreference = 'Continue'
                            Set-TargetResource @mockParameters
                            'The caller continued.'
                        } $mockParameters
                    }).AddArgument($script:resourceModule).AddArgument($mockParameters)

                $mockOutput = $mockPipeline.Invoke()
                $mockErrors = @($mockPipeline.Streams.Error)
            }
            finally
            {
                $mockPipeline.Dispose()
            }

            $mockOutput | Should-BeString 'The caller continued.'
            $mockErrors.Count | Should-Be 1
            Should-Invoke -CommandName Test-SqlLoginCredential -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Update-SQLServerLogin -Scope It
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword -Scope It
        }
    }

    BeforeDiscovery {
        $mockDisabledLoginCases = foreach ($mockAccess in @(
                @{
                    MockPermission       = 'granted'
                    MockHasAccess        = $true
                    MockDenyWindowsLogin = $false
                }
                @{
                    MockPermission       = 'denied'
                    MockHasAccess        = $true
                    MockDenyWindowsLogin = $true
                }
                @{
                    MockPermission       = 'revoked'
                    MockHasAccess        = $false
                    MockDenyWindowsLogin = $false
                }
            ))
        {
            foreach ($mockDisabled in @($true, $false))
            {
                $mockAccess + @{
                    MockDisabled    = $mockDisabled
                    MockPassword    = 'right'
                    MockErrorNumber = 18470
                    MockResets      = 1
                }

                $mockAccess + @{
                    MockDisabled    = $mockDisabled
                    MockPassword    = 'wrong'
                    MockErrorNumber = 18456
                    MockResets      = 1
                }
            }
        }
    }

    Context 'When the password is <MockPassword>, CONNECT SQL is <MockPermission> and Disabled is <MockDisabled>' -ForEach $mockDisabledLoginCases {
        BeforeAll {
            Mock -CommandName Update-SQLServerLogin
            Mock -CommandName Set-SQLServerLoginPassword
            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue $mockErrorNumber
                throw $mockFailure
            }
        }

        BeforeEach {
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
            $mockLogin.LoginType = 'SqlLogin'
            $mockLogin.IsDisabled = $true
            $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $false
            $mockLogin | Add-Member -NotePropertyName HasAccess -NotePropertyValue $mockHasAccess
            $mockLogin | Add-Member -NotePropertyName DenyWindowsLogin -NotePropertyValue $mockDenyWindowsLogin
            $mockLogin | Add-Member -MemberType ScriptMethod -Name Enable -Force -Value { $this.IsDisabled = $false }
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
        }

        It 'Should update the policy and reset the password <MockResets> times' {
            $mockParameters = @{
                Name                        = 'SqlLogin1'
                LoginType                   = 'SqlLogin'
                InstanceName                = 'MSSQLSERVER'
                ServerName                  = 'localhost'
                Disabled                    = $mockDisabled
                LoginCredential             = [PSCredential]::new('SqlLogin1', [securestring]::new())
                LoginPasswordPolicyEnforced = $true
            }

            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = Set-TargetResource @mockParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Set-SQLServerLoginPassword -Exactly -Times $mockResets -Scope It
            Should-Invoke -CommandName Update-SQLServerLogin -Exactly -Times 1 -Scope It
            $mockLogin.IsDisabled | Should-Be $mockDisabled
        }
    }

    BeforeDiscovery {
        $mockRequiredResetCases = @(
            @{
                MockMethod      = 'Login'
                MockReason      = 'expired'
                MockErrorNumber = 18487
            }
            @{
                MockMethod      = 'Login'
                MockReason      = 'must be changed'
                MockErrorNumber = 18488
            }
            @{
                MockMethod      = 'PasswordHash'
                MockReason      = 'expired or must be changed'
                MockErrorNumber = 0
            }
        )
    }

    Context 'When <MockMethod> finds a password that is <MockReason> and the login should be disabled' -ForEach $mockRequiredResetCases {
        BeforeAll {
            Mock -CommandName Set-SQLServerLoginPassword
            Mock -CommandName Get-SqlLoginPasswordState -MockWith { return 2 }
            Mock -CommandName Connect-SQL -MockWith {
                if ($LoginType -ne 'SqlLogin')
                {
                    return $mockServer
                }

                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue $mockErrorNumber
                throw $mockFailure
            }
        }

        BeforeEach {
            $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
            $mockLogin.LoginType = 'SqlLogin'
            $mockLogin | Add-Member -MemberType ScriptMethod -Name Disable -Force -Value { $this.IsDisabled = $true }
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
        }

        It 'Should reset the password and disable the login' {
            $mockParameters = @{
                Name                     = 'SqlLogin1'
                LoginType                = 'SqlLogin'
                InstanceName             = 'MSSQLSERVER'
                ServerName               = 'localhost'
                Disabled                 = $true
                LoginCredential          = [PSCredential]::new('SqlLogin1', [securestring]::new())
                PasswordValidationMethod = $mockMethod
            }

            InModuleScope -Parameters @{ mockParameters = $mockParameters } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = Set-TargetResource @mockParameters -ErrorAction 'Stop'
            }

            Should-Invoke -CommandName Set-SQLServerLoginPassword -Exactly -Times 1 -Scope It
            $mockLogin.IsDisabled | Should-BeTrue
        }
    }
}

BeforeDiscovery {
    $mockOperationCases = @(
        @{ MockOperation = 'Test-TargetResource' }
        @{ MockOperation = 'Set-TargetResource' }
    )
}

Describe 'SqlLogin\<MockOperation>' -ForEach $mockOperationCases {
    BeforeAll {
        Mock -CommandName Get-TargetResource -MockWith {
            return @{
                Ensure    = 'Present'
                LoginType = 'SqlLogin'
            }
        }

        Mock -CommandName Update-SQLServerLogin
        Mock -CommandName Set-SQLServerLoginPassword
        Mock -CommandName Connect-SQL -MockWith { return $mockServer }
    }

    BeforeEach {
        $mockParameters = @{
            Name                     = 'SqlLogin1'
            LoginType                = 'SqlLogin'
            InstanceName             = 'MSSQLSERVER'
            ServerName               = 'localhost'
            LoginCredential          = [PSCredential]::new('SqlLogin1', [securestring]::new())
            PasswordValidationMethod = 'PasswordHash'
        }

        $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
        $mockLogin.LoginType = 'SqlLogin'
        $mockCommand = [PSCustomObject] @{
            CommandText = ''
            Parameters  = [System.Data.SqlClient.SqlCommand]::new().Parameters
            Executed    = $false
        }

        $mockCommand | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Value {
            $this.Executed = $true
            return 1
        }

        $mockCommand | Add-Member -MemberType ScriptMethod -Name Dispose -Value { return }

        $mockConnection = [PSCustomObject] @{
            ConnectionString = 'Encrypt=True'
            State            = 'Closed'
            Command          = $mockCommand
            Created          = $false
            Closed           = $false
        }

        $mockConnection | Add-Member -MemberType ScriptMethod -Name CreateCommand -Value {
            $this.Created = $true
            return $this.Command
        }

        $mockConnection | Add-Member -MemberType ScriptMethod -Name Open -Value { $this.State = 'Open' }
        $mockConnection | Add-Member -MemberType ScriptMethod -Name Close -Value { $this.Closed = $true }

        $mockContext = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
        $mockContext.EncryptConnection = $true
        $mockContext | Add-Member -NotePropertyName SqlConnectionObject -NotePropertyValue $mockConnection
        $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new()
        $mockServer.ConnectionContext = $mockContext
        $mockServer.Logins = @{ SqlLogin1 = $mockLogin }
    }

    Context 'When the password validation returns no result' {
        BeforeAll {
            Mock -CommandName Test-SqlLoginCredential
        }

        It 'Should stop before changing the login' {
            InModuleScope -Parameters @{
                mockOperation  = $mockOperation
                mockParameters = $mockParameters
            } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { & $mockOperation @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordValidationError)
            }

            Should-NotInvoke -CommandName Update-SQLServerLogin
            Should-Invoke -CommandName Test-SqlLoginCredential -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }
    }

    Context 'When comparing the password with the hash' {
        It 'Should request encryption and compare on the encrypted connection' {
            InModuleScope -Parameters @{
                mockOperation  = $mockOperation
                mockParameters = $mockParameters
            } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = & $mockOperation @mockParameters
            }

            $mockCommand.Executed | Should-BeTrue
            Should-Invoke -CommandName Connect-SQL -ParameterFilter { $Encrypt } -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }

        BeforeDiscovery {
            $mockSettingCases = @(
                @{ MockSetting = 'Encrypt=False' }
                @{ MockSetting = 'Encrypt=Optional' }
                @{ MockSetting = 'Data Source=localhost' }
            )
        }

        It 'Should refuse <MockSetting> before creating the command or changing the login' -ForEach $mockSettingCases {
            $mockConnection.ConnectionString = $mockSetting

            InModuleScope -Parameters @{
                mockOperation  = $mockOperation
                mockParameters = $mockParameters
            } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { & $mockOperation @mockParameters } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordHash_Unavailable)
            }

            $mockConnection.Created | Should-BeFalse
            Should-Invoke -CommandName Connect-SQL -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Update-SQLServerLogin
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }
    }

    Context 'When only the cleanup fails after the comparison' {
        It 'Should still close its own connection and stop without driver details' {
            $mockCommand | Add-Member -MemberType ScriptMethod -Name Dispose -Force -Value {
                throw [System.TimeoutException]::new('private details')
            }

            InModuleScope -Parameters @{
                mockOperation  = $mockOperation
                mockParameters = $mockParameters
            } -ScriptBlock {
                $mockExpectedMessage = $script:localizedData.PasswordHash_CleanupFailed -f 'TimeoutException'

                Set-StrictMode -Version 1.0
                $null = { & $mockOperation @mockParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockExpectedMessage"
            }

            $mockConnection.Closed | Should-BeTrue
            $mockCommand.Parameters.Count | Should-Be 0
            Should-NotInvoke -CommandName Update-SQLServerLogin
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }
    }

    Context 'When only the query fails' {
        It 'Should close its own connection and stop without driver details' {
            $mockCommand | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                throw [System.TimeoutException]::new('private details')
            }

            InModuleScope -Parameters @{
                mockOperation  = $mockOperation
                mockParameters = $mockParameters
            } -ScriptBlock {
                $mockExpectedMessage = $script:localizedData.PasswordHash_Unavailable

                Set-StrictMode -Version 1.0
                $null = { & $mockOperation @mockParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockExpectedMessage"
            }

            $mockConnection.Closed | Should-BeTrue
            $mockCommand.Parameters.Count | Should-Be 0
            Should-NotInvoke -CommandName Update-SQLServerLogin
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }
    }

    Context 'When the query and the cleanup both fail' {
        It 'Should describe both failures without driver details and leave the login unchanged' {
            $mockCommand | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                $mockInnerException = [System.ComponentModel.Win32Exception]::new('private details')
                $mockFailure = [System.InvalidOperationException]::new('private details', $mockInnerException)
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue -2
                throw $mockFailure
            }

            $mockConnection | Add-Member -MemberType ScriptMethod -Name Close -Force -Value {
                throw [System.TimeoutException]::new('private details')
            }

            InModuleScope -Parameters @{
                mockOperation  = $mockOperation
                mockParameters = $mockParameters
            } -ScriptBlock {
                $mockExpectedMessage = $script:localizedData.PasswordHash_QueryAndCleanupFailed -f 'InvalidOperationException -2', 'TimeoutException'

                Set-StrictMode -Version 1.0
                $null = { & $mockOperation @mockParameters } | Should-Throw -AllowNonTerminatingError -ExceptionMessage "*: $mockExpectedMessage"
            }

            $mockCommand.Parameters.Count | Should-Be 0
            Should-NotInvoke -CommandName Update-SQLServerLogin
            Should-NotInvoke -CommandName Set-SQLServerLoginPassword
        }
    }
}

Describe 'SqlLogin\Test-SqlLoginCredential' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockValidation = @{
                ServerName   = 'localhost'
                InstanceName = 'MSSQLSERVER'
                Name         = 'SqlLogin1'
                Credential   = [PSCredential]::new('SqlLogin1', [securestring]::new())
                ServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            }
        }
    }

    Context 'When the default database cannot open' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                if ($DatabaseName -ne 'master')
                {
                    $mockFailure = [System.Exception]::new('Default database inaccessible')
                    $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue 4064
                    throw $mockFailure
                }
            }
        }

        It 'Should connect to master once after the default fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-SqlLoginCredential @mockValidation -Method Login

                $mockResult | Should-BeTrue
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Connect-SQL -ParameterFilter {
                $DatabaseName -eq 'master'
            } -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the default database and master both reject access' {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                $mockFailure = [System.Exception]::new('Database inaccessible')
                $mockNumber = if ($DatabaseName -eq 'master') { 18456 } else { 976 }
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue $mockNumber
                throw $mockFailure
            }
        }

        It 'Should stop after the fallback without reporting password drift' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Test-SqlLoginCredential @mockValidation -Method Login } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordValidationError + '*')
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Times 2 -Scope It
        }
    }

    BeforeDiscovery {
        $mockCauseCases = @(
            # LoginMode is the configured mode. It can differ until SQL Server restarts.
            @{
                MockCause       = 'Windows-only authentication until a restart'
                MockWindowsOnly = 1
                MockLocked      = $false
                MockStatus      = 'Normal'
            }
            @{
                MockCause       = 'an unknown authentication mode'
                MockWindowsOnly = [System.DBNull]::Value
                MockLocked      = $false
                MockStatus      = 'Normal'
            }
            @{
                MockCause       = 'a locked login'
                MockWindowsOnly = 0
                MockLocked      = $true
                MockStatus      = 'Normal'
            }
            @{
                MockCause       = 'an offline default database'
                MockWindowsOnly = 0
                MockLocked      = $false
                MockStatus      = 'Offline'
            }
        )
    }

    Context 'When <MockCause> prevents the sign-in' -ForEach $mockCauseCases {
        BeforeAll {
            Mock -CommandName Connect-SQL -MockWith {
                $mockFailure = [System.Exception]::new('Login failed')
                $mockFailure | Add-Member -NotePropertyName Number -NotePropertyValue 18456
                throw $mockFailure
            }
        }

        It 'Should stop on ambiguous login failure without retrying' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockParameters = $mockValidation.Clone()
                $mockLogin = [Microsoft.SqlServer.Management.Smo.Login]::new($null, 'SqlLogin1')
                $mockLogin.DefaultDatabase = 'Database1'
                $mockLogin | Add-Member -NotePropertyName IsLocked -NotePropertyValue $mockLocked
                $mockConnection = [Microsoft.SqlServer.Management.Common.ServerConnection]::new()
                $mockConnection | Add-Member -NotePropertyName WindowsOnly -NotePropertyValue $mockWindowsOnly
                $mockConnection | Add-Member -MemberType ScriptMethod -Name ExecuteScalar -Force -Value {
                    # Only the access check runs after the authentication mode is known.
                    if ($args[0] -match 'IsIntegratedSecurityOnly')
                    {
                        return $this.WindowsOnly
                    }

                    return 1
                }

                $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new()
                $mockDatabase.Name = 'Database1'
                $mockDatabase.Status = $mockStatus

                $mockParameters.ServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
                $mockParameters.ServerObject.Logins = @{ SqlLogin1 = $mockLogin }
                $mockParameters.ServerObject.Databases.Add($mockDatabase)
                $mockParameters.ServerObject.ConnectionContext = $mockConnection

                Set-StrictMode -Version 1.0
                $null = { Test-SqlLoginCredential @mockParameters -Method Login } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordValidationError)
            }

            Should-Invoke -CommandName Connect-SQL -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the password matches the hash' {
        BeforeAll {
            Mock -CommandName Connect-SQL
            Mock -CommandName Get-SqlLoginPasswordState -MockWith { return 1 }
        }

        It 'Should accept it without a login attempt' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-SqlLoginCredential @mockValidation -Method PasswordHash -Disabled

                $mockResult | Should-BeTrue
            }

            Should-Invoke -CommandName Get-SqlLoginPasswordState -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Connect-SQL
        }
    }

    Context 'When the password does not match the hash' {
        BeforeAll {
            Mock -CommandName Connect-SQL
            Mock -CommandName Get-SqlLoginPasswordState -MockWith { return 0 }
        }

        It 'Should report a mismatch' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-SqlLoginCredential @mockValidation -Method PasswordHash

                $mockResult | Should-BeFalse
            }

            Should-Invoke -CommandName Get-SqlLoginPasswordState -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Connect-SQL
        }
    }

    Context 'When the password matches the hash but is expired or must be changed' {
        BeforeAll {
            Mock -CommandName Connect-SQL
            Mock -CommandName Get-SqlLoginPasswordState -MockWith { return 2 }
        }

        It 'Should reset the password of an enabled login' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Test-SqlLoginCredential @mockValidation -Method PasswordHash

                $mockResult | Should-BeFalse
            }

            Should-Invoke -CommandName Get-SqlLoginPasswordState -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Connect-SQL
        }

        It 'Should stop if the login should be disabled' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Test-SqlLoginCredential @mockValidation -Method PasswordHash -Disabled } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage ('*' + $script:localizedData.PasswordValidationError)
            }

            Should-Invoke -CommandName Get-SqlLoginPasswordState -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Connect-SQL
        }
    }
}

Describe 'SqlLogin\Update-SQLServerLogin' {
    Context 'When the Login is altered' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodAlterWasRun = 0
            }
        }

        It 'Should silently alter the login' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Domain\User')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterWasRun += 1
                } -PassThru -Force

                $mockLogin.LoginType = 'WindowsUser'

                $null = Update-SQLServerLogin -Login $mockLogin -ErrorAction 'Stop'

                $script:mockMethodAlterWasRun | Should-Be 1
            }
        }

        It 'Should throw the correct error when altering the login fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Domain\User')
                $mockLogin.LoginType = 'WindowsUser'

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Alter' -Value {
                    $script:mockMethodAlterWasRun += 1

                    throw 'Mock method Alter() throw the mocked exception.'
                } -PassThru -Force

                $mockErrorMessage = $script:localizedData.AlterLoginFailed -f $mockLogin.Name

                $null = { Update-SQLServerLogin -Login $mockLogin } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')

                $script:mockMethodAlterWasRun | Should-Be 1
            }
        }
    }
}

Describe 'SqlLogin\New-SQLServerLogin' {
    It 'Should use WindowsLogin as the default parameter set' {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            (Get-Command -Name 'New-SQLServerLogin').DefaultParameterSet | Should-Be 'WindowsLogin'
        }
    }

    Context 'When the Login is created' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodCreateWasRun = 0
            }
        }

        It 'Should silently create a Windows login' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Domain\User')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    $script:mockMethodCreateWasRun += 1
                } -PassThru -Force

                $mockLogin.LoginType = 'WindowsUser'

                $null = New-SQLServerLogin -Login $mockLogin -ErrorAction 'Stop'

                $script:mockMethodCreateWasRun | Should-Be 1
            }
        }

        It 'Should silently create a SQL login' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'dba')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    $script:mockMethodCreateWasRun += 1
                } -PassThru -Force

                $mockLogin.LoginType = 'SqlLogin'

                $createLoginParameters = @{
                    Login = $mockLogin
                    SecureString = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force
                    LoginCreateOptions = 'None'
                }

                $null = New-SQLServerLogin @createLoginParameters -ErrorAction 'Stop'

                $script:mockMethodCreateWasRun | Should-Be 1
            }
        }

        It 'Should throw the correct error when login creation fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Domain\User')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    $script:mockMethodCreateWasRun += 1

                    throw 'Mock method Create() throw the mocked exception.'
                } -PassThru -Force

                $mockLogin.LoginType = 'WindowsUser'

                $mockErrorMessage = $script:localizedData.CreateLoginFailed -f $mockLogin.Name

                $null = { New-SQLServerLogin -Login $mockLogin } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')

                $script:mockMethodCreateWasRun | Should-Be 1
            }
        }

        <#
            This test i dependent on the stub class Microsoft.SqlServer.Management.Smo.Login
            that is mocked in the stub file SMO.cs. It uses the code in the mocked method
            Create() to throw the correct exceptions (4 levels).
        #>
        It 'Should throw the correct error when password validation fails when creating a SQL Login' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'dba')

                $mockLogin.LoginType = 'SqlLogin'

                $createLoginParameters = @{
                    Login = $mockLogin
                    SecureString = ConvertTo-SecureString -String 'pw' -AsPlainText -Force
                    LoginCreateOptions = 'None'
                }

                $mockErrorMessage = $script:localizedData.CreateLoginFailedOnPassword -f $mockLogin.Name

                $null = { New-SQLServerLogin @createLoginParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }

        It 'Should throw the correct error when creating a SQL Login fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Existing')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Create' -Value {
                    $script:mockMethodCreateWasRun += 1

                    throw 'Mock method Create() throw the mocked exception.'
                } -PassThru -Force

                $mockLogin.LoginType = 'SqlLogin'

                $createLoginParameters = @{
                    Login = $mockLogin
                    SecureString = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force
                    LoginCreateOptions = 'None'
                }

                $mockErrorMessage = $script:localizedData.CreateLoginFailed -f $mockLogin.Name

                $null = { New-SQLServerLogin @createLoginParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')

                $script:mockMethodCreateWasRun | Should-Be 1
            }
        }

        <#
            This test i dependent on the stub class Microsoft.SqlServer.Management.Smo.Login
            that is mocked in the stub file SMO.cs. It uses the code in the mocked method
            Create() to throw the correct exception.
        #>
        It 'Should throw the correct error when creating a SQL Login fails with an unhandled exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Unknown')

                $mockLogin.Name = 'Existing'
                $mockLogin.LoginType = 'SqlLogin'

                $createLoginParameters = @{
                    Login = $mockLogin
                    SecureString = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force
                    LoginCreateOptions = 'None'
                }

                $mockErrorMessage = $script:localizedData.CreateLoginFailed -f $mockLogin.Name

                $null = { New-SQLServerLogin @createLoginParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }
    }
}

Describe 'SqlLogin\Remove-SQLServerLogin' {
    Context 'When the Login is dropped' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodDropWasRun = 0
            }
        }

        It 'Should silently drop the login' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Domain\User')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                    $script:mockMethodDropWasRun += 1
                } -PassThru -Force

                $mockLogin.LoginType = 'WindowsUser'

                $null = Remove-SQLServerLogin -Login $mockLogin -ErrorAction 'Stop'

                $script:mockMethodDropWasRun | Should-Be 1
            }
        }

        It 'Should throw the correct error when dropping the login fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'Domain\User')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'Drop' -Value {
                    $script:mockMethodDropWasRun += 1

                    throw 'Mock method Drop() throw the mocked exception.'
                } -PassThru -Force

                $mockLogin.LoginType = 'WindowsUser'

                $mockErrorMessage = $script:localizedData.DropLoginFailed -f $mockLogin.Name

                $null = { Remove-SQLServerLogin -Login $mockLogin } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')

                $script:mockMethodDropWasRun | Should-Be 1
            }
        }
    }
}

Describe 'SqlLogin\Set-SQLServerLoginPassword' {
    Context 'When the password is set on an existing login' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockMethodChangePasswordWasRun = 0
            }
        }

        It 'Should silently set the password' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockLogin = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'dba')

                $mockLogin | Add-Member -MemberType 'ScriptMethod' -Name 'ChangePassword' -Value {
                    $script:mockMethodChangePasswordWasRun += 1
                } -PassThru -Force

                $setPasswordParameters = @{
                    Login = $mockLogin
                    SecureString = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force
                }

                $null = Set-SQLServerLoginPassword @setPasswordParameters -ErrorAction 'Stop'

                $mockMethodChangePasswordWasRun | Should-Be 1
            }
        }

        <#
            This test i dependent on the stub class Microsoft.SqlServer.Management.Smo.Login
            that is mocked in the stub file SMO.cs. It uses the code in the mocked method
            ChangePassword() to throw the correct exceptions (4 levels).
        #>
        It 'Should throw the correct error when password validation fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $setPasswordParameters = @{
                    Login = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'dba')
                    SecureString = ConvertTo-SecureString -String 'pw' -AsPlainText -Force
                }

                $mockErrorMessage = $script:localizedData.SetPasswordValidationFailed -f $setPasswordParameters.Login.Name

                $null = { Set-SQLServerLoginPassword @setPasswordParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }

        <#
            This test i dependent on the stub class Microsoft.SqlServer.Management.Smo.Login
            that is mocked in the stub file SMO.cs. It uses the code in the mocked method
            ChangePassword() to throw the correct exception.
        #>
        It 'Should throw the correct error when changing the password fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $setPasswordParameters = @{
                    Login = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'dba')
                    SecureString = ConvertTo-SecureString -String 'reused' -AsPlainText -Force
                }

                $mockErrorMessage = $script:localizedData.SetPasswordFailed -f $setPasswordParameters.Login.Name

                $null = { Set-SQLServerLoginPassword @setPasswordParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }

        <#
            This test i dependent on the stub class Microsoft.SqlServer.Management.Smo.Login
            that is mocked in the stub file SMO.cs. It uses the code in the mocked method
            ChangePassword() to throw the correct exception.
        #>
        It 'Should throw the correct error when changing the password fails' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $setPasswordParameters = @{
                    Login = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList @('Server', 'dba')
                    SecureString = ConvertTo-SecureString -String 'other' -AsPlainText -Force
                }

                $mockErrorMessage = $script:localizedData.SetPasswordFailed -f $setPasswordParameters.Login.Name

                $null = { Set-SQLServerLoginPassword @setPasswordParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
            }
        }
    }
}
