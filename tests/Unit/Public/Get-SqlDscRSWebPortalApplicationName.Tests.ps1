[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-SqlDscRSWebPortalApplicationName' {
    Context 'When the version lookup fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should propagate the failure' {
            $null = { Get-SqlDscRSWebPortalApplicationName -SetupConfiguration @{ InstanceName = 'SSRS' } } |
                Should-Throw -AllowNonTerminatingError -ExceptionMessage 'Lookup failed'
        }
    }

    Context 'When validating parameter sets' {
        It 'Should have exactly one parameter set' {
            (Get-Command -Name 'Get-SqlDscRSWebPortalApplicationName').ParameterSets.Count | Should-Be 1
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'Get-SqlDscRSWebPortalApplicationName'
                MockParameterSetName   = '__AllParameterSets'
                MockExpectedParameters = '[-SetupConfiguration] <Object> [<CommonParameters>]'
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
                MockCommandName                = 'Get-SqlDscRSWebPortalApplicationName'
                MockParameterSetName           = '__AllParameterSets'
                MockExpectedPipelineParameters = @('SetupConfiguration')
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
            $mockOutputTypes = @((Get-Command -Name 'Get-SqlDscRSWebPortalApplicationName').OutputType.Name)

            Should-BeCollection -Actual $mockOutputTypes -Expected @('System.String') -IgnoreOrder
        }
    }

    Context 'When SQL Server version is 2016 (version 13) or later' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion
        }

        It 'Should return <ExpectedApplicationName> for SQL Server <VersionDescription> (version <Version>)' -ForEach @(
            @{
                Version = '13.0.4001.0'
                VersionDescription = '2016'
                ExpectedApplicationName = 'ReportServerWebApp'
            }
            @{
                Version = '14.0.600.0'
                VersionDescription = '2017'
                ExpectedApplicationName = 'ReportServerWebApp'
            }
            @{
                Version = '15.0.1100.0'
                VersionDescription = '2019'
                ExpectedApplicationName = 'ReportServerWebApp'
            }
            @{
                Version = '16.0.1000.0'
                VersionDescription = '2022'
                ExpectedApplicationName = 'ReportServerWebApp'
            }
        ) {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] $Version
            }

            $mockSetupConfiguration = @{
                InstanceName = 'SSRS'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSWebPortalApplicationName

            $result | Should-Be $ExpectedApplicationName
        }
    }

    Context 'When SQL Server version is earlier than 2016 (version 12 and below)' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion
        }

        It 'Should return <ExpectedApplicationName> for SQL Server <VersionDescription> (version <Version>)' -ForEach @(
            @{
                Version = '12.0.4100.0'
                VersionDescription = '2014'
                ExpectedApplicationName = 'ReportManager'
            }
            @{
                Version = '11.0.5000.0'
                VersionDescription = '2012'
                ExpectedApplicationName = 'ReportManager'
            }
        ) {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] $Version
            }

            $mockSetupConfiguration = @{
                InstanceName = 'SSRS'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSWebPortalApplicationName

            $result | Should-Be $ExpectedApplicationName
        }
    }

    Context 'When Get-SqlDscRSVersion returns null' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion
        }

        It 'Should return null when Get-SqlDscRSVersion returns null' {
            $mockSetupConfiguration = @{
                InstanceName = 'SSRS'
            }

            $result = $mockSetupConfiguration | Get-SqlDscRSWebPortalApplicationName

            $result | Should-BeFalsy
        }
    }

    Context 'When using parameter instead of pipeline input' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSVersion -MockWith {
                return [System.Version] '15.0.1100.0'
            }
        }

        It 'Should return the correct application name when SetupConfiguration is passed as parameter' {
            $mockSetupConfiguration = @{
                InstanceName = 'SSRS'
            }

            $result = Get-SqlDscRSWebPortalApplicationName -SetupConfiguration $mockSetupConfiguration

            $result | Should-Be 'ReportServerWebApp'
        }
    }
}
