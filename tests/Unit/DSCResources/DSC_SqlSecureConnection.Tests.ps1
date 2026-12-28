<#
    .SYNOPSIS
        Unit test for DSC_SqlSecureConnection DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $dscResourceName = 'DSC_SqlSecureConnection'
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

Describe 'DSC_SqlSecureConnection command metadata' {
    Context 'When checking Get-TargetResource metadata' -Tag 'Get' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-TargetResource').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Get-TargetResource'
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

                $mockOutputTypes = @((Get-Command -Name 'Get-TargetResource').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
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

    Context 'When checking Get-EncryptedConnectionSetting metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-EncryptedConnectionSetting').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-EncryptedConnectionSetting').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-EncryptedConnectionSetting metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-EncryptedConnectionSetting').ParameterSets.Count | Should-Be 1
            }
        }
    }

    Context 'When checking Test-CertificatePermission metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Test-CertificatePermission').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Test-CertificatePermission').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
            }
        }
    }

    Context 'When checking Set-CertificatePermission metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Set-CertificatePermission').ParameterSets.Count | Should-Be 1
            }
        }
    }

    Context 'When checking Get-CertificateAcl metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-CertificateAcl').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-CertificateAcl').OutputType.Name)

                Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Collections.Hashtable') -IgnoreOrder
            }
        }
    }

    Context 'When checking Get-CertificatePrivateKey metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-CertificatePrivateKey').ParameterSets.Count | Should-Be 1
            }
        }

        It 'Should declare the expected output types' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockOutputTypes = @((Get-Command -Name 'Get-CertificatePrivateKey').OutputType.Name)
                $mockExpectedOutputTypes = @('System.Security.Cryptography.RSA')

                Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
            }
        }
    }

    Context 'When checking Get-SqlEncryptionValue metadata' -Tag 'Helper' {
        It 'Should have exactly one parameter set' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                (Get-Command -Name 'Get-SqlEncryptionValue').ParameterSets.Count | Should-Be 1
            }
        }
    }
}

Describe 'SqlSecureConnection\Get-TargetResource' -Tag 'Get' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'INSTANCE'
                Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                ServiceAccount  = 'SqlSvc'
                ForceEncryption = $true
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockGetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When parameter Ensure is set to ''Present''' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockGetTargetResourceParameters.Ensure = 'Present'
                    $script:mockGetTargetResourceParameters.ServerName = 'MyHostName'
                }
            }

            Context 'When force encryption is set to $true in the current state' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $true
                            Certificate     = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        }
                    }

                    Mock -CommandName Test-CertificatePermission -MockWith {
                        return $true
                    }
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-BeString -CaseSensitive '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeTrue
                        $resultGetTargetResource.Ensure | Should-Be 'Present'
                        $resultGetTargetResource.ServerName | Should-Be 'MyHostName'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Test-CertificatePermission -Exactly -ParameterFilter { $Thumbprint -ceq '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToLower() } -Scope It -Times 1
                }
            }
        }

        Context 'When parameter Ensure is set to ''Absent''' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockGetTargetResourceParameters.Ensure = 'Absent'
                }
            }

            Context 'When the system is in the desired state and Ensure is Absent' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $false
                            Certificate     = ''
                        }
                    }

                    Mock -CommandName Test-CertificatePermission -MockWith {
                        return $true
                    }
                }

                It 'Should return the the state of absent' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-Be 'Empty'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeFalse
                        $resultGetTargetResource.Ensure | Should-Be 'Absent'
                        $resultGetTargetResource.ServerName | Should-Be 'localhost'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When parameter Ensure is set to ''Present''' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockGetTargetResourceParameters.Ensure = 'Present'
                }
            }

            Context 'When force encryption is set to $false in the current state' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $false
                            Certificate     = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        }
                    }

                    Mock -CommandName Test-CertificatePermission -MockWith {
                        return $true
                    }
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-Be '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeFalse
                        $resultGetTargetResource.Ensure | Should-Be 'Absent'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                }
            }

            Context 'When the thumbprint is wrong in the current state' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $true
                            Certificate     = '987654321'
                        }
                    }

                    Mock -CommandName Test-CertificatePermission -MockWith {
                        return $true
                    }
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-NotBe '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeTrue
                        $resultGetTargetResource.Ensure | Should-Be 'Absent'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                }
            }

            Context 'When the certificate permissions is wrong in the current state' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $true
                            Certificate     = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        }
                    }

                    Mock -CommandName Test-CertificatePermission -MockWith {
                        return $false
                    }
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-Be '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeTrue
                        $resultGetTargetResource.Ensure | Should-Be 'Absent'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When parameter Ensure is set to ''Absent''' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockGetTargetResourceParameters.Ensure = 'Absent'
                }
            }

            Context 'When force encryption is set to $true in the current state' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $true
                            Certificate     = ''
                        }
                    }
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-Be 'Empty'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeTrue
                        $resultGetTargetResource.Ensure | Should-Be 'Present'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                }
            }

            Context 'When the thumbprint is wrong in the current state' {
                BeforeAll {
                    Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                        return @{
                            ForceEncryption = $false
                            Certificate     = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        }
                    }
                }

                It 'Should return the correct value for each property' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $resultGetTargetResource = Get-TargetResource @mockGetTargetResourceParameters

                        $resultGetTargetResource.InstanceName | Should-Be 'INSTANCE'
                        $resultGetTargetResource.Thumbprint | Should-Be '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        $resultGetTargetResource.ServiceAccount | Should-Be 'SqlSvc'
                        $resultGetTargetResource.ForceEncryption | Should-BeFalse
                        $resultGetTargetResource.Ensure | Should-Be 'Present'
                    }

                    Should-Invoke -CommandName Get-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                }
            }
        }
    }
}

