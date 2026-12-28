[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

# cSpell:ignore MSRS NTLM
Describe 'Get-SqlDscRSConfigFile' {
    BeforeAll {
        $mockRegistryPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSRS13.SSRS\Setup'

        Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
            return @{
                InstanceName = $InstanceName
                InstanceId   = 'MSRS13.SSRS'
            }
        }

        Mock -CommandName Get-RegistryPropertyValue -MockWith {
            throw [System.UnauthorizedAccessException]::new('Unexpected registry read')
        }
    }

    Context 'When Test-Path fails' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscRSConfigFile -Path 'rsreportserver.config' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When the RsConfigFilePath registry read fails' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw [System.UnauthorizedAccessException]::new('Access denied')
            } -ParameterFilter {
                $Name -eq 'RsConfigFilePath'
            }

            Mock -CommandName Get-Content
        }

        It 'Should preserve the read failure and skip Get-Content' {
            $null = { Get-SqlDscRSConfigFile -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Access denied'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-Content
        }

        It 'Should pass the original exception with ErrorAction Stop' {
            $mockOutput = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                Get-SqlDscRSConfigFile -InstanceName 'SSRS' -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockOutput.Add($_) }
            } | Should-Throw -ExceptionType ([System.UnauthorizedAccessException])

            $mockError.Exception.Message | Should-Be 'Access denied'
            $mockOutput.Count | Should-Be 0

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'RsConfigFilePath'
            }

            Should-NotInvoke -CommandName Get-Content
        }
    }

    Context 'When parameter validation' {
        It 'Should have exactly three parameter sets' {
            (Get-Command -Name 'Get-SqlDscRSConfigFile').ParameterSets.Count | Should-Be 3
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSConfigFile'
                MockParameterSetName   = 'ByInstanceName'
                MockExpectedParameters = '-InstanceName <string> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSConfigFile'
                MockParameterSetName   = 'ByConfiguration'
                MockExpectedParameters = '-SetupConfiguration <Object> [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'Get-SqlDscRSConfigFile'
                MockParameterSetName   = 'ByPath'
                MockExpectedParameters = '-Path <string> [<CommonParameters>]'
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

        It 'Should use ByInstanceName as the default parameter set' {
            (Get-Command -Name 'Get-SqlDscRSConfigFile').DefaultParameterSet | Should-Be 'ByInstanceName'
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'Get-SqlDscRSConfigFile'
                MockParameterSetName           = 'ByInstanceName'
                MockExpectedPipelineParameters = @()
            }
            @{
                MockCommandName                = 'Get-SqlDscRSConfigFile'
                MockParameterSetName           = 'ByConfiguration'
                MockExpectedPipelineParameters = @('SetupConfiguration')
            }
            @{
                MockCommandName                = 'Get-SqlDscRSConfigFile'
                MockParameterSetName           = 'ByPath'
                MockExpectedPipelineParameters = @()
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSConfigFile').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Xml.XmlDocument') -IgnoreOrder
        }
    }

    Context 'When using InstanceName parameter and the instance is found' {
        BeforeAll {
            $mockConfigFilePath = 'C:\Program Files\SSRS\SSRS\ReportServer\RSReportServer.config'
            $mockConfigXmlContent = @'
<?xml version="1.0" encoding="utf-8"?>
<Configuration>
    <Dsn>TestDsn</Dsn>
    <ConnectionType>Default</ConnectionType>
    <InstanceId>MSRS13.SSRS</InstanceId>
    <Service>
        <IsSchedulingService>True</IsSchedulingService>
        <IsNotificationService>True</IsNotificationService>
    </Service>
    <Authentication>
        <AuthenticationTypes>
            <RSWindowsNTLM/>
        </AuthenticationTypes>
    </Authentication>
</Configuration>
'@

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockConfigFilePath
            } -ParameterFilter {
                $Path -eq $mockRegistryPath -and $Name -eq 'RsConfigFilePath' -and $AllowMissing
            }

            Mock -CommandName Get-Content -MockWith {
                return $mockConfigXmlContent
            }
        }

        It 'Should return the configuration file as an XML object' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'SSRS'

            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
            $result.Configuration.Dsn | Should-Be 'TestDsn'
            $result.Configuration.InstanceId | Should-Be 'MSRS13.SSRS'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-Content -Exactly -Scope It -Times 1
        }

        It 'Should allow accessing nested XML elements' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'SSRS'

            $result.Configuration.Service.IsSchedulingService | Should-Be 'True'
            # Self-closing XML elements exist as empty string, so check with SelectSingleNode
            $result.SelectSingleNode('//Authentication/AuthenticationTypes/RSWindowsNTLM') | Should-BeTruthy
        }
    }

    Context 'When using InstanceName parameter and the instance is not found' {
        BeforeAll {
            Mock -CommandName Get-SqlDscInstalledInstance
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfigFile -InstanceName 'NonExistent' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCF0001*'

            Should-NotInvoke -CommandName Get-RegistryPropertyValue

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When using InstanceName parameter and the ConfigFilePath is empty' {
        BeforeAll {
            Mock -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Name -eq 'RsConfigFilePath'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfigFile -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCF0002*'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
        }
    }

    Context 'When using InstanceName parameter and reading the file fails' {
        BeforeAll {
            $mockConfigFilePath = 'C:\Program Files\SSRS\SSRS\ReportServer\RSReportServer.config'

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockConfigFilePath
            } -ParameterFilter {
                $Path -eq $mockRegistryPath -and $Name -eq 'RsConfigFilePath' -and $AllowMissing
            }

            Mock -CommandName Get-Content -MockWith {
                throw 'Access denied'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfigFile -InstanceName 'SSRS' } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCF0003*'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-Content -Exactly -Scope It -Times 1
        }
    }

    Context 'When using SetupConfiguration parameter via pipeline' {
        BeforeAll {
            $mockConfigFilePath = 'C:\Program Files\SSRS\SSRS\ReportServer\RSReportServer.config'
            $mockConfigXmlContent = @'
<?xml version="1.0" encoding="utf-8"?>
<Configuration>
    <Dsn>TestDsn</Dsn>
    <InstanceId>MSRS13.SSRS</InstanceId>
</Configuration>
'@

            $mockSetupConfiguration = [PSCustomObject]@{
                InstanceName   = 'SSRS'
                InstallFolder  = 'C:\Program Files\SSRS'
                ConfigFilePath = $mockConfigFilePath
                ServiceName    = 'SQLServerReportingServices'
            }

            Mock -CommandName Get-Content -MockWith {
                return $mockConfigXmlContent
            }
        }

        It 'Should return the configuration file for piped SetupConfiguration' {
            $result = $mockSetupConfiguration | Get-SqlDscRSConfigFile

            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration.Dsn | Should-Be 'TestDsn'

            Should-Invoke -CommandName Get-Content -Exactly -Scope It -Times 1
        }

        It 'Should work with SetupConfiguration parameter passed directly' {
            $result = Get-SqlDscRSConfigFile -SetupConfiguration $mockSetupConfiguration

            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration.InstanceId | Should-Be 'MSRS13.SSRS'

            Should-Invoke -CommandName Get-Content -Exactly -Scope It -Times 1
        }
    }

    Context 'When using SetupConfiguration parameter and ConfigFilePath is empty' {
        BeforeAll {
            $mockSetupConfiguration = [PSCustomObject]@{
                InstanceName   = 'SSRS'
                InstallFolder  = 'C:\Program Files\SSRS'
                ConfigFilePath = $null
                ServiceName    = 'SQLServerReportingServices'
            }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfigFile -SetupConfiguration $mockSetupConfiguration } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCF0002*'
        }
    }

    Context 'When using Path parameter and the file exists' {
        BeforeAll {
            $mockConfigFilePath = 'C:\Backup\RSReportServer.config'
            $mockConfigXmlContent = @'
<?xml version="1.0" encoding="utf-8"?>
<Configuration>
    <Dsn>BackupDsn</Dsn>
    <InstanceId>MSRS13.BACKUP</InstanceId>
</Configuration>
'@

            Mock -CommandName Test-Path -MockWith {
                return $true
            } -ParameterFilter { $Path -eq $mockConfigFilePath }

            Mock -CommandName Get-Content -MockWith {
                return $mockConfigXmlContent
            }
        }

        It 'Should return the configuration file from the specified path' {
            $result = Get-SqlDscRSConfigFile -Path $mockConfigFilePath

            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration.Dsn | Should-Be 'BackupDsn'
            $result.Configuration.InstanceId | Should-Be 'MSRS13.BACKUP'

            Should-Invoke -CommandName Test-Path -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-Content -Exactly -Scope It -Times 1
        }
    }

    Context 'When using Path parameter and the file does not exist' {
        BeforeAll {
            $mockConfigFilePath = 'C:\NonExistent\RSReportServer.config'

            Mock -CommandName Test-Path -MockWith {
                return $false
            } -ParameterFilter { $Path -eq $mockConfigFilePath }
        }

        It 'Should throw a terminating error' {
            $null = { Get-SqlDscRSConfigFile -Path $mockConfigFilePath } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'GSRSCF0004*'

            Should-Invoke -CommandName Test-Path -Exactly -Scope It -Times 1
        }
    }

    # cSpell: ignore PBIRS
    Context 'When getting configuration file for Power BI Report Server' {
        BeforeAll {
            $mockConfigFilePath = 'C:\Program Files\PBIRS\PBIRS\ReportServer\RSReportServer.config'
            $mockConfigXmlContent = @'
<?xml version="1.0" encoding="utf-8"?>
<Configuration>
    <Dsn>PBIRSDsn</Dsn>
    <InstanceId>PBIRS</InstanceId>
    <Service>
        <IsDataModelRefreshService>True</IsDataModelRefreshService>
    </Service>
</Configuration>
'@

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceId = 'PBIRS' }
            } -ParameterFilter {
                $InstanceName -eq 'PBIRS' -and $ServiceType -eq 'ReportingServices'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockConfigFilePath
            } -ParameterFilter {
                $Path -like '*\PBIRS\Setup' -and $Name -eq 'RsConfigFilePath' -and $AllowMissing
            }

            Mock -CommandName Get-Content -MockWith {
                return $mockConfigXmlContent
            }
        }

        It 'Should return the configuration file for PBIRS' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'PBIRS'

            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration.Dsn | Should-Be 'PBIRSDsn'
            $result.Configuration.InstanceId | Should-Be 'PBIRS'
            $result.Configuration.Service.IsDataModelRefreshService | Should-Be 'True'

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-Content -Exactly -Scope It -Times 1
        }
    }

    Context 'When using XPath queries on the returned XML' {
        BeforeAll {
            $mockConfigFilePath = 'C:\Program Files\SSRS\SSRS\ReportServer\RSReportServer.config'
            $mockConfigXmlContent = @'
<?xml version="1.0" encoding="utf-8"?>
<Configuration>
    <Extensions>
        <Delivery>
            <Extension Name="Report Server FileShare" Type="Microsoft.ReportingServices.FileShareDeliveryProvider.FileShareProvider"/>
            <Extension Name="Report Server Email" Type="Microsoft.ReportingServices.EmailDeliveryProvider.EmailProvider"/>
        </Delivery>
        <Render>
            <Extension Name="PDF" Type="Microsoft.ReportingServices.Rendering.ImageRenderer.PDFRenderer"/>
            <Extension Name="EXCEL" Type="Microsoft.ReportingServices.Rendering.ExcelRenderer.ExcelRenderer"/>
        </Render>
    </Extensions>
</Configuration>
'@

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return $mockConfigFilePath
            } -ParameterFilter {
                $Path -eq $mockRegistryPath -and $Name -eq 'RsConfigFilePath' -and $AllowMissing
            }

            Mock -CommandName Get-Content -MockWith {
                return $mockConfigXmlContent
            }
        }

        It 'Should support SelectSingleNode XPath queries' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'SSRS'

            $pdfExtension = $result.SelectSingleNode('//Extension[@Name="PDF"]')

            $pdfExtension | Should-BeTruthy
            $pdfExtension.Name | Should-Be 'PDF'
        }

        It 'Should support SelectNodes XPath queries' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'SSRS'

            $extensions = $result.SelectNodes('//Extension[@Name]')

            $extensions.Count | Should-Be 4
            ($extensions | ForEach-Object { $_.Name }) | Should-ContainCollection 'PDF'
            ($extensions | ForEach-Object { $_.Name }) | Should-ContainCollection 'Report Server Email'
        }
    }
}
