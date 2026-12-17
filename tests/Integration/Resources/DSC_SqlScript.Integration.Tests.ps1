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
    $script:dscResourceFriendlyName = 'SqlScript'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    # Need to define the variables here which will be used in Pester Run.
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlScript'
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
        "$($script:dscResourceName)_CreateDependencies_Config"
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
                <#
                    The Script resource generate _a lot_ of verbose output
                    which slows down the build worker. Verbose is turned
                    off for this particular test.
                #>
                Verbose      = $false
                Force        = $true
                ErrorAction  = 'Stop'
            }

            $null = Start-DscConfiguration @startDscConfigurationParameters
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RunSqlScriptAsWindowsUser_Config"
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

            <#
                This returns an array of string containing the result of the
                get scripts JSON output. The output looks like the below.

                ```
                JSON_F52E2B61-18A1-11d1-B105-00805F49916B
                -----------------------------------------
                [{"Name":"ScriptDatabase1"}]
                ```

                This could have been easier by just having this test
                $resourceCurrentState.GetResult | Should -Match 'ScriptDatabase1'
                but for making sure the returned data is actually usable, this
                parses the returned data to an object.
            #>
            $regularExpression = [regex] '\[.*\]'
            if ($regularExpression.IsMatch($resourceCurrentState.GetResult))
            {
                $regularExpressionMatch = $regularExpression.Match($resourceCurrentState.GetResult).Value
            }
            else
            {
                Write-Verbose -Message ('Unexpected output from Get-TargetResource: {0}' -f $resourceCurrentState.GetResult) -Verbose
                $regularExpressionMatch = '[{"Name":""}]'
            }

            try
            {
                $resultObject = $regularExpressionMatch | ConvertFrom-Json
            }
            catch
            {
                Write-Verbose -Message ('Output from Get-TargetResource: {0}' -f $resourceCurrentState.GetResult) -Verbose
                Write-Verbose -Message ('Result from regular expression match: {0}' -f $regularExpressionMatch) -Verbose
                throw $_
            }

            $resultObject.Name | Should-Be $ConfigurationData.AllNodes.Database1Name

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.GetFilePath | Should-Be $ConfigurationData.AllNodes.GetSqlScriptPath
            $resourceCurrentState.TestFilePath | Should-Be $ConfigurationData.AllNodes.TestSqlScriptPath
            $resourceCurrentState.SetFilePath | Should-Be $ConfigurationData.AllNodes.SetSqlScriptPath
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RunSqlScriptAsSqlUser_Config"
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

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.GetResult | Should-MatchString $ConfigurationData.AllNodes.Database2Name
            $resourceCurrentState.GetFilePath | Should-Be $ConfigurationData.AllNodes.GetSqlScriptPath
            $resourceCurrentState.TestFilePath | Should-Be $ConfigurationData.AllNodes.TestSqlScriptPath
            $resourceCurrentState.SetFilePath | Should-Be $ConfigurationData.AllNodes.SetSqlScriptPath
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RunSqlScriptWithVariablesDisabled_Config"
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

            <#
                This returns an array of string containing the result of the
                get scripts JSON output. The output looks like the below.

                ```
                JSON_F52E2B61-18A1-11d1-B105-00805F49916B
                -----------------------------------------
                [{"Name":"ScriptDatabase1"}]
                ```

                This could have been easier by just having this test
                $resourceCurrentState.GetResult | Should -Match 'ScriptDatabase1'
                but for making sure the returned data is actually usable, this
                parses the returned data to an object.
            #>
            $regularExpression = [regex] '\[.*\]'
            if ($regularExpression.IsMatch($resourceCurrentState.GetResult))
            {
                $regularExpressionMatch = $regularExpression.Match($resourceCurrentState.GetResult).Value
            }
            else
            {
                Write-Verbose -Message ('Unexpected output from Get-TargetResource: {0}' -f $resourceCurrentState.GetResult) -Verbose
                $regularExpressionMatch = '[{"Name":""}]'
            }

            try
            {
                $resultObject = $regularExpressionMatch | ConvertFrom-Json
            }
            catch
            {
                Write-Verbose -Message ('Output from Get-TargetResource: {0}' -f $resourceCurrentState.GetResult) -Verbose
                Write-Verbose -Message ('Result from regular expression match: {0}' -f $regularExpressionMatch) -Verbose
                throw $_
            }

            $resultObject.Name | Should-Be $ConfigurationData.AllNodes.Database3Name

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.GetFilePath | Should-Be $ConfigurationData.AllNodes.GetSqlScriptPath
            $resourceCurrentState.TestFilePath | Should-Be $ConfigurationData.AllNodes.TestSqlScriptPath
            $resourceCurrentState.SetFilePath | Should-Be $ConfigurationData.AllNodes.SetSqlScriptPath
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RunSqlScriptAsWindowsUserWithDependencies_Config"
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

            <#
                This returns an array of string containing the result of the
                get scripts JSON output. The output looks like the below.

                ```
                JSON_F52E2B61-18A1-11d1-B105-00805F49916B
                -----------------------------------------
                [{"Name":"ScriptDatabase4"}]
                ```

                This could have been easier by just having this test
                $resourceCurrentState.GetResult | Should -Match 'ScriptDatabase4'
                but for making sure the returned data is actually usable, this
                parses the returned data to an object.
            #>
            $regularExpression = [regex] '\[.*\]'
            if ($regularExpression.IsMatch($resourceCurrentState.GetResult))
            {
                $regularExpressionMatch = $regularExpression.Match($resourceCurrentState.GetResult).Value
            }
            else
            {
                Write-Verbose -Message ('Unexpected output from Get-TargetResource: {0}' -f $resourceCurrentState.GetResult) -Verbose
                $regularExpressionMatch = '[{"Name":""}]'
            }

            try
            {
                $resultObject = $regularExpressionMatch | ConvertFrom-Json
            }
            catch
            {
                Write-Verbose -Message ('Output from Get-TargetResource: {0}' -f $resourceCurrentState.GetResult) -Verbose
                Write-Verbose -Message ('Result from regular expression match: {0}' -f $regularExpressionMatch) -Verbose
                throw $_
            }

            $resultObject.Name | Should-Be $ConfigurationData.AllNodes.Database4Name

            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.GetFilePath | Should-Be $ConfigurationData.AllNodes.GetSqlScriptPath2
            $resourceCurrentState.TestFilePath | Should-Be $ConfigurationData.AllNodes.TestSqlScriptPath2
            $resourceCurrentState.SetFilePath | Should-Be $ConfigurationData.AllNodes.SetSqlScriptPath2
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveDatabase4_Config"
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
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveDatabase3_Config"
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
    }
}