Describe 'SqlSecureConnection\Set-TargetResource' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'INSTANCE'
                Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                ServiceAccount  = 'SqlSvc'
                ForceEncryption = $true
                SuppressRestart = $false
                Ensure          = 'Present'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockSetTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            Mock -CommandName Set-EncryptedConnectionSetting
            Mock -CommandName Set-CertificatePermission
            Mock -CommandName Restart-SqlService
            Mock -CommandName Get-CertificateAcl
        }

        Context 'When Thumbprint contain upper-case' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToUpper()
                    }
                }
            }

            It 'Should configure with lower-case' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -ParameterFilter { $Thumbprint -ceq '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToLower() } -Scope It -Times 1
                Should-Invoke -CommandName Set-CertificatePermission -Exactly -ParameterFilter { $Thumbprint -ceq '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToLower() } -Scope It -Times 1
                Should-Invoke -CommandName Restart-SqlService -Exactly -ParameterFilter {
                    $ServerName -eq 'localhost'
                } -Scope It -Times 1
            }
        }

        Context 'When SuppressRestart is true' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToUpper()
                    }
                }
            }

            It 'Should suppress restarting the SQL service' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.SuppressRestart = $true

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -ParameterFilter { $Thumbprint -ceq '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToLower() } -Scope It -Times 1
                Should-Invoke -CommandName Set-CertificatePermission -Exactly -ParameterFilter { $Thumbprint -ceq '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'.ToLower() } -Scope It -Times 1
                Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0
            }
        }

        Context 'When only certificate permissions are set' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $false
                        Ensure          = 'Present'
                    }
                }

                Mock -CommandName Test-CertificatePermission -MockWith {
                    return $true
                }
            }

            It 'Should configure only ForceEncryption and Certificate thumbprint' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockSetTargetResourceParameters -ServerName 'MyHostName'
                }

                Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Set-CertificatePermission -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Restart-SqlService -Exactly -ParameterFilter {
                    $ServerName -eq 'MyHostName'
                } -Scope It -Times 1
            }
        }

        Context 'When there is no certificate permissions set' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $true
                        Ensure          = 'Present'
                    }
                }

                Mock -CommandName Test-CertificatePermission -MockWith {
                    return $false
                }
            }

            It 'Should configure only certificate permissions' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Set-CertificatePermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
            }
        }

        Context 'When no settings are configured' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '987654321'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $false
                        Ensure          = 'Present'
                    }
                }

                Mock -CommandName Test-CertificatePermission -MockWith {
                    return $false
                }
            }

            It 'Should configure Encryption settings and certificate permissions' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Set-CertificatePermission -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
            }
        }

        Context 'When ensure is absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $true
                        Ensure          = 'Absent'
                    }
                }

                Mock -CommandName Test-CertificatePermission -MockWith {
                    return $false
                }
            }

            It 'Should configure Encryption settings setting certificate to empty string' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockSetTargetResourceParameters.Ensure = 'Absent'

                    $null = Set-TargetResource @mockSetTargetResourceParameters
                }

                Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -Scope It -Times 1
                Should-Invoke -CommandName Set-CertificatePermission -Exactly -Scope It -Times 0
                Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 1
            }
        }
    }

    Context 'When the certificate has no usable private key' {
        BeforeAll {
            Mock -CommandName Get-EncryptedConnectionSetting -MockWith {
                return @{
                    ForceEncryption = $false
                    Certificate     = ''
                }
            }

            $rsa = [System.Security.Cryptography.RSA]::Create(2048)
            $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=SqlServerDscTest',
                $rsa,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
            )
            $script:mockCertificate = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))

            Mock -CommandName Get-ChildItem -MockWith {
                return $script:mockCertificate
            }

            Mock -CommandName Get-CertificatePrivateKey -MockWith {
                return [PSCustomObject] @{
                    Key = [PSCustomObject] @{
                        UniqueName = ''
                    }
                }
            }

            # The key folders exist, as they do on any machine.
            Mock -CommandName Test-Path -MockWith {
                return $true
            } -ParameterFilter {
                $PathType -ne 'Leaf'
            }

            Mock -CommandName Test-Path -MockWith {
                return $false
            } -ParameterFilter {
                $PathType -eq 'Leaf'
            }

            Mock -CommandName Get-Item
            Mock -CommandName Set-CertificatePermission
            Mock -CommandName Set-EncryptedConnectionSetting
            Mock -CommandName Restart-SqlService
        }

        It 'Should throw the correct error before changing encryption settings, permissions or the service' {
            InModuleScope -Parameters @{
                MockThumbprint = $script:mockCertificate.Thumbprint
            } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockSetTargetResourceParameters.Thumbprint = $MockThumbprint

                $mockErrorMessage = $script:localizedData.PrivateKeyFileNotFound -f $MockThumbprint.ToLower(), ($env:ProgramData + '\Microsoft\Crypto\Keys\')

                $null = { Set-TargetResource @mockSetTargetResourceParameters } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
            }

            Should-Invoke -CommandName Set-EncryptedConnectionSetting -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Get-Item -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Set-CertificatePermission -Exactly -Scope It -Times 0
            Should-Invoke -CommandName Restart-SqlService -Exactly -Scope It -Times 0
        }
    }
}

