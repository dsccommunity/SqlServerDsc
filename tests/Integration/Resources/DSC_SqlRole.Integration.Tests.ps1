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
    $script:dscResourceFriendlyName = 'SqlRole'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    # Need to define the variables here which will be used in Pester Run.
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlRole'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Integration'

    $configFile = Join-Path -Path $PSScriptRoot -ChildPath "$($script:dscResourceName).config.ps1"
    . $configFile
}

AfterAll {
    Restore-TestEnvironment -TestEnvironment $script:testEnvironment
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') -Skip:((Get-Module -Name IntegrationMediaDownload) -and (Test-SqlIntegrationMediaFailure -MediaType 'SqlServer')) {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddRole1_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role1Name
            $resourceCurrentState.Members | Should-Be $ConfigurationData.AllNodes.User4Name
            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddRole2_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role2Name
            $resourceCurrentState.Members | Should-BeFalsy
            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddRole3_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role3Name
            $resourceCurrentState.Members | Should-BeCollection @(
                $ConfigurationData.AllNodes.User1Name
                $ConfigurationData.AllNodes.User2Name
            )
            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role1_ChangeMembers_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role1Name

            $resourceCurrentState.Members | Should-BeCollection @(
                $ConfigurationData.AllNodes.User1Name
                $ConfigurationData.AllNodes.User2Name
            )

            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role2_AddMembers_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role2Name

            $resourceCurrentState.Members | Should-BeCollection @(
                $ConfigurationData.AllNodes.User1Name
                $ConfigurationData.AllNodes.User2Name
                $ConfigurationData.AllNodes.User4Name
            )

            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_Role2_RemoveMembers_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role2Name
            $resourceCurrentState.Members | Should-Be $ConfigurationData.AllNodes.User4Name
            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveRole3_Config"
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

            $resourceCurrentState.Ensure | Should-Be 'Absent'
            $resourceCurrentState.ServerRoleName | Should-Be $ConfigurationData.AllNodes.Role3Name
            $resourceCurrentState.Members | Should-BeFalsy
            $resourceCurrentState.MembersToInclude | Should-BeFalsy
            $resourceCurrentState.MembersToExclude | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddNestedRole_Config"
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

        It 'Should be able to call Get-DscConfiguration without throwing an exception' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It "Should have set the resource and all values should match for $($ConfigurationData.AllNodes.Role4Name)." {
            $testRoleName = $ConfigurationData.AllNodes.Role4Name

            # Extract just the roles we want from the Configuration
            $currentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName -and
                $_.ServerRoleName -eq $testRoleName
            }

            $currentState.Ensure | Should-Be 'Present'
            $currentState.Members | Should-BeFalsy
            $currentState.MembersToInclude | Should-BeFalsy
            $currentState.MembersToExclude | Should-BeFalsy
        }

        It "Should have set the resource and all values should match for $($ConfigurationData.AllNodes.Role5Name)." {
            $testRoleName = $ConfigurationData.AllNodes.Role5Name
            $testMemberName = $ConfigurationData.AllNodes.Role4Name

            # Extract just the roles we want from the Configuration
            $currentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName -and
                $_.ServerRoleName -eq $testRoleName
            }

            $currentState.Ensure | Should-Be 'Present'
            $currentState.Members | Should-BeCollection @($testMemberName)
            $currentState.MembersToInclude | Should-BeFalsy
            $currentState.MembersToExclude | Should-BeFalsy
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveNestedRole_Config"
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

        It 'Should be able to call Get-DscConfiguration without throwing an exception' {
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
        }

        It "Should have set the resource and all values should match for $($ConfigurationData.AllNodes.Role5Name)." {
            $testRoleName = $ConfigurationData.AllNodes.Role5Name
            $testMemberName = $ConfigurationData.AllNodes.Role4Name

            $currentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName -and
                $_.ServerRoleName -eq $testRoleName
            }

            $currentState.Ensure | Should-Be 'Present'
            $currentState.Members | Should-BeFalsy
            $currentState.MembersToInclude | Should-BeFalsy
            $currentState.MembersToExclude | Should-BeFalsy
        }
    }
}
