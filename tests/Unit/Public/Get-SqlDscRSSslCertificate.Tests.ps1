[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSSslCertificate' {
    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSSslCertificate').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSSslCertificate'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [<CommonParameters>]'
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

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscRSSslCertificate'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('Configuration')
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
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSSslCertificate').OutputType.Name)
            $mockExpectedOutputTypes = @('System.Management.Automation.PSCustomObject')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When getting SSL certificates successfully' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    CertName        = @('Certificate1', 'Certificate2')
                    HostName        = @('server1.domain.com', 'server2.domain.com')
                    CertificateHash = @('AABBCCDD', 'EEFFAABB')
                    Length          = 2
                }
            }
        }

        It 'Should return SSL certificates with correct properties' {
            $result = $mockCimInstance | Get-SqlDscRSSslCertificate

            $result | Should-BeCollection -Count 2
            $result[0].CertificateName | Should-Be 'Certificate1'
            $result[0].HostName | Should-Be 'server1.domain.com'
            $result[0].CertificateHash | Should-Be 'AABBCCDD'
            $result[1].CertificateName | Should-Be 'Certificate2'
            $result[1].HostName | Should-Be 'server2.domain.com'
            $result[1].CertificateHash | Should-Be 'EEFFAABB'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'ListSSLCertificates' -and
                $null -eq $Arguments
            } -Times 1
        }
    }

    Context 'When there are no SSL certificates' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    CertName        = @()
                    HostName        = @()
                    CertificateHash = @()
                    Length          = 0
                }
            }
        }

        It 'Should return an empty result' {
            $result = $mockCimInstance | Get-SqlDscRSSslCertificate

            $result | Should-BeFalsy

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When CIM method fails' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                throw 'Method ListSSLCertificates() failed with an error.'
            }
        }

        It 'Should throw a terminating error' {
            $null = { $mockCimInstance | Get-SqlDscRSSslCertificate } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSSC0001,Get-SqlDscRSSslCertificate'
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    CertName        = @('Certificate1')
                    HostName        = @('server1.domain.com')
                    CertificateHash = @('AABBCCDD')
                    Length          = 1
                }
            }
        }

        It 'Should get SSL certificates' {
            $result = Get-SqlDscRSSslCertificate -Configuration $mockCimInstance

            $result | Should-BeCollection -Count 1

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1
        }
    }

    Context 'When getting SSL certificates for Power BI Report Server' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'PBIRS'
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                return @{
                    CertName        = @('PBIRS Certificate')
                    HostName        = @('pbirs.domain.com')
                    CertificateHash = @('11223344')
                    Length          = 1
                }
            }
        }

        It 'Should return SSL certificates without passing Lcid argument' {
            $result = $mockCimInstance | Get-SqlDscRSSslCertificate

            $result | Should-BeCollection -Count 1
            $result[0].CertificateName | Should-Be 'PBIRS Certificate'
            $result[0].HostName | Should-Be 'pbirs.domain.com'
            $result[0].CertificateHash | Should-Be '11223344'

            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -ParameterFilter {
                $MethodName -eq 'ListSSLCertificates' -and
                $null -eq $Arguments
            } -Times 1
        }
    }
}