Describe 'SqlSecureConnection\Test-TargetResource' -Tag 'Test' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            # Default parameters that are used for the It-blocks.
            $script:mockDefaultParameters = @{
                InstanceName = 'INSTANCE'
                Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                ServiceAccount  = 'SqlSvc'
                ForceEncryption = $true
                SuppressRestart = $false
                Ensure          = 'Present'
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            $script:mockTestTargetResourceParameters = $script:mockDefaultParameters.Clone()
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When ForceEncryption is not configured properly' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $false
                        Ensure          = 'Absent'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultTestTargetResource = Test-TargetResource @mockTestTargetResourceParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When Thumbprint is not configured properly' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '987654321'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $true
                        Ensure          = 'Absent'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultTestTargetResource = Test-TargetResource @mockTestTargetResourceParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When certificate permission is not set' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $true
                        Ensure          = 'Absent'
                    }
                }

                Mock -CommandName Test-CertificatePermission -MockWith {
                    return $false
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultTestTargetResource = Test-TargetResource @mockTestTargetResourceParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }

        Context 'When Ensure is Absent' {
            BeforeAll {
                Mock -CommandName Get-TargetResource -MockWith {
                    return @{
                        InstanceName    = 'INSTANCE'
                        Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                        ServiceAccount  = 'SqlSvc'
                        ForceEncryption = $true
                        Ensure          = 'Absent'
                    }
                }
            }

            It 'Should return state as not in desired state' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $resultTestTargetResource = Test-TargetResource @mockTestTargetResourceParameters

                    $resultTestTargetResource | Should-BeFalse
                }
            }
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            Mock -CommandName Get-TargetResource -MockWith {
                return @{
                    InstanceName    = 'INSTANCE'
                    Thumbprint      = '2A11AB1AB1A11111A1111AB111111AB11ABCDEFB'
                    ServiceAccount  = 'SqlSvc'
                    ForceEncryption = $true
                    Ensure          = 'Present'
                }
            }

            Mock -CommandName Test-CertificatePermission -MockWith {
                return $true
            }
        }

        It 'Should return state as in desired state' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $resultTestTargetResource = Test-TargetResource @mockTestTargetResourceParameters

                $resultTestTargetResource | Should-BeTrue
            }
        }
    }
}

Describe 'SqlSecureConnection\Get-EncryptedConnectionSetting' -Tag 'Helper' {
    BeforeAll {
        Mock -CommandName 'Get-ItemProperty' -MockWith {
            return @{
                ForceEncryption = '1'
            }
        } -ParameterFilter {
            $Name -eq 'ForceEncryption'
        }

        Mock -CommandName 'Get-ItemProperty' -MockWith {
            return @{
                Certificate = '12345678'
            }
        } -ParameterFilter {
            $Name -eq 'Certificate'
        }
    }


    Context 'When calling a method that execute successfully' {
        BeforeAll {
            class MockedAccessControl
            {
                [hashtable] $Access = @{
                    IdentityReference = 'Everyone'
                    FileSystemRights  = @{
                        value__ = '131209'
                    }
                }

                [void] AddAccessRule([System.Security.AccessControl.FileSystemAccessRule] $object)
                {
                }
            }

            class MockedGetItem
            {
                [string] $Thumbprint = '1a11ab1ab1a11111a1111ab111111ab11abcdefa'
                [string] $PSPath = 'PathToItem'
                [string] $Path = 'PathToItem'
                [MockedAccessControl] $ACL = [MockedAccessControl]::new()
                [hashtable] $PrivateKey = @{
                    CspKeyContainerInfo = @{
                        UniqueKeyContainerName = 'key'
                    }
                }

                [MockedGetItem] GetAccessControl()
                {
                    return $this
                }
            }

            Mock -CommandName 'Get-SqlEncryptionValue' -MockWith {
                return [MockedGetItem]::new()
            }
        }

        It 'Should return hashtable with ForceEncryption and Certificate' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-EncryptedConnectionSetting -InstanceName 'NamedInstance'

                $result.Certificate | Should-Be '12345678'
                $result.ForceEncryption | Should-Be 1
                $result | Should-HaveType ([Hashtable])
            }
        }
    }

    Context 'When calling a method that executes unsuccesfuly' {
        BeforeAll {
            Mock -CommandName 'Get-SqlEncryptionValue' -MockWith {
                return $null
            }
        }

        It 'Should return null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-EncryptedConnectionSetting -InstanceName 'NamedInstance'

                $result | Should-BeFalsy
            }
        }
    }
}

