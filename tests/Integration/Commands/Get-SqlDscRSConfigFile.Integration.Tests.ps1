[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

Describe 'Get-SqlDscRSConfigFile' {
    Context 'When getting the configuration file for SQL Server Reporting Services instance' -Tag @('Integration_SQL2019_RS', 'Integration_SQL2022_RS') {
        It 'Should return the configuration file as an XML object for SSRS instance' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'SSRS' -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
        }

        It 'Should return a configuration file with expected structure' {
            $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS' -ErrorAction 'Stop'

            # Verify key configuration sections exist
            $config.Configuration.Dsn | Should-BeTruthy
            $config.Configuration.InstanceId | Should-BeTruthy
            $config.Configuration.Service | Should-BeTruthy
            $config.Configuration.Authentication | Should-BeTruthy
        }

        It 'Should support XPath queries on the returned XML' {
            $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS' -ErrorAction 'Stop'

            # Use XPath to query authentication types
            $authTypes = $config.SelectSingleNode('//Authentication/AuthenticationTypes')

            $authTypes | Should-BeTruthy
        }

        It 'Should work with pipeline input from Get-SqlDscRSSetupConfiguration' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop' | Get-SqlDscRSConfigFile -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
        }

        It 'Should work with Path parameter using the config file path' {
            $setupConfig = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -ErrorAction 'Stop'
            $configFilePath = $setupConfig.ConfigFilePath

            $result = Get-SqlDscRSConfigFile -Path $configFilePath -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
        }
    }

    Context 'When getting the configuration file for Power BI Report Server instance' -Tag @('Integration_PowerBI') {
        # cSpell: ignore PBIRS
        It 'Should return the configuration file as an XML object for PBIRS instance' {
            $result = Get-SqlDscRSConfigFile -InstanceName 'PBIRS' -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
        }

        It 'Should return a configuration file with expected structure' {
            $config = Get-SqlDscRSConfigFile -InstanceName 'PBIRS' -ErrorAction 'Stop'

            # Verify key configuration sections exist
            $config.Configuration.Dsn | Should-BeTruthy
            $config.Configuration.InstanceId | Should-BeTruthy
            $config.Configuration.Service | Should-BeTruthy
        }

        It 'Should work with pipeline input from Get-SqlDscRSSetupConfiguration' {
            $result = Get-SqlDscRSSetupConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop' | Get-SqlDscRSConfigFile -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
        }

        It 'Should work with Path parameter using the config file path' {
            $setupConfig = Get-SqlDscRSSetupConfiguration -InstanceName 'PBIRS' -ErrorAction 'Stop'
            $configFilePath = $setupConfig.ConfigFilePath

            $result = Get-SqlDscRSConfigFile -Path $configFilePath -ErrorAction 'Stop'

            $result | Should-BeTruthy
            $result | Should-HaveType 'System.Xml.XmlDocument'
            $result.Configuration | Should-BeTruthy
        }
    }

    Context 'When trying to get the configuration file for a non-existent instance' -Tag @('Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI') {
        It 'Should throw a terminating error' {
            { Get-SqlDscRSConfigFile -InstanceName 'NonExistentInstance' -ErrorAction 'Stop' } | Should-Throw
        }
    }

    Context 'When trying to read a non-existent file path' -Tag @('Integration_SQL2019_RS', 'Integration_SQL2022_RS', 'Integration_PowerBI') {
        It 'Should throw a terminating error' {
            { Get-SqlDscRSConfigFile -Path 'C:\NonExistent\rsreportserver.config' -ErrorAction 'Stop' } | Should-Throw
        }
    }
}
