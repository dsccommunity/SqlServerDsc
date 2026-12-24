[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Pester discovery/context variables are declared before usage; this suppression aligns with repository test patterns.')]
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Parameter is used in test mocks.')]
param ()

Describe 'New-SqlDscLogin' -Tag 'Public' {
    It 'Should have exactly six parameter sets' {
        (Get-Command -Name 'New-SqlDscLogin').ParameterSets.Count | Should-Be 6
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName        = 'New-SqlDscLogin'
            MockParameterSetName   = 'SqlLogin'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -SqlLogin -SecurePassword <securestring> [-DefaultDatabase <string>] [-DefaultLanguage <string>] [-PasswordExpirationEnabled] [-PasswordPolicyEnforced] [-MustChangePassword] [-Disabled] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscLogin'
            MockParameterSetName   = 'SqlLoginHashed'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -SqlLogin -SecurePassword <securestring> -IsHashed [-DefaultDatabase <string>] [-DefaultLanguage <string>] [-Disabled] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscLogin'
            MockParameterSetName   = 'WindowsUser'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -WindowsUser [-DefaultDatabase <string>] [-DefaultLanguage <string>] [-Disabled] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscLogin'
            MockParameterSetName   = 'WindowsGroup'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -WindowsGroup [-DefaultDatabase <string>] [-DefaultLanguage <string>] [-Disabled] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscLogin'
            MockParameterSetName   = 'Certificate'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -Certificate -CertificateName <string> [-DefaultDatabase <string>] [-DefaultLanguage <string>] [-Disabled] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockCommandName        = 'New-SqlDscLogin'
            MockParameterSetName   = 'AsymmetricKey'
            MockExpectedParameters = '-ServerObject <Server> -Name <string> -AsymmetricKey -AsymmetricKeyName <string> [-DefaultDatabase <string>] [-DefaultLanguage <string>] [-Disabled] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should use WindowsUser as the default parameter set' {
        (Get-Command -Name 'New-SqlDscLogin').DefaultParameterSet | Should-Be 'WindowsUser'
    }

    It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName                = 'New-SqlDscLogin'
            MockParameterSetName           = 'SqlLogin'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscLogin'
            MockParameterSetName           = 'SqlLoginHashed'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscLogin'
            MockParameterSetName           = 'WindowsUser'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscLogin'
            MockParameterSetName           = 'WindowsGroup'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscLogin'
            MockParameterSetName           = 'Certificate'
            MockExpectedPipelineParameters = @('ServerObject')
        }
        @{
            MockCommandName                = 'New-SqlDscLogin'
            MockParameterSetName           = 'AsymmetricKey'
            MockExpectedPipelineParameters = @('ServerObject')
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

        $mockPipelineParameters = @(
            $mockParameterSet.Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        $mockParameterSet.Parameters.Where({ $_.ValueFromPipelineByPropertyName }).Count | Should-Be 0
    }

    It 'Should have ConfirmImpact set to Medium' {
        $mockCmdletBinding = (Get-Command -Name 'New-SqlDscLogin').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.SupportsShouldProcess | Should-BeTrue
        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'New-SqlDscLogin').OutputType.Name)
        $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Login')

        Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
    }

    BeforeDiscovery {
        $mockMethodFailures = @(
            @{
                MockMethod           = 'Create'
                MockLoginName        = 'Existing'
                MockSecurePassword   = [System.Security.SecureString]::new()
                MockDisableError     = $null
                ExpectedMessage      = 'The login already exists'
                ExpectedDisableCalls = 0
            }
            @{
                MockMethod           = 'Disable'
                MockLoginName        = 'DisabledLogin'
                MockSecurePassword   = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
                MockDisableError     = [Microsoft.SqlServer.Management.Smo.FailedOperationException]::new('Cannot disable the login')
                ExpectedMessage      = 'Cannot disable the login'
                ExpectedDisableCalls = 1
            }
        )
    }

    Context 'When the SMO <MockMethod> method fails' -ForEach $mockMethodFailures {
        BeforeEach {
            $mockServerObject = [Microsoft.SqlServer.Management.Smo.Server]::new()
            $mockServerObject.MockLoginDisableException = $MockDisableError

            $loginParameters = @{
                ServerObject   = $mockServerObject
                Name           = $MockLoginName
                SqlLogin       = $true
                SecurePassword = $MockSecurePassword
                Disabled       = $true
                Force          = $true
                PassThru       = $true
            }
        }

        It 'Should let a typed catch handle the SMO error with ErrorAction Stop' {
            $loginError = $null
            $loginOutput = [System.Collections.Generic.List[object]]::new()

            try
            {
                New-SqlDscLogin @loginParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $loginOutput.Add($_) }
            }
            catch [Microsoft.SqlServer.Management.Smo.FailedOperationException]
            {
                $loginError = $_
            }

            $loginError.Exception.InnerException.Message | Should-Be $ExpectedMessage
            $loginOutput.Count | Should-Be 0
            $mockServerObject.MockLoginCreateCallCount | Should-Be 1
            $mockServerObject.MockLoginDisableCallCount | Should-Be $ExpectedDisableCalls
        }
    }

    Context 'When using parameter Confirm with value $false' {
        BeforeAll {
            Mock -CommandName Test-SqlDscIsLogin -MockWith {
                return $false
            }

            $script:mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
            $script:mockServerObject.InstanceName = 'TestInstance'
        }

        Context 'When creating a SQL Server login' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should create a SQL Server login and invoke Test-SqlDscIsLogin' {
                $null = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'TestLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -Confirm:$false

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When creating a Windows user login' {
            It 'Should create a Windows user login and return the created object' {
                $result = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'DOMAIN\TestUser' -WindowsUser -PassThru -Confirm:$false

                $result | Should-BeTruthy
                $result.MockCreateCalled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When login already exists' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $true
                }

                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should report the existing login' {
                $expectedMessage = InModuleScope -ScriptBlock { $script:localizedData.Login_Add_LoginAlreadyExists }

                $loginError = {
                    New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'ExistingLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -Confirm:$false
                } | Should-Throw -ExceptionMessage ($expectedMessage -f 'ExistingLogin', $script:mockServerObject.InstanceName)

                $loginError.FullyQualifiedErrorId | Should-Be 'NSDL0001,New-SqlDscLogin'
                $loginError.CategoryInfo.Category | Should-Be 'ResourceExists'
                $loginError.TargetObject | Should-Be 'ExistingLogin'
                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When the login lookup fails' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    throw [System.UnauthorizedAccessException]::new('Access denied')
                }
            }

            It 'Should propagate the lookup error' {
                $lookupError = {
                    New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'DOMAIN\TestUser' -WindowsUser -Confirm:$false
                } | Should-Throw -ExceptionMessage 'Access denied'

                $lookupError.Exception | Should-HaveType ([System.UnauthorizedAccessException])
                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Times 1 -Scope It -ParameterFilter {
                    $ErrorAction -eq 'Stop'
                }
            }
        }

        Context 'When using PassThru parameter' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should return the login object with PassThru' {
                $result = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'TestLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -PassThru -Confirm:$false

                $result | Should-BeTruthy
                $result.MockCreateCalled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }

            It 'Should return no login object by default' {
                $result = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'TestLogin2' -SqlLogin -SecurePassword $script:mockSecurePassword -Confirm:$false
                $result | Should-BeFalsy

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When creating certificate-based login' {
            It 'Should create a certificate login and return the created object' {
                $result = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'CertLogin' -Certificate -CertificateName 'MyCert' -PassThru -Confirm:$false

                $result | Should-BeTruthy
                $result.MockCreateCalled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When creating asymmetric key-based login' {
            It 'Should create an asymmetric key login and return the created object' {
                $result = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'KeyLogin' -AsymmetricKey -AsymmetricKeyName 'MyKey' -PassThru -Confirm:$false

                $result | Should-BeTruthy
                $result.MockCreateCalled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When creating Windows group login' {
            It 'Should create a Windows group login and return the created object' {
                $result = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'NT AUTHORITY\SYSTEM' -WindowsGroup -PassThru -Confirm:$false

                $result | Should-BeTruthy
                $result.MockCreateCalled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When using Force parameter without Confirm' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should create the login with Force' {
                $null = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'ForceLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -Force

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When using custom DefaultLanguage parameter' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should set custom language on login object' {
                $login = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'LangLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -DefaultLanguage 'Swedish' -PassThru -Confirm:$false

                $login.Language | Should-Be 'Swedish'
                $login.MockCreateCalled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When using MustChangePassword parameter' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should set MustChange login create option' {
                $null = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'MustChangeLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -MustChangePassword -Confirm:$false

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When using IsHashed parameter' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should set IsHashed login create option' {
                $null = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'HashedLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -IsHashed -Confirm:$false

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When using Disabled parameter' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should return the created and disabled login once' {
                $loginParameters = @{
                    ServerObject   = $script:mockServerObject
                    Name           = 'DisabledLogin'
                    SqlLogin       = $true
                    SecurePassword = $script:mockSecurePassword
                    Disabled       = $true
                    Confirm        = $false
                    PassThru       = $true
                }

                $result = @(New-SqlDscLogin @loginParameters)

                $result.Count | Should-Be 1
                $result[0].MockCreateCalled | Should-BeTrue
                $result[0].IsDisabled | Should-BeTrue

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When combining multiple SQL login options' {
            BeforeAll {
                $script:mockSecurePassword = ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force
            }

            It 'Should handle multiple options together for regular SQL login' {
                $login = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'ComplexLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -MustChangePassword -Disabled -DefaultLanguage 'English' -DefaultDatabase 'tempdb' -PasswordExpirationEnabled -PasswordPolicyEnforced -PassThru -Confirm:$false

                # Basic smoke assertions
                $login | Should-BeTruthy
                $login.MockCreateCalled | Should-BeTrue
                # LoginType is set to SqlLogin for both regular and hashed SQL logins
                $login.LoginType | Should-Be 'SqlLogin'

                # Options that New-SqlDscLogin assigns directly to the login object
                $login.DefaultDatabase | Should-Be 'tempdb'
                $login.Language | Should-Be 'English'
                $login.PasswordExpirationEnabled | Should-BeTrue
                $login.PasswordPolicyEnforced | Should-BeTrue

                # Disabled should invoke Disable() on the login object
                $login.IsDisabled | Should-BeTrue

                # The created login should reference the same Server object passed in
                $login.Parent | Should-Be $script:mockServerObject

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }

            It 'Should handle hashed SQL login with compatible options' {
                $login = New-SqlDscLogin -ServerObject $script:mockServerObject -Name 'HashedLogin' -SqlLogin -SecurePassword $script:mockSecurePassword -IsHashed -Disabled -DefaultLanguage 'English' -DefaultDatabase 'tempdb' -PassThru -Confirm:$false

                $login | Should-BeTruthy
                $login.MockCreateCalled | Should-BeTrue
                $login.LoginType | Should-Be 'SqlLogin'

                # Hashed logins still set language/default database and can be disabled
                $login.DefaultDatabase | Should-Be 'tempdb'
                $login.Language | Should-Be 'English'
                $login.IsDisabled | Should-BeTrue

                # Parent/server reference check
                $login.Parent | Should-Be $script:mockServerObject

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -Scope It -Times 1
            }
        }

        Context 'When creating a SQL Server login with specific password options' {
            BeforeAll {
                Mock -CommandName Test-SqlDscIsLogin -MockWith {
                    return $false
                }

                $mockServerObject = New-Object -TypeName Microsoft.SqlServer.Management.Smo.Server
                $mockServerObject.InstanceName = 'TestInstance'
                $mockSecurePassword = ConvertTo-SecureString -String 'MyStr0ngP@ssw0rd' -AsPlainText -Force

                $mockTestSqlDscIsLoginParameterFilter = {
                    $ServerObject -eq $mockServerObject -and $Name -eq 'NewLogin'
                }
            }

            It 'Should create login with MustChangePassword option' {
                $null = New-SqlDscLogin -ServerObject $mockServerObject -Name 'NewLogin' -SqlLogin -SecurePassword $mockSecurePassword -MustChangePassword

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter $mockTestSqlDscIsLoginParameterFilter -Scope It -Times 1
            }

            It 'Should create login with IsHashed option' {
                $null = New-SqlDscLogin -ServerObject $mockServerObject -Name 'NewLogin' -SqlLogin -SecurePassword $mockSecurePassword -IsHashed

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter $mockTestSqlDscIsLoginParameterFilter -Scope It -Times 1
            }

            It 'Should create disabled login' {
                $null = New-SqlDscLogin -ServerObject $mockServerObject -Name 'NewLogin' -SqlLogin -SecurePassword $mockSecurePassword -Disabled

                Should-Invoke -CommandName Test-SqlDscIsLogin -Exactly -ParameterFilter $mockTestSqlDscIsLoginParameterFilter -Scope It -Times 1
            }
        }
    }
}