Describe 'SqlSecureConnection\Set-EncryptedConnectionSetting' -Tag 'Helper' {
    Context 'When calling a method that execute successfully' {
        BeforeAll {
            class MockedAccessControl
            {
                [hashtable] $Access = @{
                    IdentityReference = 'Everyone'
                    FileSystemRights  = @{
                        value__ = '131209'
                    }
                }

                [void] AddAccessRule([System.Security.AccessControl.FileSystemAccessRule] $object)
                {
                }
            }

            class MockedGetItem
            {
                [string] $Thumbprint = '1a11ab1ab1a11111a1111ab111111ab11abcdefa'
                [string] $PSPath = 'PathToItem'
                [string] $Path = 'PathToItem'
                [MockedAccessControl] $ACL = [MockedAccessControl]::new()
                [hashtable] $PrivateKey = @{
                    CspKeyContainerInfo = @{
                        UniqueKeyContainerName = 'key'
                    }
                }

                [MockedGetItem] GetAccessControl()
                {
                    return $this
                }
            }

            Mock -CommandName 'Set-ItemProperty'
            Mock -CommandName 'Get-SqlEncryptionValue' -MockWith {
                return [MockedGetItem]::new()
            }
        }

        It 'Should not throw' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Set-EncryptedConnectionSetting -InstanceName 'NamedInstance' -Thumbprint '12345678' -ForceEncryption $true
            }
        }
    }

    Context 'When calling a method that executes unsuccesfuly' {
        BeforeAll {
            Mock -CommandName 'Set-ItemProperty'
            Mock -CommandName 'Get-SqlEncryptionValue' -MockWith {
                return $null
            }
        }

        It 'Should throw' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = { Set-EncryptedConnectionSetting -InstanceName 'NamedInstance' -Thumbprint '12345678' -ForceEncryption $true } | Should-Throw

                Should-Invoke -CommandName 'Set-ItemProperty' -Times 0
            }
        }
    }
}

Describe 'SqlSecureConnection\Test-CertificatePermission' -Tag 'Helper' {
    BeforeAll {
        class MockedAccessControl
        {
            [hashtable] $Access = @{
                IdentityReference = 'Everyone'
                FileSystemRights  = @{
                    value__ = '131209'
                }
            }

            [void] AddAccessRule([System.Security.AccessControl.FileSystemAccessRule] $object)
            {
            }
        }

        class MockedGetItem
        {
            [string] $Thumbprint = '1a11ab1ab1a11111a1111ab111111ab11abcdefa'
            [string] $PSPath = 'PathToItem'
            [string] $Path = 'PathToItem'
            [MockedAccessControl] $ACL = [MockedAccessControl]::new()
            [hashtable] $PrivateKey = @{
                CspKeyContainerInfo = @{
                    UniqueKeyContainerName = 'key'
                }
            }

            [MockedGetItem] GetAccessControl()
            {
                return $this
            }
        }
    }

    Context 'When calling a method that execute successfully' {
        BeforeAll {
            Mock -CommandName 'Get-CertificateAcl' -MockWith {
                return [MockedGetItem]::new()
            }
        }

        It 'Should return True' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-CertificatePermission -Thumbprint '12345678' -ServiceAccount 'Everyone'

                $result | Should-BeTrue
            }
        }
    }

    Context 'When no permissions were found' {
        BeforeAll {
            Mock -CommandName 'Get-CertificateAcl' -MockWith {
                $mockedItem = [MockedGetItem]::new()
                $mockedItem.ACL = $null
                return $mockedItem
            }
        }

        It 'Should return False' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-CertificatePermission -Thumbprint '12345678' -ServiceAccount 'Everyone'

                $result | Should-BeFalse
            }
        }
    }

    Context 'When the wrong permissions are added' {
        BeforeAll {
            Mock -CommandName 'Get-CertificateAcl' -MockWith {
                $mockedItem = [MockedGetItem]::new()
                $mockedItem.ACL.Access.FileSystemRights.Value__ = 1
                return $mockedItem
            }
        }

        It 'Should return False' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-CertificatePermission -Thumbprint '12345678' -ServiceAccount 'Everyone'

                $result | Should-BeFalse
            }
        }
    }

    Context 'When not permissions are returned' {
        BeforeAll {
            Mock -CommandName 'Get-CertificateAcl' -MockWith {
                return $null
            }
        }

        It 'Should return False' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Test-CertificatePermission -Thumbprint '12345678' -ServiceAccount 'Everyone'

                $result | Should-BeFalse
            }
        }
    }
}

