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
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Name = 'Windows\Login1'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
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
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Ensure = 'Absent'
                    $mockTestTargetResourceParameters.Name = 'Windows\Login1'

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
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
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Name = 'Login1'
                    $mockTestTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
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
                    Set-StrictMode -Version 1.0

                    $mockTestTargetResourceParameters.Name = 'Login1'
                    $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                    $mockTestTargetResourceParameters.$MockPropertyName = $MockPropertyValue

                    $result = Test-TargetResource @mockTestTargetResourceParameters

                    $result | Should-BeFalse
                }

                Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
            }
        }

        Context 'When evaluating the login credentials for a SQL login' {
            Context 'When the parameter Disabled is set to True for a SQL login (if login fails the login credentials are not in desired state)' {
                BeforeAll {
                    Mock -CommandName Connect-SQL -MockWith {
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
                        $mockException = New-Object System.Exception 'Something went wrong'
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
                        Set-StrictMode -Version 1.0

                        $mockPassword = ConvertTo-SecureString -String 'P@ssw0rd-12P@ssw0rd-12' -AsPlainText -Force

                        $mockTestTargetResourceParameters.Name = 'Login1'
                        $mockTestTargetResourceParameters.LoginType = 'SqlLogin'
                        $mockTestTargetResourceParameters.Disabled = $true
                        $mockTestTargetResourceParameters.LoginCredential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList @($mockTestTargetResourceParameters.Name, $mockPassword)

                        $mockErrorMessage = $script:localizedData.PasswordValidationError

                        $null = { Test-TargetResource @mockTestTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage + '*')
                    }

                    Should-Invoke -CommandName Get-TargetResource -Exactly -Scope It -Times 1
                }
            }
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
            }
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
