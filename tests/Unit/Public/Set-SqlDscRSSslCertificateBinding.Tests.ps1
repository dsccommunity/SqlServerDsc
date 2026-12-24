[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Set-SqlDscRSSslCertificateBinding' {
    Context 'When the operating system language lookup fails for the first configuration' {
        BeforeAll {
            . "$PSScriptRoot/../../TestHelpers/Initialize-ReportingServicesLanguageTest.ps1"

            $commandParameters = @{
                Application     = 'ReportServerWebService'
                CertificateHash = 'AABBCCDD'
                PassThru        = $true
                Force           = $true
            }

            Mock -CommandName Invoke-RsCimMethod
        }

        BeforeEach {
            $mockLookupState = @{ Count = 0 }
        }

        It 'Should report the language error and process the next configuration' {
            $records = @($mockConfigurations | Set-SqlDscRSSslCertificateBinding @commandParameters -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $commandErrors.Count | Should-Be 1
            $commandErrors[0].Exception | Should-BeSame $mockFailure
            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockConfigurations[1]
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $CimInstance.InstanceName -eq 'FailedInstance' }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 2 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'NextInstance' -and $Arguments.Lcid -eq 1053
            }
        }

        It 'Should let a typed catch handle the language error with ErrorAction Stop' {
            $caughtError = $null
            $guardedOutput = @()

            try
            {
                $null = $mockConfigurations |
                    Set-SqlDscRSSslCertificateBinding @commandParameters -ErrorAction 'Stop' -OutVariable guardedOutput
            }
            catch [System.UnauthorizedAccessException]
            {
                $caughtError = $_
            }

            $caughtError.Exception | Should-BeSame $mockFailure
            $guardedOutput.Count | Should-Be 0
            Should-NotInvoke -CommandName Invoke-RsCimMethod
        }
    }

    BeforeDiscovery {
        $bindingFailures = @(
            @{
                FailedMethod = 'ListSSLCertificateBindings'
                ErrorId      = 'GSRSSCB0001'
                Calls        = 'SSRS ListSSLCertificateBindings'
            }
            @{
                FailedMethod = 'RemoveSSLCertificateBindings'
                ErrorId      = 'RSRSSCB0001'
                Calls        = 'SSRS ListSSLCertificateBindings, SSRS RemoveSSLCertificateBindings'
            }
            @{
                FailedMethod = 'CreateSSLCertificateBinding'
                ErrorId      = 'ASRSSCB0001'
                Calls        = 'SSRS ListSSLCertificateBindings, SSRS RemoveSSLCertificateBindings, SSRS CreateSSLCertificateBinding'
            }
        )
    }

    Context 'When <FailedMethod> fails on the first configuration' -ForEach $bindingFailures {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            $mockSecondConfiguration = [PSCustomObject] @{ InstanceName = 'PBIRS' }
            $mockCalls = [System.Collections.Generic.List[System.String]]::new()
            $mockFailure = [System.InvalidOperationException]::new('The CIM method failed.')
            $bindingParameters = @{
                Application     = 'ReportServerWebService'
                CertificateHash = 'AABBCCDD'
                Lcid            = 1033
                Force           = $true
                PassThru        = $true
            }

            Mock -CommandName Invoke-RsCimMethod -MockWith {
                $mockCalls.Add("$($CimInstance.InstanceName) $MethodName")

                if ($CimInstance.InstanceName -eq 'SSRS' -and $MethodName -eq $FailedMethod)
                {
                    throw $mockFailure
                }

                if ($MethodName -eq 'ListSSLCertificateBindings')
                {
                    return [PSCustomObject] @{
                        Application     = @('ReportServerWebService')
                        CertificateHash = @('11223344')
                        IPAddress       = @('0.0.0.0')
                        Port            = @(443)
                    }
                }
            }
        }

        BeforeEach {
            $mockCalls.Clear()
        }

        It 'Should report the error and return no configuration' {
            $records = @(Set-SqlDscRSSslCertificateBinding @bindingParameters -Configuration $mockConfiguration -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 0
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].FullyQualifiedErrorId | Should-Be "$ErrorId,Set-SqlDscRSSslCertificateBinding"
            $commandErrors[0].TargetObject | Should-BeSame $mockConfiguration
            $commandErrors[0].Exception.GetType() | Should-Be ([System.Exception])
            $commandErrors[0].Exception.InnerException | Should-BeSame $mockFailure
            ($mockCalls -join ', ') | Should-Be $Calls
        }

        It 'Should let the caller catch the error with ErrorAction Stop' {
            $caughtError = $null
            $configurationOutput = [System.Collections.Generic.List[System.Object]]::new()

            try
            {
                $mockConfiguration, $mockSecondConfiguration |
                    Set-SqlDscRSSslCertificateBinding @bindingParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $configurationOutput.Add($_) }
            }
            catch [System.Exception]
            {
                $caughtError = $_
            }

            $configurationOutput.Count | Should-Be 0
            $caughtError.FullyQualifiedErrorId | Should-Be "$ErrorId,Set-SqlDscRSSslCertificateBinding"
            $caughtError.Exception.InnerException | Should-BeSame $mockFailure
            ($mockCalls -join ', ') | Should-Be $Calls
        }

        It 'Should replace the binding on the second configuration' {
            $records = @($mockConfiguration, $mockSecondConfiguration | Set-SqlDscRSSslCertificateBinding @bindingParameters -ErrorAction 'Continue' 2>&1)
            $commandErrors, $result = $records.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'Split')

            $result.Count | Should-Be 1
            $result[0] | Should-BeSame $mockSecondConfiguration
            $commandErrors.Count | Should-Be 1
            $commandErrors[0].FullyQualifiedErrorId | Should-Be "$ErrorId,Set-SqlDscRSSslCertificateBinding"
            $expectedCalls = "$Calls, PBIRS ListSSLCertificateBindings, PBIRS RemoveSSLCertificateBindings, PBIRS CreateSSLCertificateBinding"
            ($mockCalls -join ', ') | Should-Be $expectedCalls
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $CimInstance.InstanceName -eq 'PBIRS' -and $MethodName -eq 'CreateSSLCertificateBinding' -and
                    $Arguments.Application -eq 'ReportServerWebService' -and $Arguments.CertificateHash -eq 'aabbccdd' -and
                    $Arguments.IPAddress -eq '0.0.0.0' -and $Arguments.Port -eq 443 -and $Arguments.Lcid -eq 1033
            }
        }
    }

    BeforeAll {
        Mock -CommandName Get-OperatingSystem -MockWith {
            return [PSCustomObject] @{
                OSLanguage = 1033
            }
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Set-SqlDscRSSslCertificateBinding').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Set-SqlDscRSSslCertificateBinding'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-Configuration] <Object> [-Application] <string> [-CertificateHash] <string> [[-IPAddress] <string>] [[-Port] <int>] [[-Lcid] <int>] [-PassThru] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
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
                MockCommandName                = 'Set-SqlDscRSSslCertificateBinding'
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

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'Set-SqlDscRSSslCertificateBinding').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
            @{
                MockCommandName    = 'Set-SqlDscRSSslCertificateBinding'
                MockParameterName  = 'Application'
                MockExpectedValues = @('ReportServerWebService', 'ReportServerWebApp', 'ReportManager')
            }
        ) {
            $mockValidateSet = (Get-Command -Name $MockCommandName).Parameters[$MockParameterName].Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

            Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'Set-SqlDscRSSslCertificateBinding').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.Management.Infrastructure.CimInstance')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }

    Context 'When the CIM listing is empty' {
        BeforeAll {
            $mockConfiguration = [PSCustomObject] @{ InstanceName = 'SSRS' }
            $commandParameters = @{
                Configuration   = $mockConfiguration
                Lcid            = 1031
                Force           = $true
                PassThru        = $true
                Application     = 'ReportServerWebService'
                CertificateHash = 'AABBCCDD'
            }

            Mock -CommandName Invoke-RsCimMethod
            Mock -CommandName Invoke-RsCimMethod -ParameterFilter { $MethodName -eq 'ListSSLCertificateBindings' } -MockWith {
                return [PSCustomObject] @{
                    HRESULT         = 0
                    Application     = @()
                    CertificateHash = @()
                    IPAddress       = @()
                    Port            = @()
                }
            }
        }

        It 'Should add the requested binding and return the configuration' {
            $result = Set-SqlDscRSSslCertificateBinding @commandParameters

            $result | Should-BeSame $mockConfiguration
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $MethodName -eq 'ListSSLCertificateBindings' -and $Arguments.Lcid -eq 1031
            }
            Should-Invoke -CommandName Invoke-RsCimMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $MethodName -eq 'CreateSSLCertificateBinding' -and $Arguments.Lcid -eq 1031
            }
            Should-NotInvoke -CommandName Get-OperatingSystem
            Should-NotInvoke -CommandName Invoke-RsCimMethod -ParameterFilter { $MethodName -eq 'RemoveSSLCertificateBindings' }
        }
    }

    Context 'When setting SSL certificate binding and different binding exists' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @(
                    [PSCustomObject] @{
                        CertificateHash = 'oldcerthash'
                        Application = 'ReportServerWebService'
                        IPAddress = '0.0.0.0'
                        Port = 443
                    }
                )
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should remove existing and add new SSL certificate binding' {
            $mockCimInstance | Set-SqlDscRSSslCertificateBinding -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -Confirm:$false

            Should-Invoke -CommandName Remove-SqlDscRSSslCertificateBinding -Exactly -Times 1
            Should-Invoke -CommandName Add-SqlDscRSSslCertificateBinding -Exactly -Times 1
        }
    }

    Context 'When binding is already in desired state' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @(
                    [PSCustomObject] @{
                        CertificateHash = 'aabbccdd'
                        Application = 'ReportServerWebService'
                        IPAddress = '0.0.0.0'
                        Port = 443
                    }
                )
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should return the configuration without writes' {
            $result = $mockCimInstance | Set-SqlDscRSSslCertificateBinding -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -Force -PassThru

            $result | Should-BeSame $mockCimInstance
            Should-NotInvoke -CommandName Add-SqlDscRSSslCertificateBinding
            Should-NotInvoke -CommandName Remove-SqlDscRSSslCertificateBinding
        }
    }

    Context 'When using PassThru' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @()
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should return the configuration CIM instance' {
            $result = $mockCimInstance | Set-SqlDscRSSslCertificateBinding -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -PassThru -Confirm:$false

            $result | Should-BeTruthy
            $result.InstanceName | Should-Be 'SSRS'
        }
    }

    Context 'When using Force' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @()
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should set SSL certificate binding without confirmation' {
            $mockCimInstance | Set-SqlDscRSSslCertificateBinding -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -Force

            Should-Invoke -CommandName Add-SqlDscRSSslCertificateBinding -Exactly -Times 1
        }
    }

    Context 'When using WhatIf' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @()
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should not add or remove any bindings' {
            $mockCimInstance | Set-SqlDscRSSslCertificateBinding -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -WhatIf

            Should-Invoke -CommandName Add-SqlDscRSSslCertificateBinding -Exactly -Times 0
            Should-Invoke -CommandName Remove-SqlDscRSSslCertificateBinding -Exactly -Times 0
        }
    }

    Context 'When passing configuration as parameter' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @()
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should set SSL certificate binding' {
            Set-SqlDscRSSslCertificateBinding -Configuration $mockCimInstance -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -Confirm:$false

            Should-Invoke -CommandName Get-SqlDscRSSslCertificateBinding -Exactly -Times 1
        }
    }

    Context 'When using custom IP address and port' {
        BeforeAll {
            $mockCimInstance = [PSCustomObject] @{
                InstanceName = 'SSRS'
            }

            Mock -CommandName Get-SqlDscRSSslCertificateBinding -MockWith {
                return @()
            }

            Mock -CommandName Add-SqlDscRSSslCertificateBinding
            Mock -CommandName Remove-SqlDscRSSslCertificateBinding
        }

        It 'Should use custom IP address and port' {
            $mockCimInstance | Set-SqlDscRSSslCertificateBinding -Application 'ReportServerWebService' -CertificateHash 'AABBCCDD' -IPAddress '192.168.1.1' -Port 8443 -Confirm:$false

            Should-Invoke -CommandName Add-SqlDscRSSslCertificateBinding -Exactly -ParameterFilter {
                $IPAddress -eq '192.168.1.1' -and $Port -eq 8443
            } -Times 1
        }
    }
}