Describe 'SqlSecureConnection\Set-CertificatePermission' -Tag 'Helper' {
    Context 'When calling a method that execute successfully' {
        BeforeAll {
            class MockedAccessControl
            {
                [hashtable] $Access = @{
                    IdentityReference = 'Everyone'
                    FileSystemRights  = @{
                        value__ = '131209'
                    }
                }

                [void] AddAccessRule([System.Security.AccessControl.FileSystemAccessRule] $object)
                {
                }
            }

            class MockedGetItem
            {
                [string] $Thumbprint = '1a11ab1ab1a11111a1111ab111111ab11abcdefa'
                [string] $PSPath = 'PathToItem'
                [string] $Path = 'PathToItem'
                [MockedAccessControl] $ACL = [MockedAccessControl]::new()
                [hashtable] $PrivateKey = @{
                    CspKeyContainerInfo = @{
                        UniqueKeyContainerName = 'key'
                    }
                }

                [MockedGetItem] GetAccessControl()
                {
                    return $this
                }
            }

            Mock -CommandName 'Set-Acl'
            Mock -CommandName 'Get-CertificateAcl' -MockWith {
                return [MockedGetItem]::new()
            }
        }

        It 'Should not throw' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Set-CertificatePermission -Thumbprint '12345678' -ServiceAccount 'Everyone'
            }
        }
    }

    Context 'When calling a method that executes unsuccessfully' {
        BeforeAll {
            Mock -CommandName 'Get-Item' -MockWith {
                return $null
            }

            Mock -CommandName 'Get-ChildItem' -MockWith {
                return $null
            }
        }

        It 'Should throw' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = { Set-CertificatePermission -Thumbprint '12345678' -ServiceAccount 'Everyone' } | Should-Throw
            }
        }
    }
}

