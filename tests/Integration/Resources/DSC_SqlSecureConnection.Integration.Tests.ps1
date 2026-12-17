[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    try
    {
        if (-not (Get-Module -Name 'DscResource.Test'))
        {
            # Assumes dependencies have been resolved, so if this module is not available, run 'noop' task.
            if (-not (Get-Module -Name 'DscResource.Test' -ListAvailable))
            {
                # Redirect all streams to $null, except the error stream (stream 2)
                & "$PSScriptRoot/../../../build.ps1" -Tasks 'noop' 3>&1 4>&1 5>&1 6>&1 > $null
            }

            # If the dependencies have not been resolved, this will throw an error.
            Import-Module -Name 'DscResource.Test' -Force -ErrorAction 'Stop'
        }
    }
    catch [System.IO.FileNotFoundException]
    {
        throw 'DscResource.Test module dependency not found. Please run ".\build.ps1 -ResolveDependency -Tasks noop" first.'
    }

    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = 'SqlSecureConnection'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '..\..\TestHelpers\CommonTestHelper.psm1')

    # Need to define the variables here which will be used in Pester Run.
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlSecureConnection'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Integration'

    <#
        This will create a new self signed certificate an write the path to the new
        certificate in the environment variable 'SqlPrivateCertificatePath', and its
        thumbprint to the environment variable 'SqlCertificateThumbprint'
    #>
    $null = New-SQLSelfSignedCertificate -Verbose
    $mockSqlPrivateKeyPassword = ConvertTo-SecureString -String '1234' -AsPlainText -Force
    Import-PfxCertificate -FilePath $env:SqlPrivateCertificatePath -Password $mockSqlPrivateKeyPassword -Exportable -CertStoreLocation 'Cert:\LocalMachine\Root'
    Import-PfxCertificate -FilePath $env:SqlPrivateCertificatePath -Password $mockSqlPrivateKeyPassword -Exportable -CertStoreLocation 'Cert:\LocalMachine\My'

    $configFile = Join-Path -Path $PSScriptRoot -ChildPath "$($script:dscResourceName).config.ps1"
    . $configFile
}

