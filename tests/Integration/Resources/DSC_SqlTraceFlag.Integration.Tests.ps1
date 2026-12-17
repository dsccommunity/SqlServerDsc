[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    <#
        Need to define that variables here to be used in the Pester Discover to
        build the ForEach-blocks.
    #>
    $script:dscResourceFriendlyName = 'SqlTraceFlag'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    $script:dscResourceFriendlyName = 'SqlTraceFlag'

    . $initializeResourceTest
}

AfterAll {
    . $restoreResourceTest
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_SetSingleTraceFlag_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 1
            $resourceCurrentState.TraceFlags | Should-ContainCollection '2371'
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_SetMultipleTraceFlags_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 2
            $resourceCurrentState.TraceFlags | Should-ContainCollection '3226'
            $resourceCurrentState.TraceFlags | Should-ContainCollection '4199'
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_ExcludeOneExistingTraceFlag_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 1
            $resourceCurrentState.TraceFlags | Should-ContainCollection '3226'
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_IncludeOneAdditionalTraceFlag_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 2
            $resourceCurrentState.TraceFlags | Should-ContainCollection '3226'
            $resourceCurrentState.TraceFlags | Should-ContainCollection '4199'
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveAllTraceFlags_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 0
            $resourceCurrentState.TraceFlags | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_ExcludeOneExistingTraceFlag_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 0
            $resourceCurrentState.TraceFlags | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_IncludeOneAdditionalTraceFlag_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 1
            $resourceCurrentState.TraceFlags | Should-ContainCollection '4199'
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_ExcludeOneExistingTraceFlag_Config"
    ) {
        BeforeAll {
            $configurationName = $_
        }

        AfterEach {
            Wait-ForIdleLcm
        }

        It 'Should compile and apply the MOF without throwing' {
            $configurationParameters = @{
                OutputPath           = $TestDrive
                # The variable $ConfigurationData was dot-sourced above.
                ConfigurationData    = $ConfigurationData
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.TraceFlags | Should-BeCollection -Count 0
            $resourceCurrentState.TraceFlags | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToInclude | Should-BeFalsy
            $resourceCurrentState.TraceFlagsToExclude | Should-BeFalsy
            $resourceCurrentState.RestartService | Should-BeFalsy
            $resourceCurrentState.RestartTimeout | Should-BeFalsy
        }

        It 'Should return ''True'' when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }
}