Describe 'SqlSecureConnection\Get-CertificateAcl' -Tag 'Helper' {
    Context 'When calling a method that execute successfully' {
        BeforeAll {
            class MockedAccessControl
            {
                [hashtable] $Access = @{
                    IdentityReference = 'Everyone'
                    FileSystemRights  = @{
                        value__ = '131209'
                    }
                }

                [void] AddAccessRule([System.Security.AccessControl.FileSystemAccessRule] $object)
                {
                }
            }

            class MockedGetItem
            {
                [string] $Thumbprint = '1a11ab1ab1a11111a1111ab111111ab11abcdefa'
                [string] $PSPath = 'PathToItem'
                [string] $Path = 'PathToItem'
                [MockedAccessControl] $ACL = [MockedAccessControl]::new()
                [hashtable] $PrivateKey = @{
                    CspKeyContainerInfo = @{
                        UniqueKeyContainerName = 'key'
                    }
                }

                [MockedGetItem] GetAccessControl()
                {
                    return $this
                }
            }

            Mock -CommandName 'Get-ChildItem' -MockWith {
                return [MockedGetItem]::new()
            }

            Mock -CommandName 'Get-Item' -MockWith {
                return [MockedGetItem]::new()
            }

            Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                return [PSCustomObject] @{
                    CspKeyContainerInfo = [PSCustomObject] @{
                        UniqueKeyContainerName = 'key'
                    }
                }
            }

            Mock -CommandName 'Test-Path' -MockWith {
                return $true
            }
        }

        It 'Should not throw' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Get-CertificateAcl -Thumbprint '12345678'
            }
        }
    }

    Context 'When the private key is stored by a legacy cryptographic service provider' {
        BeforeAll {
            $rsa = [System.Security.Cryptography.RSA]::Create(2048)
            $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=SqlServerDscTest',
                $rsa,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
            )
            $script:mockCertificate = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))

            Mock -CommandName 'Get-ChildItem' -MockWith {
                return $script:mockCertificate
            }

            Mock -CommandName 'Get-Item' -MockWith {
                return [PSCustomObject] @{} |
                    Add-Member -MemberType 'ScriptMethod' -Name 'GetAccessControl' -Value {
                        return 'MockedAcl'
                    } -PassThru
            }

            Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                return [PSCustomObject] @{
                    CspKeyContainerInfo = [PSCustomObject] @{
                        UniqueKeyContainerName = 'CspKeyContainerName'
                    }
                }
            }

            Mock -CommandName 'Test-Path' -MockWith {
                return $Path -eq ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\CspKeyContainerName')
            }
        }

        It 'Should return the path to the key in the folder for machine keys' {
            InModuleScope -Parameters @{
                MockThumbprint = $script:mockCertificate.Thumbprint
            } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-CertificateAcl -Thumbprint $MockThumbprint

                $result.Path | Should-BeString -CaseSensitive ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\CspKeyContainerName')
                $result.ACL | Should-BeString -CaseSensitive 'MockedAcl'
            }

            Should-Invoke -CommandName 'Get-Item' -Exactly -ParameterFilter {
                $Path -eq ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\CspKeyContainerName')
            } -Scope It -Times 1
        }
    }

    Context 'When the private key is stored by a CNG key storage provider' {
        BeforeAll {
            $rsa = [System.Security.Cryptography.RSA]::Create(2048)
            $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=SqlServerDscTest',
                $rsa,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
            )
            $script:mockCertificate = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))

            Mock -CommandName 'Get-ChildItem' -MockWith {
                return $script:mockCertificate
            }

            Mock -CommandName 'Get-Item' -MockWith {
                return [PSCustomObject] @{} |
                    Add-Member -MemberType 'ScriptMethod' -Name 'GetAccessControl' -Value {
                        return 'MockedAcl'
                    } -PassThru
            }

            Mock -CommandName 'Test-Path' -MockWith {
                return $Path -eq ($env:ProgramData + '\Microsoft\Crypto\Keys\CngKeyUniqueName')
            }

            Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                return [PSCustomObject] @{
                    Key = [PSCustomObject] @{
                        UniqueName = 'CngKeyUniqueName'
                    }
                }
            }
        }

        It 'Should return the path to the key in the folder for CNG keys' {
            InModuleScope -Parameters @{
                MockThumbprint = $script:mockCertificate.Thumbprint
            } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-CertificateAcl -Thumbprint $MockThumbprint

                $result.Path | Should-BeString -CaseSensitive ($env:ProgramData + '\Microsoft\Crypto\Keys\CngKeyUniqueName')
                $result.ACL | Should-BeString -CaseSensitive 'MockedAcl'
            }

            Should-Invoke -CommandName 'Get-Item' -Exactly -ParameterFilter {
                $Path -eq ($env:ProgramData + '\Microsoft\Crypto\Keys\CngKeyUniqueName')
            } -Scope It -Times 1
        }
    }

    Context 'When the private key is stored by a legacy cryptographic service provider but is returned as a CNG key' {
        BeforeAll {
            $rsa = [System.Security.Cryptography.RSA]::Create(2048)
            $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=SqlServerDscTest',
                $rsa,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
            )
            $script:mockCertificate = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))

            Mock -CommandName 'Get-ChildItem' -MockWith {
                return $script:mockCertificate
            }

            Mock -CommandName 'Get-Item' -MockWith {
                return [PSCustomObject] @{} |
                    Add-Member -MemberType 'ScriptMethod' -Name 'GetAccessControl' -Value {
                        return 'MockedAcl'
                    } -PassThru
            }

            Mock -CommandName 'Test-Path' -MockWith {
                return $Path -eq ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\CngKeyUniqueName')
            }

            Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                return [PSCustomObject] @{
                    Key = [PSCustomObject] @{
                        UniqueName = 'CngKeyUniqueName'
                    }
                }
            }
        }

        It 'Should return the path to the key in the folder for machine keys' {
            InModuleScope -Parameters @{
                MockThumbprint = $script:mockCertificate.Thumbprint
            } -ScriptBlock {
                Set-StrictMode -Version 1.0

                $result = Get-CertificateAcl -Thumbprint $MockThumbprint

                $result.Path | Should-BeString -CaseSensitive ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\CngKeyUniqueName')
                $result.ACL | Should-BeString -CaseSensitive 'MockedAcl'
            }

            Should-Invoke -CommandName 'Get-Item' -Exactly -ParameterFilter {
                $Path -eq ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\CngKeyUniqueName')
            } -Scope It -Times 1
        }
    }

    Context 'When the certificate has no usable private key' {
        BeforeAll {
            $rsa = [System.Security.Cryptography.RSA]::Create(2048)
            $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=SqlServerDscTest',
                $rsa,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
            )
            $script:mockCertificate = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))

            Mock -CommandName 'Get-ChildItem' -MockWith {
                return $script:mockCertificate
            }

            Mock -CommandName 'Get-Item'

            # The key folders exist, as they do on any machine.
            Mock -CommandName 'Test-Path' -MockWith {
                return $true
            } -ParameterFilter {
                $PathType -ne 'Leaf'
            }

            Mock -CommandName 'Test-Path' -MockWith {
                return $false
            } -ParameterFilter {
                $PathType -eq 'Leaf'
            }
        }

        Context 'When the private key is not returned' {
            BeforeAll {
                Mock -CommandName 'Get-CertificatePrivateKey'
            }

            It 'Should throw the correct error and not read the ACL of the key folder' {
                InModuleScope -Parameters @{
                    MockThumbprint = $script:mockCertificate.Thumbprint
                } -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.PrivateKeyFileNotFound -f $MockThumbprint, ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\')

                    $null = { Get-CertificateAcl -Thumbprint $MockThumbprint } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }

                Should-Invoke -CommandName 'Get-Item' -Exactly -Scope It -Times 0
            }

            It 'Should not read the key folder ACL with errors set to Continue' {
                InModuleScope -Parameters @{
                    MockThumbprint = $script:mockCertificate.Thumbprint
                } -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $ErrorActionPreference = 'Continue'
                    $null = { Get-CertificateAcl -Thumbprint $MockThumbprint -ErrorAction 'SilentlyContinue' } | Should-Throw
                }

                Should-Invoke -CommandName 'Get-Item' -Exactly -Scope It -Times 0
            }
        }

        Context 'When the legacy key container name is empty' {
            BeforeAll {
                Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                    return [PSCustomObject] @{
                        CspKeyContainerInfo = [PSCustomObject] @{
                            UniqueKeyContainerName = ''
                        }
                    }
                }
            }

            It 'Should throw the correct error and not read the ACL of the key folder' {
                InModuleScope -Parameters @{
                    MockThumbprint = $script:mockCertificate.Thumbprint
                } -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.PrivateKeyFileNotFound -f $MockThumbprint, ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\')

                    $null = { Get-CertificateAcl -Thumbprint $MockThumbprint } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }

                Should-Invoke -CommandName 'Get-Item' -Exactly -Scope It -Times 0
            }
        }

        Context 'When the CNG key unique name is empty' {
            BeforeAll {
                Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                    return [PSCustomObject] @{
                        Key = [PSCustomObject] @{
                            UniqueName = $null
                        }
                    }
                }
            }

            It 'Should throw the correct error and not read the ACL of the key folder' {
                InModuleScope -Parameters @{
                    MockThumbprint = $script:mockCertificate.Thumbprint
                } -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.PrivateKeyFileNotFound -f $MockThumbprint, ($env:ProgramData + '\Microsoft\Crypto\Keys\')

                    $null = { Get-CertificateAcl -Thumbprint $MockThumbprint } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }

                Should-Invoke -CommandName 'Get-Item' -Exactly -Scope It -Times 0
            }
        }

        Context 'When the key name is set but the key file does not exist' {
            BeforeAll {
                Mock -CommandName 'Get-CertificatePrivateKey' -MockWith {
                    return [PSCustomObject] @{
                        CspKeyContainerInfo = [PSCustomObject] @{
                            UniqueKeyContainerName = 'MissingKeyContainerName'
                        }
                    }
                }
            }

            It 'Should throw the correct error and not read an ACL' {
                InModuleScope -Parameters @{
                    MockThumbprint = $script:mockCertificate.Thumbprint
                } -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $mockErrorMessage = $script:localizedData.PrivateKeyFileNotFound -f $MockThumbprint, ($env:ProgramData + '\Microsoft\Crypto\RSA\MachineKeys\MissingKeyContainerName')

                    $null = { Get-CertificateAcl -Thumbprint $MockThumbprint } | Should-Throw -ExceptionMessage ('*' + $mockErrorMessage)
                }

                Should-Invoke -CommandName 'Get-Item' -Exactly -Scope It -Times 0
            }
        }
    }
}