AfterAll {
    Restore-TestEnvironment -TestEnvironment $script:testEnvironment

    Get-Module -Name 'CommonTestHelper' -All | Remove-Module -Force
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddSecureConnection_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath                 = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData          = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Thumbprint | Should-Be $env:SqlCertificateThumbprint
            $resourceCurrentState.ForceEncryption | Should-BeTrue
            $resourceCurrentState.ServerName | Should-Be 'localhost'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveSecureConnection_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & $configurationName @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Thumbprint | Should-Be 'Empty'
            $resourceCurrentState.ForceEncryption | Should-BeFalse
            $resourceCurrentState.ServerName | Should-Be 'localhost'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    BeforeDiscovery {
        $keyStorageTestCases = @(
            @{
                KeyStorageName = 'a legacy CSP (AT_KEYEXCHANGE)'
                ProviderName   = 'Microsoft Enhanced RSA and AES Cryptographic Provider'
                KeySpec        = 'KeyExchange'
            }
            @{
                KeyStorageName = 'the CNG Microsoft Software Key Storage Provider'
                ProviderName   = 'Microsoft Software Key Storage Provider'
                KeySpec        = 'None'
            }
        )
    }

    <#
        These tests run on SQL Server 2019 and later, as that is the scope
        requested in the review of issue #2087.
    #>
    Context 'When the private key of the certificate is stored by <KeyStorageName>' -ForEach $keyStorageTestCases -Skip:$(if ($env:TEST_CONFIGURATION -in @('Integration_SQL2016', 'Integration_SQL2017')) { $true } else { $false }) {
        BeforeAll {
            # Reset so that a value from a previous test case is never used.
            $script:keyStorageCertificate = $null
            $script:keyStorageSecureConnectionRemoved = $false

            # The configurations read the thumbprint from the configuration data.
            $script:originalThumbprint = $ConfigurationData.AllNodes[0].Thumbprint

            $newSelfSignedCertificateParameters = @{
                Type              = 'SSLServerAuthentication'
                DnsName           = @($env:COMPUTERNAME, 'localhost')
                FriendlyName      = 'SqlServerDsc integration test ({0})' -f $ProviderName
                Provider          = $ProviderName
                KeySpec           = $KeySpec
                KeyAlgorithm      = 'RSA'
                KeyLength         = 2048
                KeyUsage          = @('KeyEncipherment', 'DigitalSignature')
                KeyExportPolicy   = 'Exportable'
                HashAlgorithm     = 'SHA256'
                NotAfter          = (Get-Date).AddDays(7)
                CertStoreLocation = 'Cert:\LocalMachine\My'
                ErrorAction       = 'Stop'
            }

            $script:keyStorageCertificate = New-SelfSignedCertificate @newSelfSignedCertificateParameters

            # Trust the certificate so that the client can validate it.
            $publicCertificatePath = Join-Path -Path $TestDrive -ChildPath ('{0}.cer' -f $script:keyStorageCertificate.Thumbprint)

            $null = Export-Certificate -Cert $script:keyStorageCertificate -FilePath $publicCertificatePath -Force -ErrorAction 'Stop'
            $null = Import-Certificate -FilePath $publicCertificatePath -CertStoreLocation 'Cert:\LocalMachine\Root' -ErrorAction 'Stop'

            $ConfigurationData.AllNodes[0].Thumbprint = $script:keyStorageCertificate.Thumbprint

            <#
                Connects over TCP with encryption and certificate validation
                (TrustServerCertificate=False), so the connection fails unless
                SQL Server presents a certificate that the client trusts and
                that matches the computer name. The sa password is set by the
                DSC_SqlSetup integration test configuration.
            #>
            $script:keyStorageConnectionString = 'Data Source=tcp:{0}\{1};User ID=sa;Password=P@ssw0rd1;Database=master;Encrypt=True;TrustServerCertificate=False;Connect Timeout=30;' -f $env:COMPUTERNAME, $ConfigurationData.AllNodes[0].InstanceName

            function Invoke-KeyStorageTestQuery
            {
                [CmdletBinding()]
                param
                (
                    [Parameter(Mandatory = $true)]
                    [System.String]
                    $Query
                )

                $sqlConnection = New-Object -TypeName 'System.Data.SqlClient.SqlConnection' -ArgumentList $script:keyStorageConnectionString
                $sqlCommand = New-Object -TypeName 'System.Data.SqlClient.SqlCommand' -ArgumentList @($Query, $sqlConnection)
                $sqlDataAdapter = New-Object -TypeName 'System.Data.SqlClient.SqlDataAdapter' -ArgumentList $sqlCommand
                $sqlDataSet = New-Object -TypeName 'System.Data.DataSet'

                try
                {
                    $sqlConnection.Open()
                    $null = $sqlDataAdapter.Fill($sqlDataSet)
                }
                finally
                {
                    $sqlConnection.Dispose()
                }

                return $sqlDataSet.Tables[0].Rows
            }
        }

        AfterAll {
            $ConfigurationData.AllNodes[0].Thumbprint = $script:originalThumbprint

            if ($script:keyStorageCertificate)
            {
                $instanceName = $ConfigurationData.AllNodes[0].InstanceName

                if (-not $script:keyStorageSecureConnectionRemoved)
                {
                    <#
                        The remove configuration did not complete, for example
                        because SQL Server did not start with the certificate.
                        Clear the certificate and force encryption directly in
                        the registry and start the instance again, so that the
                        test files that run after this one have a working
                        instance.
                    #>
                    Write-Warning -Message ('The secure connection was not removed by the configuration, removing it from the registry and restarting the instance ''{0}''.' -f $instanceName)

                    $instanceId = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL' -Name $instanceName -ErrorAction 'Continue').$instanceName
                    $superSocketNetLibPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\MSSQLServer\SuperSocketNetLib' -f $instanceId

                    Set-ItemProperty -Path $superSocketNetLibPath -Name 'Certificate' -Value '' -ErrorAction 'Continue'
                    Set-ItemProperty -Path $superSocketNetLibPath -Name 'ForceEncryption' -Value 0 -ErrorAction 'Continue'

                    # Restart-Service also starts a stopped service.
                    Restart-Service -Name ('MSSQL${0}' -f $instanceName) -Force -ErrorAction 'Continue'
                    Start-Service -Name ('SQLAgent${0}' -f $instanceName) -ErrorAction 'Continue'
                }

                $thumbprint = $script:keyStorageCertificate.Thumbprint

                Remove-Item -Path ('Cert:\LocalMachine\My\{0}' -f $thumbprint) -DeleteKey -ErrorAction 'Continue'
                Remove-Item -Path ('Cert:\LocalMachine\Root\{0}' -f $thumbprint) -ErrorAction 'Continue'
            }
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should have created the certificate with the private key stored by the expected provider' {
            $certificate = Get-Item -Path ('Cert:\LocalMachine\My\{0}' -f $script:keyStorageCertificate.Thumbprint) -ErrorAction 'Stop'

            $certificate.HasPrivateKey | Should-BeTrue

            if ($KeySpec -eq 'KeyExchange')
            {
                $certificate.PrivateKey.CspKeyContainerInfo.ProviderName | Should-Be $ProviderName
                $certificate.PrivateKey.CspKeyContainerInfo.KeyNumber.ToString() | Should-Be 'Exchange'
            }
            else
            {
                $privateKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($certificate)

                $privateKey | Should-HaveType ([System.Security.Cryptography.RSACng])
                $privateKey.Key.Provider.Provider | Should-Be $ProviderName
            }
        }

        It 'Should compile and apply the MOF that adds the secure connection without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & "$($script:dscResourceName)_AddSecureConnection_Config" @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }

        It 'Should have set the resource and all the parameters should match' {
            $currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'

            $resourceCurrentState = $currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq "$($script:dscResourceName)_AddSecureConnection_Config" `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Thumbprint | Should-Be $script:keyStorageCertificate.Thumbprint
            $resourceCurrentState.ForceEncryption | Should-BeTrue
            $resourceCurrentState.ServerName | Should-Be 'localhost'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }

        It 'Should connect over TCP using TLS with certificate validation enabled' {
            $result = @(Invoke-KeyStorageTestQuery -Query 'SELECT net_transport, encrypt_option FROM sys.dm_exec_connections WHERE session_id = @@SPID;')

            $result[0].net_transport | Should-Be 'TCP'
            $result[0].encrypt_option | Should-Be 'TRUE'
        }

        It 'Should have loaded the certificate for encryption after the restart of SQL Server' {
            # Reads the current error log, which starts at the last restart of SQL Server.
            $result = Invoke-KeyStorageTestQuery -Query 'EXECUTE master.sys.xp_readerrorlog 0, 1, N''loaded for encryption'';'

            $loadedCertificateMessage = $result | Where-Object -FilterScript {
                $_.Text -match [System.Text.RegularExpressions.Regex]::Escape($script:keyStorageCertificate.Thumbprint)
            }

            $loadedCertificateMessage | Should-BeTruthy
        }

        It 'Should compile and apply the MOF that removes the secure connection without throwing' {
            $configurationParameters = @{
                OutputPath        = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData = $ConfigurationData
            }

            $null = & "$($script:dscResourceName)_RemoveSecureConnection_Config" @configurationParameters

            $startDscConfigurationParameters = @{
                Path         = $TestDrive
                ComputerName = 'localhost'
                Wait         = $true
                Verbose      = $true
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters

            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'

            $script:keyStorageSecureConnectionRemoved = $true
        }
    }
}
