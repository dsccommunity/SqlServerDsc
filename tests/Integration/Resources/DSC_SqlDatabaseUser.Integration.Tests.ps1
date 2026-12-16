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
    $script:dscResourceFriendlyName = 'SqlDatabaseUser'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"
}

BeforeAll {
    # Need to define the variables here which will be used in Pester Run.
    $script:moduleName = 'SqlServerDsc'
    $script:dscResourceFriendlyName = 'SqlDatabaseUser'
    $script:dscResourceName = "DSC_$($script:dscResourceFriendlyName)"

    $script:testEnvironment = Initialize-TestEnvironment `
        -DSCModuleName $script:moduleName `
        -DSCResourceName $script:dscResourceName `
        -ResourceType 'Mof' `
        -TestType 'Integration'

    $configFile = Join-Path -Path $PSScriptRoot -ChildPath "$($script:dscResourceName).config.ps1"
    . $configFile

    Import-Module -Name "$PSScriptRoot/../../TestHelpers/DscReplay.psm1" -ErrorAction Stop
    $script:profileWatcher = $null
    if ($env:DSC_REPLAY_DELAY_SECONDS)
    {
        $watcherPath = "$PSScriptRoot/../../TestHelpers/Watch-DscReplayProfile.ps1"
        $script:profileWatcher = Start-Job -FilePath $watcherPath -ArgumentList 'SqlAdmin' -ErrorAction Continue
    }
}

AfterAll {
    if ($script:profileWatcher)
    {
        Stop-Job -Job $script:profileWatcher -ErrorAction Continue
        Receive-Job -Job $script:profileWatcher -ErrorAction Continue | ForEach-Object -Process {
            Write-Information -InformationAction Continue -MessageData $_
        }
        Remove-Job -Job $script:profileWatcher -Force -ErrorAction Continue
    }

    Restore-TestEnvironment -TestEnvironment $script:testEnvironment
}

Describe "$($script:dscResourceName)_Integration" -Tag @('Integration_SQL2016', 'Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        $resourceId = "[$($script:dscResourceFriendlyName)]Integration_Test"
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddDatabaseUser1_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User1_Name
            $resourceCurrentState.UserType | Should-Be $ConfigurationData.AllNodes.User1_UserType
            $resourceCurrentState.LoginName | Should-Be $ConfigurationData.AllNodes.User1_LoginName
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-Be 'Windows'
            $resourceCurrentState.LoginType | Should-Be 'WindowsUser'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddDatabaseUser2_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User2_Name
            $resourceCurrentState.UserType | Should-Be $ConfigurationData.AllNodes.User2_UserType
            $resourceCurrentState.LoginName | Should-Be $ConfigurationData.AllNodes.User2_LoginName
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-Be 'Instance'
            $resourceCurrentState.LoginType | Should-Be 'SqlLogin'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddDatabaseUser3_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User3_Name
            $resourceCurrentState.UserType | Should-Be $ConfigurationData.AllNodes.User3_UserType
            $resourceCurrentState.LoginName | Should-BeFalsy
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-Be 'None'
            $resourceCurrentState.LoginType | Should-Be 'SqlLogin'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddDatabaseUser4_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User4_Name
            $resourceCurrentState.UserType | Should-Be $ConfigurationData.AllNodes.User4_UserType
            $resourceCurrentState.LoginName | Should-Be $ConfigurationData.AllNodes.User4_LoginName
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-Be 'Windows'
            $resourceCurrentState.LoginType | Should-Be 'WindowsGroup'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RecreateDatabaseUser4_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User4_Name
            $resourceCurrentState.UserType | Should-Be 'NoLogin'
            $resourceCurrentState.LoginName | Should-BeFalsy
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-Be 'None'
            $resourceCurrentState.LoginType | Should-Be 'SqlLogin'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_RemoveDatabaseUser4_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Absent'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User4_Name
            $resourceCurrentState.UserType | Should-BeFalsy
            $resourceCurrentState.LoginName | Should-BeFalsy
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-BeFalsy
            $resourceCurrentState.UserType | Should-BeFalsy
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddDatabaseUser5_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User5_Name
            $resourceCurrentState.UserType | Should-Be $ConfigurationData.AllNodes.User5_UserType
            $resourceCurrentState.LoginName | Should-BeFalsy
            $resourceCurrentState.AsymmetricKeyName | Should-BeFalsy
            $resourceCurrentState.CertificateName | Should-Be $ConfigurationData.AllNodes.CertificateName
            $resourceCurrentState.AuthenticationType | Should-Be 'None'
            $resourceCurrentState.LoginType | Should-Be 'Certificate'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }

    Context ('When using configuration <_>') -ForEach @(
        "$($script:dscResourceName)_AddDatabaseUser6_Config"
    ) {
        BeforeAll {
            $configurationName = $_
            $script:applyEnded = $null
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
            $script:applyEnded = [System.DateTime]::UtcNow
        }

        It 'Should be able to call Get-DscConfiguration without throwing' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Get -PreviousEnd $script:applyEnded
            $script:getEnded = $null
            $script:currentConfiguration = Get-DscConfiguration -Verbose -ErrorAction 'Stop'
            $script:getEnded = [System.DateTime]::UtcNow
        }

        It 'Should have set the resource and all the parameters should match' {
            $resourceCurrentState = $script:currentConfiguration | Where-Object -FilterScript {
                $_.ConfigurationName -eq $configurationName `
                -and $_.ResourceId -eq $resourceId
            }

            $resourceCurrentState.Ensure | Should-Be 'Present'
            $resourceCurrentState.ServerName | Should-Be $ConfigurationData.AllNodes.ServerName
            $resourceCurrentState.InstanceName | Should-Be $ConfigurationData.AllNodes.InstanceName
            $resourceCurrentState.DatabaseName | Should-Be $ConfigurationData.AllNodes.DatabaseName
            $resourceCurrentState.Name | Should-Be $ConfigurationData.AllNodes.User6_Name
            $resourceCurrentState.UserType | Should-Be $ConfigurationData.AllNodes.User6_UserType
            $resourceCurrentState.LoginName | Should-BeFalsy
            $resourceCurrentState.AsymmetricKeyName | Should-Be $ConfigurationData.AllNodes.AsymmetricKeyName
            $resourceCurrentState.CertificateName | Should-BeFalsy
            $resourceCurrentState.AuthenticationType | Should-Be 'None'
            $resourceCurrentState.LoginType | Should-Be 'AsymmetricKey'
        }

        It 'Should return True when Test-DscConfiguration is run' {
            Wait-DscReplayStep -ConfigurationName $configurationName -Before Test -PreviousEnd $script:getEnded
            Test-DscConfiguration -Verbose -ErrorAction 'Stop' | Should-Be 'True'
        }
    }
}