Describe 'SqlSecureConnection\Get-CertificatePrivateKey' -Tag 'Helper' {
    BeforeAll {
        <#
            A certificate with a real RSA private key whose obsolete property
            PrivateKey behaves like a key stored by a CNG key storage provider:
            it returns $null, or throws. The RSA private key stays available
            through GetRSAPrivateKey().
        #>
        if (-not ('SqlServerDscTestLegacyKeyCertificate' -as [System.Type]))
        {
            $certificateType = @'
#pragma warning disable 618, SYSLIB0057
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

public class SqlServerDscTestLegacyKeyCertificate : X509Certificate2
{
    private bool throwOnPrivateKey;

    public SqlServerDscTestLegacyKeyCertificate(byte[] rawData, bool throwOnPrivateKey) : base(rawData)
    {
        this.throwOnPrivateKey = throwOnPrivateKey;
    }

    public new AsymmetricAlgorithm PrivateKey
    {
        get
        {
            if (this.throwOnPrivateKey)
            {
                throw new CryptographicException("The legacy private key is not available.");
            }

            return null;
        }
    }
}
'@
            if ($PSEdition -eq 'Desktop')
            {
                # The .NET Framework compiler only accepts numeric warning codes.
                $certificateType = $certificateType.Replace(', SYSLIB0057', '')
            }

            Add-Type -TypeDefinition $certificateType
        }
    }

    Context 'When no certificate is passed' {
        It 'Should return $null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                Get-CertificatePrivateKey -Certificate $null | Should-BeNull
            }
        }
    }

    Context 'When the certificate has a private key' {
        It 'Should return the RSA private key' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $rsa = [System.Security.Cryptography.RSA]::Create(2048)
                $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                    'CN=SqlServerDscTest',
                    $rsa,
                    [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                    [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
                )
                $certificate = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))

                $result = Get-CertificatePrivateKey -Certificate $certificate

                $result | Should-HaveType ([System.Security.Cryptography.RSA])
            }
        }
    }

    Context 'When the legacy PrivateKey property returns $null but the RSA private key is available' {
        It 'Should return the RSA private key from GetRSAPrivateKey()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $rsa = [System.Security.Cryptography.RSA]::Create(2048)
                $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                    'CN=SqlServerDscTest',
                    $rsa,
                    [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                    [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
                )
                $certificateWithKey = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))
                $certificate = [SqlServerDscTestLegacyKeyCertificate]::new($certificateWithKey.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx), $false)

                $result = Get-CertificatePrivateKey -Certificate $certificate

                $result | Should-HaveType ([System.Security.Cryptography.RSA])
                [System.Convert]::ToBase64String($result.ExportParameters($false).Modulus) | Should-BeString ([System.Convert]::ToBase64String($rsa.ExportParameters($false).Modulus))
            }
        }
    }

    Context 'When the legacy PrivateKey property throws but the RSA private key is available' {
        It 'Should return the RSA private key from GetRSAPrivateKey()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $rsa = [System.Security.Cryptography.RSA]::Create(2048)
                $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                    'CN=SqlServerDscTest',
                    $rsa,
                    [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                    [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
                )
                $certificateWithKey = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))
                $certificate = [SqlServerDscTestLegacyKeyCertificate]::new($certificateWithKey.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx), $true)

                $result = Get-CertificatePrivateKey -Certificate $certificate

                $result | Should-HaveType ([System.Security.Cryptography.RSA])
                [System.Convert]::ToBase64String($result.ExportParameters($false).Modulus) | Should-BeString ([System.Convert]::ToBase64String($rsa.ExportParameters($false).Modulus))
            }
        }
    }

    Context 'When the certificate has no private key' {
        It 'Should return $null' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $rsa = [System.Security.Cryptography.RSA]::Create(2048)
                $certificateRequest = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
                    'CN=SqlServerDscTest',
                    $rsa,
                    [System.Security.Cryptography.HashAlgorithmName]::SHA256,
                    [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
                )
                $certificateWithKey = $certificateRequest.CreateSelfSigned([System.DateTimeOffset]::Now, [System.DateTimeOffset]::Now.AddDays(1))
                $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($certificateWithKey.RawData)

                Get-CertificatePrivateKey -Certificate $certificate | Should-BeNull
            }
        }
    }
}

Describe 'SqlSecureConnection\Get-SqlEncryptionValue' -Tag 'Helper' {
    BeforeAll {
        class MockedAccessControl
        {
            [hashtable] $Access = @{
                IdentityReference = 'Everyone'
                FileSystemRights  = @{
                    value__ = '131209'
                }
            }

            [void] AddAccessRule([System.Security.AccessControl.FileSystemAccessRule] $object)
            {
            }
        }

        class MockedGetItem
        {
            [string] $Thumbprint = '1a11ab1ab1a11111a1111ab111111ab11abcdefa'
            [string] $PSPath = 'PathToItem'
            [string] $Path = 'PathToItem'
            [MockedAccessControl] $ACL = [MockedAccessControl]::new()
            [hashtable] $PrivateKey = @{
                CspKeyContainerInfo = @{
                    UniqueKeyContainerName = 'key'
                }
            }

            [MockedGetItem] GetAccessControl()
            {
                return $this
            }
        }
    }

    Context 'When calling a method that execute successfully' {
        BeforeAll {
            Mock -CommandName 'Get-ItemProperty' -MockWith {
                return [MockedGetItem]::new()
            }

            Mock -CommandName 'Get-Item' -MockWith {
                return [MockedGetItem]::new()
            }
        }

        It 'Should not throw' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = Get-SqlEncryptionValue -InstanceName 'INSTANCE'
            }
        }
    }

    Context 'When calling a method that execute unsuccessfully' {
        BeforeAll {
            Mock -CommandName 'Get-ItemProperty' -MockWith {
                throw 'Error'
            }

            Mock -CommandName 'Get-Item' -MockWith {
                return [MockedGetItem]::new()
            }
        }

        It 'Should throw with expected message' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = { Get-SqlEncryptionValue -InstanceName 'INSTANCE' } | Should-Throw -ExceptionMessage 'SQL instance ''INSTANCE'' not found on SQL Server.'
            }
        }
    }
}
