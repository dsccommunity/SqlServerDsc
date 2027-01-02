<#
    .SYNOPSIS
        Unit test for SqlRSSetup DSC resource.
#>

# Suppressing this rule because Script Analyzer does not understand Pester's syntax.
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $setupActions = @(
        @{ Action = 'Install' }
        @{ Action = 'Repair' }
        @{ Action = 'Uninstall' }
    )

    $setupCases = @(
        @{
            Installed = $false
            Action    = 'Install'
            Compliant = $false
        }
        @{
            Installed = $true
            Action    = 'Install'
            Compliant = $true
        }
        @{
            Installed = $false
            Action    = 'Uninstall'
            Compliant = $true
        }
        @{
            Installed = $true
            Action    = 'Uninstall'
            Compliant = $false
        }
        @{
            Installed = $false
            Action    = 'Repair'
            Compliant = $true
        }
        @{
            Installed = $true
            Action    = 'Repair'
            Compliant = $false
        }
    )
}

BeforeAll {
    $initializeMockSetup = {
        $mockMediaPath = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
        Set-Content -Path $mockMediaPath -Value 'Mock installation media'

        # Preserve the case of the test drive path on case-sensitive file systems.
        Mock -CommandName Format-Path -MockWith {
            return $Path
        }

        InModuleScope -Parameters @{ MockMediaPath = $mockMediaPath } -ScriptBlock {
            $script:mockSetup = [SqlRSSetup] @{
                InstanceName         = 'SSRS'
                MediaPath            = $MockMediaPath
                Action               = 'Install'
                Edition              = 'Developer'
                AcceptLicensingTerms = $true
            }

            $script:mockSetupChanges = @()
            $script:mockSetup | Add-Member -Force -MemberType ScriptMethod -Name Modify -Value {
                $script:mockSetupChanges += $args[0]
            }
        }
    }

    $initializeSetupCase = {
        param
        (
            [System.Collections.Hashtable]
            $SetupCase
        )

        & $initializeMockSetup

        if ($SetupCase.Installed)
        {
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'MSRS13.SSRS'
                }
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return [PSCustomObject] @{
                    InstanceName  = 'SSRS'
                    InstallFolder = 'C:\Program Files\SSRS'
                }
            }
        }
        else
        {
            Mock -CommandName Get-SqlDscInstalledInstance
            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        InModuleScope -Parameters $SetupCase -ScriptBlock {
            $script:mockSetup.Action = $Action
        }
    }
}

Describe 'SqlRSSetup' {
    Context 'When class is instantiated' {
        It 'Should not throw an exception' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = [SqlRSSetup]::new()
            }
        }

        It 'Should have a default or empty constructor' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlRSSetup]::new()
                $instance | Should-BeTruthy
            }
        }

        It 'Should be the correct type' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $instance = [SqlRSSetup]::new()
                $instance.GetType().Name | Should-Be 'SqlRSSetup'
            }
        }

        It 'Should default Edition to the zero enum value None' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockResource = [SqlRSSetup]::new()
                $mockResource.Edition | Should-Be ([ReportServerEdition]::None)
                $mockResource.Edition.value__ | Should-Be 0
            }
        }
    }
}

Describe 'SqlRSSetup\Export()' -Tag 'Export' {
    Context 'When there are no matching installations' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should return an empty array without a filter' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResults = [SqlRSSetup]::Export()

                Should-HaveType -Actual $mockResults -Expected ([SqlRSSetup[]])
                $mockResults.Count | Should-Be 0
            }
        }

        It 'Should return an empty array for an absent product' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResults = [SqlRSSetup]::Export(@{ InstanceName = 'SSRS' })

                Should-HaveType -Actual $mockResults -Expected ([SqlRSSetup[]])
                $mockResults.Count | Should-Be 0
            }
        }
    }

    Context 'When the instance name is invalid' {
        BeforeDiscovery {
            $mockInvalidNames = @('', ' ', 'MSSQLSERVER')
        }

        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should reject "<_>" before discovery' -ForEach $mockInvalidNames {
            InModuleScope -Parameters @{ MockName = $_ } -ScriptBlock {
                $mockFilter = [SqlRSSetup] @{ InstanceName = $MockName }
                $mockMessage = $mockFilter.localizedData.InstanceName_Invalid -f $MockName

                Set-StrictMode -Version 1.0
                $null = { [SqlRSSetup]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }

            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
        }
    }

    BeforeDiscovery {
        $mockEditionCases = @(
            @{
                MockReason  = 'unknown ID'
                MockId      = 42
                MockEdition = 'Unknown'
            }
            @{
                MockReason  = 'unsupported edition'
                MockId      = 43
                MockEdition = 'Standard'
            }
            @{
                MockReason = 'missing ID'
                MockId     = $null
            }
            @{
                MockReason        = 'unavailable provider'
                MockProviderError = $true
            }
            @{
                MockReason          = 'failed conversion'
                MockId              = 44
                MockConversionError = $true
            }
        )
    }

    Context 'When the edition cannot be used (<MockReason>)' -ForEach $mockEditionCases {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                if ('EditionID' -in $Property -and $MockProviderError)
                {
                    throw 'Provider unavailable'
                }

                return @{
                    InstanceName  = 'SSRS'
                    InstallFolder = 'C:\SSRS'
                    EditionID     = $MockId
                }
            }

            Mock -CommandName ConvertTo-SqlDscEditionName -MockWith {
                if ($MockConversionError)
                {
                    throw 'Cannot map this ID'
                }

                return @{ Edition = $MockEdition }
            }
        }

        It 'Should keep the installation with Edition set to None and a product key placeholder' {
            $mockResults = @(InModuleScope -ScriptBlock {
                $mockFilter = [SqlRSSetup] @{ InstanceName = 'SSRS' }

                Set-StrictMode -Version 1.0
                [SqlRSSetup]::Export($mockFilter)
            })

            $mockResults.Count | Should-Be 1
            $mockResults[0].InstanceName | Should-Be 'SSRS'
            $mockResults[0].InstallFolder | Should-Be 'C:\SSRS'
            $mockResults[0].Edition | Should-Be 'None'
            ($mockResults[0].ProductKey -ceq '{change to correct product key, or remove parameter and set edition instead}') |
                Should-BeTrue
        }
    }

    Context 'When the installation lookup fails' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw 'Private lookup details'
            }
        }

        It 'Should stop export without disclosing the lookup details' {
            $mockError = InModuleScope -ScriptBlock {
                $mockMessage = [SqlRSSetup]::new().localizedData.ExportFailed
                Set-StrictMode -Version 1.0
                { [SqlRSSetup]::Export() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }

            ($mockError.Exception.ToString() -match 'Private lookup details') | Should-BeFalse
        }
    }

    Context 'When the edition mapping returns ExpressAdvanced' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName  = 'SSRS'
                    InstallFolder = 'C:\SSRS'
                    EditionID     = 42
                }
            }

            Mock -CommandName ConvertTo-SqlDscEditionName -MockWith {
                return @{ Edition = 'ExpressAdvanced' }
            }
        }

        It 'Should export ExpressAdvanced without a product key' {
            $mockResults = @(InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                [SqlRSSetup]::Export(@{ InstanceName = 'SSRS' })
            })

            $mockResults.Count | Should-Be 1
            $mockResults[0].Edition | Should-Be 'ExpressAdvanced'
            $mockResults[0].ProductKey | Should-BeNull
        }
    }

    Context 'When the filter includes a setup-only property' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should reject the filter before discovery without reporting the supplied value' {
            $mockError = InModuleScope -ScriptBlock {
                $mockFilter = [SqlRSSetup] @{ ProductKey = 'do-not-copy' }
                $mockMessage = $mockFilter.localizedData.UnsupportedExportFilter -f 'ProductKey'

                Set-StrictMode -Version 1.0
                { [SqlRSSetup]::Export($mockFilter) } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }

            ($mockError.Exception.ToString() -match 'do-not-copy') | Should-BeFalse

            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
        }
    }

    Context 'When both products are installed' {
        BeforeAll {
            Mock -CommandName Install-SqlDscReportingService
            Mock -CommandName Install-SqlDscPowerBIReportServer

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                if (-not $InstanceName -or $InstanceName -eq 'SSRS')
                {
                    @{
                        InstanceName  = 'SSRS'
                        InstallFolder = 'C:\SSRS'
                        EditionID     = 2176971986
                    }
                }

                if (-not $InstanceName -or $InstanceName -eq 'PBIRS')
                {
                    @{
                        InstanceName  = 'PBIRS'
                        InstallFolder = 'D:\PBIRS'
                        EditionID     = 1369084056
                    }
                }
            }
        }

        BeforeDiscovery {
            $mockFilters = @(
                @{
                    MockInput = @{ InstanceName = 'SSRS' }
                    MockNames = @('SSRS')
                    MockPath  = '{change to correct path}'
                }
                @{
                    MockInput = @{ InstanceName = 'PBIRS' }
                    MockNames = @('PBIRS')
                    MockPath  = '{change to correct path}'
                }
                @{
                    MockInput = @{ MediaPath = 'Z:\Missing\Setup.exe' }
                    MockNames = @('SSRS', 'PBIRS')
                    MockPath  = 'Z:\Missing\Setup.exe'
                }
                @{
                    MockInput = @{
                        InstanceName = 'PBIRS'
                        MediaPath    = 'Z:\Missing\PBIRS.exe'
                    }
                    MockNames = @('PBIRS')
                    MockPath  = 'Z:\Missing\PBIRS.exe'
                }
            )
        }

        It 'Should export <MockNames> with media path <MockPath>' -ForEach $mockFilters {
            $mockResults = @(InModuleScope -Parameters $_ -ScriptBlock {
                $mockFilter = [SqlRSSetup] $MockInput
                Set-StrictMode -Version 1.0
                [SqlRSSetup]::Export($mockFilter)
            })

            $mockResults.Count | Should-Be $MockNames.Count
            $mockResults.InstanceName | Should-ContainCollection -Expected $MockNames -IgnoreOrder
            $mockResults | Should-All -FilterScript { $_.MediaPath -ceq $MockPath }
        }

        It 'Should export both installations with their editions and a media placeholder' {
            $mockResults = @(InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                [SqlRSSetup]::Export()
            })

            $mockResults.Count | Should-Be 2
            $mockResults | Should-Any -FilterScript {
                $_.InstanceName -eq 'SSRS' -and $_.InstallFolder -eq 'C:\SSRS' -and $_.Edition -eq 'Developer'
            }
            $mockResults | Should-Any -FilterScript {
                $_.InstanceName -eq 'PBIRS' -and $_.InstallFolder -eq 'D:\PBIRS' -and $_.Edition -eq 'Evaluation'
            }
            $mockResults | Should-All -FilterScript {
                $_.Action -eq 'Install' -and $_.AcceptLicensingTerms -and
                    $_.MediaPath -eq '{change to correct path}' -and $null -eq $_.ProductKey
            }

            Should-NotInvoke -CommandName Install-SqlDscReportingService
            Should-NotInvoke -CommandName Install-SqlDscPowerBIReportServer
        }
    }
}

Describe 'SqlRSSetup\Get()' -Tag 'Get' {
    Context 'When the system is in the desired state' {
        Context 'When the instance is installed' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Install'
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlRSSetupInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                InstanceName = 'SSRS'
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        } -PassThru
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlRSSetupInstance.Get()

                    $currentState.InstanceName | Should-Be 'SSRS'
                    $currentState.Timeout | Should-Be 7200
                    # Returns 0, that means no value was set by GetCurrentState() from the enum InstallAction
                    $currentState.Action | Should-Be 0
                    $currentState.AcceptLicensingTerms | Should-BeFalse
                    $currentState.MediaPath | Should-BeFalsy
                    $currentState.ProductKey | Should-BeFalsy
                    $currentState.EditionUpgrade | Should-BeFalsy
                    $currentState.Edition | Should-Be 'None'
                    $currentState.LogPath | Should-BeFalsy
                    $currentState.InstallFolder | Should-BeFalsy
                    $currentState.SuppressRestart | Should-BeNull
                    $currentState.ForceRestart | Should-BeNull
                    $currentState.VersionUpgrade | Should-BeFalsy
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the instance is not installed' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Install'
                    }

                    <#
                        This mocks the method GetCurrentState().

                        Method Get() will call the base method Get() which will
                        call back to the derived class method GetCurrentState()
                        to get the result to return from the derived method Get().
                    #>
                    $script:mockSqlRSSetupInstance |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'GetCurrentState' -Value {
                            return [System.Collections.Hashtable] @{
                                InstanceName = $null
                            }
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Assert' -Value {
                            return
                        } -PassThru |
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Normalize' -Value {
                            return
                        } -PassThru
                }
            }

            It 'Should return the correct values' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $currentState = $script:mockSqlRSSetupInstance.Get()

                    $currentState.InstanceName | Should-BeFalsy
                    $currentState.Installed | Should-BeNull
                    $currentState.Timeout | Should-Be 7200
                    # Returns 0, that means no value was set by GetCurrentState() from the enum InstallAction
                    $currentState.Action | Should-Be 0
                    $currentState.AcceptLicensingTerms | Should-BeFalse
                    $currentState.MediaPath | Should-BeFalsy
                    $currentState.ProductKey | Should-BeFalsy
                    $currentState.EditionUpgrade | Should-BeFalsy
                    $currentState.Edition | Should-Be 'None'
                    $currentState.LogPath | Should-BeFalsy
                    $currentState.InstallFolder | Should-BeFalsy
                    $currentState.SuppressRestart | Should-BeNull
                    $currentState.ForceRestart | Should-BeNull
                    $currentState.VersionUpgrade | Should-BeFalsy
                }
            }
        }
    }

    Context 'When Action is <Action> and Installed is <Installed>' -ForEach $setupCases {
        BeforeAll {
            & $initializeSetupCase -SetupCase $_
        }

        It 'Should report the installation state' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockSetup.Get()

                if ($Installed)
                {
                    $result.InstanceName | Should-Be 'SSRS'
                    $result.InstallFolder | Should-Be 'C:\Program Files\SSRS'
                }
                else
                {
                    $result.InstanceName | Should-BeNull
                }
            }

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                ($Property -join ',') -eq 'InstanceName,InstallFolder'
            }
        }
    }
}

Describe 'SqlRSSetup\Test()' -Tag 'Test' {
    Context 'When installation specifies Edition None' {
        BeforeEach {
            & $initializeMockSetup

            InModuleScope -ScriptBlock {
                $script:mockSetup.Edition = 'None'
            }

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{ InstanceName = 'SSRS' }
            }
        }

        It 'Should accept the product key placeholder on an installed instance' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $script:mockSetup.ProductKey = '{change to correct product key, or remove parameter and set edition instead}'
                $script:mockSetup.Test() | Should-BeTrue
            }
        }

        It 'Should require a product key for installation' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockMessage = $script:mockSetup.localizedData.EditionOrProductKeyMissing
                $null = { $script:mockSetup.Test() } |
                    Should-Throw -AllowNonTerminatingError -ExceptionMessage "*$mockMessage*"
            }

            Should-NotInvoke -CommandName Get-SqlDscInstalledInstance
        }
    }

    Context 'When evaluating an upgrade of an installed instance' {
        BeforeEach {
            InModuleScope -ScriptBlock {
                $script:mockSetup = [SqlRSSetup] @{
                    InstanceName = 'SSRS'
                    Action       = 'Install'
                    Edition      = 'Developer'
                    MediaPath    = $TestDrive
                }

                # Isolate upgrade checks from the base resource's existence check.
                $script:mockSetup | Add-Member -Force -MemberType ScriptMethod -Name Get -Value {
                    $script:mockMethodGetCallCount += 1
                }
            }
        }

        Context 'When checking both the edition and the product version' {
            BeforeAll {
                Mock -CommandName Get-FileProductVersion -MockWith {
                    return [System.Version] '16.0.2.0'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return @{
                        EditionID      = 2176971986
                        ProductVersion = '16.0.1.0'
                    }
                }

                Mock -CommandName ConvertTo-SqlDscEditionName -MockWith {
                    return @{ Edition = 'Developer' }
                }
            }

            It 'Should read both settings once and require the version upgrade' {
                InModuleScope -ScriptBlock {
                    $script:mockSetup.EditionUpgrade = $true
                    $script:mockSetup.VersionUpgrade = $true

                    Set-StrictMode -Version 1.0
                    $script:mockSetup.Test() | Should-BeFalse
                }

                Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                    $InstanceName -eq 'SSRS' -and 'EditionID' -in $Property -and 'ProductVersion' -in $Property
                }
                Should-Invoke -CommandName ConvertTo-SqlDscEditionName -Exactly -Times 1 -Scope It
            }
        }

        Context 'When checking the edition' {
            BeforeAll {
                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return @{ EditionId = 2176971986 }
                }
            }

            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockSetup.EditionUpgrade = $true
                }
            }

            Context 'When the installed edition differs' {
                BeforeAll {
                    Mock -CommandName ConvertTo-SqlDscEditionName -MockWith {
                        return @{ Edition = 'Standard' }
                    }
                }

                It 'Should require an upgrade' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $script:mockSetup.Test() | Should-BeFalse
                    }
                }
            }

            Context 'When the provider returns no EditionID' {
                BeforeAll {
                    Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                        return @{ EditionID = $null }
                    }

                    Mock -CommandName ConvertTo-SqlDscEditionName
                }

                It 'Should stop the edition upgrade before converting the edition' {
                    InModuleScope -ScriptBlock {
                        $expectedMessage = $script:mockSetup.localizedData.CannotDetermineEdition -f 'SSRS'

                        Set-StrictMode -Version 1.0
                        $failure = { $script:mockSetup.Test() } | Should-Throw

                        $failure.Exception.Message | Should-MatchString ([System.Text.RegularExpressions.Regex]::Escape($expectedMessage))
                    }

                    Should-NotInvoke -CommandName ConvertTo-SqlDscEditionName
                    Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                        ($Property -join ',') -eq 'EditionID'
                    }
                }
            }

            Context 'When the edition lookup fails' {
                BeforeAll {
                    Mock -CommandName ConvertTo-SqlDscEditionName -MockWith {
                        throw 'Edition lookup failed'
                    }
                }

                It 'Should preserve the edition error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { $script:mockSetup.Test() } |
                            Should-Throw -ExceptionMessage '*Edition lookup failed*'
                    }
                }
            }

            Context 'When the installed configuration cannot be read' {
                BeforeAll {
                    Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                        throw 'Configuration unavailable'
                    }
                }

                It 'Should stop before converting the edition' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { $script:mockSetup.Test() } |
                            Should-Throw -ExceptionMessage '*Configuration unavailable*'
                    }
                }
            }
        }

        Context 'When checking the version' {
            BeforeEach {
                InModuleScope -ScriptBlock {
                    $script:mockSetup.VersionUpgrade = $true
                }
            }

            Context 'When the installation media version cannot be read' {
                BeforeAll {
                    Mock -CommandName Get-FileProductVersion -MockWith {
                        throw 'Media unavailable'
                    }
                }

                It 'Should preserve the media error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { $script:mockSetup.Test() } |
                            Should-Throw -ExceptionMessage '*Media unavailable*'
                    }
                }
            }

            Context 'When the installation media returns no product version' {
                BeforeAll {
                    Mock -CommandName Get-FileProductVersion
                    Mock -CommandName Get-SqlDscRSSetupConfiguration
                }

                It 'Should stop before comparing the installed version' {
                    InModuleScope -ScriptBlock {
                        $expectedMessage = $script:mockSetup.localizedData.CannotDetermineMediaVersion -f $script:mockSetup.MediaPath

                        Set-StrictMode -Version 1.0
                        $null = { $script:mockSetup.Test() } | Should-Throw -ExceptionMessage ("*{0}*" -f $expectedMessage)
                    }

                    Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
                }
            }

            Context 'When the installed version cannot be read' {
                BeforeAll {
                    Mock -CommandName Get-FileProductVersion -MockWith {
                        return [System.Version] '16.0.1000'
                    }

                    Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                        throw 'Configuration unavailable'
                    }
                }

                It 'Should preserve the configuration error' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0
                        $null = { $script:mockSetup.Test() } |
                            Should-Throw -ExceptionMessage '*Configuration unavailable*'
                    }
                }
            }
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodGetCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        Context 'When the parameter action is set to Install' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Install'
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeTrue

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }

        Context 'When the parameter action is set to Uninstall' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Uninstall'
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }

                    $script:mockSqlRSSetupInstance.PropertiesNotInDesiredState = @(
                        @{
                            Property      = 'InstanceName'
                            ExpectedValue = 'SSRS'
                            ActualValue   = $null
                        }
                    )
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeTrue

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }

        Context 'When the parameter action is set to Repair' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Repair'
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }

                    $script:mockSqlRSSetupInstance.PropertiesNotInDesiredState = @(
                        @{
                            Property      = 'InstanceName'
                            ExpectedValue = 'SSRS'
                            ActualValue   = $null
                        }
                    )
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeTrue

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }

        Context 'When the parameter action is set to Install and VersionUpgrade is set to $true' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName   = 'SSRS'
                        Edition        = 'Developer'
                        Action         = 'Install'
                        VersionUpgrade = $true
                        MediaPath      = $TestDrive
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }
                }

                Mock -CommandName Get-FileProductVersion -MockWith {
                    return [System.Version] '9.9.99'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return [System.Collections.Hashtable] @{
                        InstanceName   = 'SSRS'
                        ProductVersion = '9.9.99'
                    }
                }
            }

            It 'Should return $true' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeTrue

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }
    }

    Context 'When the system is not in the desired state' {
        Context 'When the parameter action is set to Install' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Install'
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }

                    $script:mockSqlRSSetupInstance.PropertiesNotInDesiredState = @(
                        @{
                            Property      = 'InstanceName'
                            ExpectedValue = 'SSRS'
                            ActualValue   = $null
                        }
                    )
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeFalse

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }

        Context 'When the parameter action is set to Uninstall' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Uninstall'
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeFalse

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }

        Context 'When the parameter action is set to Repair' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Edition      = 'Developer'
                        Action       = 'Repair'
                    }

                    $script:mockSqlRSSetupInstance  |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeFalse

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }

        Context 'When the parameter action is set to Install and VersionUpgrade is set to $true' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName   = 'SSRS'
                        Edition        = 'Developer'
                        Action         = 'Install'
                        VersionUpgrade = $true
                        MediaPath      = $TestDrive
                    }

                    $script:mockSqlRSSetupInstance |
                        # Mock method Get() which is called by the base method Test()
                        Add-Member -Force -MemberType 'ScriptMethod' -Name 'Get' -Value {
                            $script:mockMethodGetCallCount += 1
                        }
                }

                Mock -CommandName Get-FileProductVersion -MockWith {
                    return [System.Version] '9.9.99'
                }

                Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                    return [System.Collections.Hashtable] @{
                        InstanceName   = 'SSRS'
                        ProductVersion = '5.5.0'
                    }
                }
            }

            It 'Should return $false' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $script:mockSqlRSSetupInstance.Test() | Should-BeFalse

                    $script:mockMethodGetCallCount | Should-Be 1
                }
            }
        }
    }

    Context 'When registration discovery fails' {
        BeforeAll {
            & $initializeMockSetup

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw 'Access denied'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    InstanceName  = 'SSRS'
                    InstallFolder = 'C:\Program Files\SSRS'
                }
            }
        }

        It 'Should preserve the registration error and allow a later Get to read the installation folder' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { $script:mockSetup.Test() } | Should-Throw -ExceptionMessage '*Access denied*'

                $result = $script:mockSetup.Get()

                $result.InstallFolder | Should-Be 'C:\Program Files\SSRS'
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Times 1 -Scope It -ParameterFilter {
                ($Property -join ',') -eq 'InstanceName,InstallFolder'
            }
        }
    }

    Context 'When Action is <Action> and Installed is <Installed>' -ForEach $setupCases {
        BeforeAll {
            & $initializeSetupCase -SetupCase $_
        }

        It 'Should return <Compliant>' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $result = $script:mockSetup.Test()

                if ($Compliant)
                {
                    $result | Should-BeTrue
                }
                else
                {
                    $result | Should-BeFalse
                }
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
        }
    }
}

Describe 'SqlRSSetup\Set()' -Tag 'Set' {
    BeforeAll {
        InModuleScope -ScriptBlock {
            $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                InstanceName = 'SSRS'
                Edition      = 'Developer'
                Action       = 'Install'
            } |
                # Mock method Modify which is called by the base method Set().
                Add-Member -Force -MemberType 'ScriptMethod' -Name 'Modify' -Value {
                    $script:mockMethodModifyCallCount += 1
                } -PassThru
        }
    }

    BeforeEach {
        InModuleScope -ScriptBlock {
            Set-StrictMode -Version 1.0

            $script:mockMethodModifyCallCount = 0
            $script:mockMethodTestCallCount = 0
        }
    }

    Context 'When the system is in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $true
                    }
            }
        }

        It 'Should not call method Modify()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlRSSetupInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 0
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When the system is not in the desired state' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance |
                    # Mock method Test() which is called by the base method Set()
                    Add-Member -Force -MemberType 'ScriptMethod' -Name 'Test' -Value {
                        $script:mockMethodTestCallCount += 1
                        return $false
                    }

                $script:mockSqlRSSetupInstance.PropertiesNotInDesiredState = @(
                    @{
                        Property      = 'InstanceName'
                        ExpectedValue = 'SSRS'
                        ActualValue   = $null
                    }
                )
            }
        }

        It 'Should call method Modify()' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlRSSetupInstance.Set()

                $script:mockMethodModifyCallCount | Should-Be 1
                $script:mockMethodTestCallCount | Should-Be 1
            }
        }
    }

    Context 'When Action is <Action> and Installed is <Installed>' -ForEach $setupCases {
        BeforeAll {
            & $initializeSetupCase -SetupCase $_
        }

        It 'Should call Modify only for the required setup action' {
            InModuleScope -Parameters $_ -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = $script:mockSetup.Set()

                if ($Compliant)
                {
                    $script:mockSetupChanges.Count | Should-Be 0
                }
                else
                {
                    $script:mockSetupChanges.Count | Should-Be 1

                    if ($Installed)
                    {
                        $script:mockSetupChanges[0].Action | Should-Be $Action
                    }
                    else
                    {
                        $script:mockSetupChanges[0].InstanceName | Should-Be 'SSRS'
                    }
                }
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
        }
    }

    BeforeDiscovery {
        $maintenanceCases = foreach ($instanceName in @('SSRS', 'PBIRS'))
        {
            foreach ($action in @('Repair', 'Uninstall', 'Install'))
            {
                @{
                    InstanceName   = $instanceName
                    Action         = $action
                    VersionUpgrade = $action -eq 'Install'
                }
            }
        }
    }

    Context 'When the edition provider is unavailable for <InstanceName> <Action> with VersionUpgrade=<VersionUpgrade>' -ForEach $maintenanceCases {
        BeforeAll {
            & $initializeMockSetup

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = $InstanceName
                    InstanceId   = $InstanceName
                }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                if ($Name -in @('InstallRootDirectory', 'SQLPath'))
                {
                    throw 'Installation folder unavailable'
                }

                switch ($Name)
                {
                    'CurrentVersion' { return '16.0.1.0' }
                    'ProductVersion' { return '16.0.1.0' }
                }
            }

            Mock -CommandName Get-FileProductVersion -MockWith {
                return [System.Version] '16.0.2.0'
            }

            InModuleScope -ScriptBlock {
                function script:Get-CimInstance
                {
                    throw 'Report server provider unavailable'
                }
            }
        }

        AfterAll {
            InModuleScope -ScriptBlock {
                Remove-Item -Path 'function:script:Get-CimInstance' -Force
            }
        }

        It 'Should pass the requested action to Modify' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $script:mockSetup.InstanceName = $InstanceName
                $script:mockSetup.Action = $Action
                $script:mockSetup.VersionUpgrade = $VersionUpgrade

                Set-StrictMode -Version 1.0
                $script:mockSetup.Set()

                $script:mockSetupChanges.Count | Should-Be 1
                $script:mockSetupChanges[0].Action | Should-Be $Action
            }

            Should-NotInvoke -CommandName Get-RegistryPropertyValue -ParameterFilter {
                $Name -in @('InstallRootDirectory', 'SQLPath')
            }
        }
    }

    Context 'When the installed version is older than the requested upgrade' {
        BeforeAll {
            & $initializeMockSetup

            Mock -CommandName Get-FileProductVersion -MockWith {
                return [System.Version] '9.9.99'
            }

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'SSRS'
                }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw 'Unexpected registry read'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return '5.5.0'
            } -ParameterFilter {
                $Name -eq 'ProductVersion'
            }
        }

        It 'Should pass the install action to Modify' {
            InModuleScope -ScriptBlock {
                $script:mockSetup.VersionUpgrade = $true

                Set-StrictMode -Version 1.0
                $null = $script:mockSetup.Set()

                $script:mockSetupChanges.Count | Should-Be 1
                $script:mockSetupChanges[0].Action | Should-Be 'Install'
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'ProductVersion'
            }
        }
    }

    Context 'When setup discovery fails before <Action>' -ForEach $setupActions {
        BeforeAll {
            & $initializeMockSetup

            InModuleScope -Parameters @{ Action = $Action } -ScriptBlock {
                $script:mockSetup.Action = $Action
                $script:mockSetup.ForceRestart = $true
            }

            Mock -CommandName Set-DscMachineRebootRequired
            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                throw 'Access denied'
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should stop Set before Modify' {
            InModuleScope -ScriptBlock {
                $expectedMessage = $script:mockSetup.localizedData.Getting_Information_Instance -f 'SSRS'

                Set-StrictMode -Version 1.0
                $null = { $script:mockSetup.Set() } | Should-Throw -ExceptionMessage ('*{0}*' -f $expectedMessage)

                $script:mockSetupChanges.Count | Should-Be 0
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-SqlDscRSSetupConfiguration
            Should-NotInvoke -CommandName Set-DscMachineRebootRequired
        }
    }

    Context 'When the installed version is invalid for a requested upgrade' {
        BeforeAll {
            & $initializeMockSetup

            InModuleScope -ScriptBlock {
                $script:mockSetup.VersionUpgrade = $true
                $script:mockSetup.ForceRestart = $true
            }

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'MSRS13.SSRS'
                }
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                return @{
                    ProductVersion = 'unknown'
                }
            }

            Mock -CommandName Get-FileProductVersion -MockWith {
                return [System.Version] '16.0.1000'
            }

            Mock -CommandName Set-DscMachineRebootRequired
        }

        It 'Should stop Set before modifying the installation' {
            InModuleScope -ScriptBlock {
                $expectedMessage = $script:mockSetup.localizedData.CannotDetermineProductVersion -f 'SSRS'

                Set-StrictMode -Version 1.0
                $failure = { $script:mockSetup.Set() } | Should-Throw

                $failure.Exception.Message | Should-MatchString ([System.Text.RegularExpressions.Regex]::Escape($expectedMessage))

                $script:mockSetupChanges.Count | Should-Be 0
            }

            Should-NotInvoke -CommandName Set-DscMachineRebootRequired
        }
    }
}

Describe 'SqlRSSetup\GetCurrentState()' -Tag 'GetCurrentState' {
    Context 'When the setup configuration cannot be read' {
        BeforeAll {
            Mock -CommandName Get-SqlDscRSSetupConfiguration -MockWith {
                throw 'Lookup failed'
            }
        }

        It 'Should preserve the lookup error' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlRSSetup] @{ InstanceName = 'SSRS' }

                Set-StrictMode -Version 1.0
                $null = { $mockResource.GetCurrentState(@{ InstanceName = 'SSRS' }) } |
                    Should-Throw -ExceptionMessage '*Lookup failed*'
            }
        }
    }

    Context 'When current state is missing SSRS instance' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName = 'SSRS'
                }
            }

            Mock -CommandName Get-SqlDscRSSetupConfiguration
        }

        It 'Should return the correct values' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $currentState = $script:mockSqlRSSetupInstance.GetCurrentState(
                    @{
                        Name         = 'InstanceName'
                        InstanceName = 'SSRS'
                    }
                )

                $currentState.InstanceName | Should-BeFalsy
            }

            Should-Invoke -CommandName Get-SqlDscRSSetupConfiguration -Exactly -Scope It -Times 1
        }
    }

    Context 'When current state have an SSRS instance' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName = 'SSRS'
                }
            }

            Mock -CommandName Get-SqlDscInstalledInstance -MockWith {
                return @{
                    InstanceName = 'SSRS'
                    InstanceId   = 'MSRS13.SSRS'
                }
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                throw 'Unexpected registry read'
            }

            Mock -CommandName Get-RegistryPropertyValue -MockWith {
                return 'C:\Program Files\SSRS'
            } -ParameterFilter {
                $Name -eq 'InstallRootDirectory' -and $Path -like '*\MSRS13.SSRS\Setup'
            }
        }

        It 'Should return the correct values' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $currentState = $script:mockSqlRSSetupInstance.GetCurrentState(
                    @{
                        Name         = 'InstanceName'
                        InstanceName = 'SSRS'
                    }
                )

                $currentState.InstanceName | Should-Be 'SSRS'
                $currentState.InstallFolder | Should-Be 'C:\Program Files\SSRS'
            }

            Should-Invoke -CommandName Get-SqlDscInstalledInstance -Exactly -Scope It -Times 1
            Should-Invoke -CommandName Get-RegistryPropertyValue -Exactly -Scope It -Times 1
        }
    }
}

Describe 'SqlRSSetup\Modify()' -Tag 'Modify' {
    Context 'When installation specifies Edition None and a product key' {
        BeforeAll {
            Mock -CommandName Install-SqlDscReportingService -MockWith {
                return 0
            }
        }

        It 'Should pass the product key and omit Edition from setup' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResource = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    MediaPath            = 'setup.exe'
                    Edition              = 'None'
                    ProductKey           = 'XXXXX-XXXXX-XXXXX-XXXXX-XXXXX'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                }

                $mockResource.Modify(@{})
            }

            Should-Invoke -CommandName Install-SqlDscReportingService -Exactly -Times 1 -Scope It -ParameterFilter {
                $ProductKey -eq 'XXXXX-XXXXX-XXXXX-XXXXX-XXXXX' -and -not $PesterBoundParameters.ContainsKey('Edition')
            }
        }
    }

    Context 'When the installer returns a failure exit code' {
        BeforeAll {
            Mock -CommandName Install-SqlDscReportingService -MockWith {
                return 1603
            }
        }

        It 'Should report the exit code' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    MediaPath            = 'setup.exe'
                    Edition              = 'Developer'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                }
                $expectedMessage = $script:localizedData.SetupAction_SetupExitMessage -f 1603

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify(@{}) } |
                    Should-Throw -ExceptionMessage "*$expectedMessage*"
            }
        }
    }

    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Install-SqlDscReportingService'
            }
            @{
                Dependency = 'Set-DscMachineRebootRequired'
            }
            @{
                Dependency = 'Get-DscProperty'
            }
        )
    }

    Context 'When <Dependency> fails' -ForEach $failureCases {
        BeforeAll {
            if ($Dependency -ne 'Install-SqlDscReportingService')
            {
                Mock -CommandName Install-SqlDscReportingService -MockWith {
                    return 3010
                }
            }

            Mock -CommandName $Dependency -MockWith {
                throw 'Operation failed'
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    MediaPath            = 'setup.exe'
                    Edition              = 'Developer'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                }

                Set-StrictMode -Version 1.0
                $null = { $mockResource.Modify(@{}) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }
        }
    }

    Context 'When action is Install' {
        Context 'When current state is missing SSRS instance' {
            Context 'When the install command is successful' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'SSRS'
                            Action       = 'Install'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Install-SqlDscReportingService -MockWith {
                        return 0
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'SSRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Install-SqlDscReportingService -Exactly -Scope It -Times 1
                }
            }

            Context 'When the install command returns exit code 3010' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'SSRS'
                            Action       = 'Install'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Install-SqlDscReportingService -MockWith {
                        return 3010
                    }

                    Mock -CommandName Set-DscMachineRebootRequired
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'SSRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Install-SqlDscReportingService -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When current state is missing PBIRS instance' {
            Context 'When the install command is successful' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'PBIRS'
                            Action       = 'Install'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Install-SqlDscPowerBIReportServer -MockWith {
                        return 0
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'PBIRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Install-SqlDscPowerBIReportServer -Exactly -Scope It -Times 1
                }
            }

            Context 'When the install command returns exit code 3010' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'PBIRS'
                            Action       = 'Install'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Install-SqlDscPowerBIReportServer -MockWith {
                        return 3010
                    }

                    Mock -CommandName Set-DscMachineRebootRequired
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'PBIRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Install-SqlDscPowerBIReportServer -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When action is Uninstall' {
        Context 'When current state is missing SSRS instance' {
            Context 'When the uninstall command is successful' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'SSRS'
                            Action       = 'Uninstall'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Uninstall-SqlDscReportingService -MockWith {
                        return 0
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'SSRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Uninstall-SqlDscReportingService -Exactly -Scope It -Times 1
                }
            }

            Context 'When the uninstall command returns exit code 3010' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'SSRS'
                            Action       = 'Uninstall'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Uninstall-SqlDscReportingService -MockWith {
                        return 3010
                    }

                    Mock -CommandName Set-DscMachineRebootRequired
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'SSRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Uninstall-SqlDscReportingService -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When current state is missing PBIRS instance' {
            Context 'When the uninstall command is successful' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'PBIRS'
                            Action       = 'Uninstall'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Uninstall-SqlDscPowerBIReportServer -MockWith {
                        return 0
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'PBIRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Uninstall-SqlDscPowerBIReportServer -Exactly -Scope It -Times 1
                }
            }

            Context 'When the uninstall command returns exit code 3010' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'PBIRS'
                            Action       = 'Uninstall'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Uninstall-SqlDscPowerBIReportServer -MockWith {
                        return 3010
                    }

                    Mock -CommandName Set-DscMachineRebootRequired
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'PBIRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Uninstall-SqlDscPowerBIReportServer -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Scope It -Times 1
                }
            }
        }
    }

    Context 'When action is Repair' {
        Context 'When current state is missing SSRS instance' {
            Context 'When the repair command is successful' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'SSRS'
                            Action       = 'Repair'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Repair-SqlDscReportingService -MockWith {
                        return 0
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'SSRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Repair-SqlDscReportingService -Exactly -Scope It -Times 1
                }
            }

            Context 'When the repair command returns exit code 3010' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'SSRS'
                            Action       = 'Repair'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Repair-SqlDscReportingService -MockWith {
                        return 3010
                    }

                    Mock -CommandName Set-DscMachineRebootRequired
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'SSRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Repair-SqlDscReportingService -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Scope It -Times 1
                }
            }
        }

        Context 'When current state is missing PBIRS instance' {
            Context 'When the repair command is successful' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'PBIRS'
                            Action       = 'Repair'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Repair-SqlDscPowerBIReportServer -MockWith {
                        return 0
                    }
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'PBIRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Repair-SqlDscPowerBIReportServer -Exactly -Scope It -Times 1
                }
            }

            Context 'When the repair command returns exit code 3010' {
                BeforeAll {
                    InModuleScope -ScriptBlock {
                        $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                            InstanceName = 'PBIRS'
                            Action       = 'Repair'
                            MediaPath    = $TestDrive
                        }
                    }

                    Mock -CommandName Repair-SqlDscPowerBIReportServer -MockWith {
                        return 3010
                    }

                    Mock -CommandName Set-DscMachineRebootRequired
                }

                It 'Should return the correct values' {
                    InModuleScope -ScriptBlock {
                        Set-StrictMode -Version 1.0

                        $script:mockSqlRSSetupInstance.Modify(
                            @{
                                Name         = 'InstanceName'
                                InstanceName = 'PBIRS'
                            }
                        )
                    }

                    Should-Invoke -CommandName Repair-SqlDscPowerBIReportServer -Exactly -Scope It -Times 1
                    Should-Invoke -CommandName Set-DscMachineRebootRequired -Exactly -Scope It -Times 1
                }
            }
        }
    }
}

Describe 'SqlRSSetup\AssertProperties()' -Tag 'AssertProperties' {
    BeforeDiscovery {
        $failureCases = @(
            @{
                Dependency = 'Get-Item'
                Option     = 'MediaPath'
            }
            @{
                Dependency = 'Split-Path'
                Option     = 'LogPath'
            }
            @{
                Dependency = 'Split-Path'
                Option     = 'InstallFolder'
            }
        )
    }

    Context 'When <Dependency> fails for <Option>' -ForEach $failureCases {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith {
                return $true
            }

            if ($Dependency -ne 'Get-Item')
            {
                Mock -CommandName Get-Item -MockWith {
                    return [PSCustomObject] @{ Extension = '.exe' }
                }
            }

            Mock -CommandName $Dependency -MockWith {
                throw 'Operation failed'
            }
        }

        It 'Should report the failed operation' {
            InModuleScope -Parameters $_ -ScriptBlock {
                $mockResource = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    MediaPath            = 'setup.exe'
                    Edition              = 'Developer'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                }
                $mockProperties = @{
                    InstanceName         = 'SSRS'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                    Edition              = 'Developer'
                    MediaPath            = 'setup.exe'
                }
                $mockProperties[$Option] = 'setup.exe'

                Set-StrictMode -Version 1.0
                $null = { $mockResource.AssertProperties($mockProperties) } |
                    Should-Throw -ExceptionMessage '*Operation failed*'
            }
        }
    }

    Context 'When the passing invalid instance name' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName = 'INSTANCE'
                    Action       = 'Install'
                    MediaPath    = $TestDrive
                }
            }
        }

        It 'Should throw the correct error message' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $mockExpectedErrorMessage = [System.ArgumentException]::new(($script:mockSqlRSSetupInstance.localizedData.InstanceName_Invalid -f 'INSTANCE'), 'InstanceName').Message

                $null = {
                    $script:mockSqlRSSetupInstance.AssertProperties(
                        @{
                            InstanceName = 'INSTANCE'
                            Action       = 'Install'
                            MediaPath    = $TestDrive
                        }
                    )
                } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage
            }
        }
    }

    Context 'When the parameter Action is set to ''Install''' {
        Context 'When not passing parameter AcceptLicensingTerms' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Action       = 'Install'
                        MediaPath    = $TestDrive
                    }
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.AcceptLicensingTerms_Required
                        ArgumentName = 'AcceptLicensingTerms'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName = 'SSRS'
                                Action       = 'Install'
                                MediaPath    = $TestDrive
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }

        Context 'When passing parameter AcceptLicensingTerms with the value $false' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        MediaPath            = $TestDrive
                        AcceptLicensingTerms = $false
                    }
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.AcceptLicensingTerms_Required
                        ArgumentName = 'AcceptLicensingTerms'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Install'
                                MediaPath            = $TestDrive
                                AcceptLicensingTerms = $false
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }

        Context 'When not passing either parameter ProductKey or Edition' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                        AcceptLicensingTerms = $true
                    }
                }

                Set-Content -Path (Join-Path -Path $TestDrive -ChildPath 'setup.exe') -Value 'This is the mocked setup executable file.'
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.EditionOrProductKeyMissing
                        ArgumentName = 'Edition, ProductKey'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Install'
                                MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                                AcceptLicensingTerms = $true
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }

        Context 'When passing InstallFolder with invalid path' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                        AcceptLicensingTerms = $true
                        Edition              = 'Developer'
                        InstallFolder        = $TestDrive | Join-Path -ChildPath 'MissingParent' | Join-Path -ChildPath 'SSRS'
                    }
                }

                Set-Content -Path (Join-Path -Path $TestDrive -ChildPath 'setup.exe') -Value 'This is the mocked setup executable file.'
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.InstallFolder_ParentMissing -f ($TestDrive | Join-Path -ChildPath 'MissingParent')
                        ArgumentName = 'InstallFolder'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Install'
                                MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                                AcceptLicensingTerms = $true
                                Edition              = 'Developer'
                                InstallFolder        = $TestDrive | Join-Path -ChildPath 'MissingParent' | Join-Path -ChildPath 'SSRS'
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }
    }

    Context 'When the parameter Action is set to ''Repair''' {
        Context 'When not passing parameter AcceptLicensingTerms' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName = 'SSRS'
                        Action       = 'Repair'
                        MediaPath    = $TestDrive
                    }
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.AcceptLicensingTerms_Required
                        ArgumentName = 'AcceptLicensingTerms'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName = 'SSRS'
                                Action       = 'Repair'
                                MediaPath    = $TestDrive
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }

        Context 'When passing parameter AcceptLicensingTerms with the value $false' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Repair'
                        MediaPath            = $TestDrive
                        AcceptLicensingTerms = $false
                    }
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.AcceptLicensingTerms_Required
                        ArgumentName = 'AcceptLicensingTerms'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Repair'
                                MediaPath            = $TestDrive
                                AcceptLicensingTerms = $false
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }

        Context 'When not passing parameter EditionUpgrade, but not either parameter ProductKey or Edition' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Repair'
                        MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                        AcceptLicensingTerms = $true
                        EditionUpgrade       = $true
                    }
                }

                Set-Content -Path (Join-Path -Path $TestDrive -ChildPath 'setup.exe') -Value 'This is the mocked setup executable file.'
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.EditionUpgrade_RequiresKeyOrEdition
                        ArgumentName = 'EditionUpgrade'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Repair'
                                MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                                AcceptLicensingTerms = $true
                                EditionUpgrade       = $true
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }
    }

    Context 'When the passing both parameters Edition and ProductKey' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    Action               = 'Install'
                    MediaPath            = $TestDrive
                    AcceptLicensingTerms = $true
                    Edition              = 'Developer'
                    ProductKey           = 'XXXXX-XXXXX-XXXXX-XXXXX-XXXXX'
                }
            }
        }

        It 'Should throw the correct error message' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $null = {
                    $script:mockSqlRSSetupInstance.AssertProperties(
                        @{
                            InstanceName         = 'SSRS'
                            Action               = 'Install'
                            MediaPath            = $TestDrive
                            AcceptLicensingTerms = $true
                            Edition              = 'Developer'
                            ProductKey           = 'XXXXX-XXXXX-XXXXX-XXXXX-XXXXX'
                        }
                    )
                } | Should-Throw -ExceptionMessage '*DRC0010*'
            }
        }
    }

    Context 'When the passing invalid path for parameter MediaPath' {
        Context 'When the path does not exist' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        MediaPath            = Join-Path -Path $TestDrive -ChildPath 'InvalidFile.exe'
                        AcceptLicensingTerms = $true
                        Edition              = 'Developer'
                    }
                }
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.MediaPath_Invalid -f (Join-Path -Path $TestDrive -ChildPath 'InvalidFile.exe')
                        ArgumentName = 'MediaPath'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Install'
                                MediaPath            = Join-Path -Path $TestDrive -ChildPath 'InvalidFile.exe'
                                AcceptLicensingTerms = $true
                                Edition              = 'Developer'
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }

        Context 'When the path exist but does not reference an executable with extension .exe' {
            BeforeAll {
                InModuleScope -ScriptBlock {
                    $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        MediaPath            = Join-Path -Path $TestDrive -ChildPath 'InvalidFile.txt'
                        AcceptLicensingTerms = $true
                        Edition              = 'Developer'
                    }
                }

                # Create a file in $TestDrive that does not have extension .exe
                Set-Content -Path (Join-Path -Path $TestDrive -ChildPath 'InvalidFile.txt') -Value 'This is a test file.'
            }

            It 'Should throw the correct error message' {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0

                    $getInvalidArgumentRecordParameters = @{
                        Message      = $script:mockSqlRSSetupInstance.localizedData.MediaPath_DoesNotHaveRequiredExtension -f (Join-Path -Path $TestDrive -ChildPath 'InvalidFile.txt')
                        ArgumentName = 'MediaPath'
                    }

                    $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                    $null = {
                        $script:mockSqlRSSetupInstance.AssertProperties(
                            @{
                                InstanceName         = 'SSRS'
                                Action               = 'Install'
                                MediaPath            = Join-Path -Path $TestDrive -ChildPath 'InvalidFile.txt'
                                AcceptLicensingTerms = $true
                                Edition              = 'Developer'
                            }
                        )
                    } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
                }
            }
        }
    }

    Context 'When passing LogPath with invalid path' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    Action               = 'Install'
                    MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                    AcceptLicensingTerms = $true
                    Edition              = 'Developer'
                    LogPath              = $TestDrive | Join-Path -ChildPath 'MissingParent' | Join-Path -ChildPath 'Logs'
                }
            }

            Set-Content -Path (Join-Path -Path $TestDrive -ChildPath 'setup.exe') -Value 'This is the mocked setup executable file.'
        }

        It 'Should throw the correct error message' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $getInvalidArgumentRecordParameters = @{
                    Message      = $script:mockSqlRSSetupInstance.localizedData.LogPath_ParentMissing -f (Join-Path -Path $TestDrive -ChildPath 'MissingParent')
                    ArgumentName = 'LogPath'
                }

                $mockExpectedErrorMessage = Get-InvalidArgumentRecord @getInvalidArgumentRecordParameters

                $null = {
                    $script:mockSqlRSSetupInstance.AssertProperties(
                        @{
                            InstanceName         = 'SSRS'
                            Action               = 'Install'
                            MediaPath            = Join-Path -Path $TestDrive -ChildPath 'setup.exe'
                            AcceptLicensingTerms = $true
                            Edition              = 'Developer'
                            LogPath              = $TestDrive | Join-Path -ChildPath 'MissingParent' | Join-Path -ChildPath 'Logs'
                        }
                    )
                } | Should-Throw -ExceptionMessage $mockExpectedErrorMessage.Exception.Message
            }
        }
    }
}

Describe 'SqlRSSetup\NormalizeProperties()' -Tag 'NormalizeProperties' {
    Context 'When formatting the media path fails' {
        BeforeAll {
            Mock -CommandName Format-Path -MockWith {
                throw 'Invalid path'
            }
        }

        It 'Should propagate the path error' {
            InModuleScope -ScriptBlock {
                $mockResource = [SqlRSSetup] @{ MediaPath = $TestDrive }

                Set-StrictMode -Version 1.0
                $null = { $mockResource.NormalizeProperties(@{ InstanceName = 'SSRS'; MediaPath = $TestDrive }) } |
                    Should-Throw -ExceptionMessage '*Invalid path*'
            }
        }
    }

    Context 'When the passing all path parameters' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                    Edition              = 'Developer'
                    MediaPath            = $TestDrive
                    LogPath              = $TestDrive | Join-Path -ChildPath 'Logs'
                    InstallFolder        = $TestDrive | Join-Path -ChildPath 'SSRS'
                }
            }

            Mock -CommandName Format-Path
        }

        It 'Should call the expected mock' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlRSSetupInstance.NormalizeProperties(
                    @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        AcceptLicensingTerms = $true
                        Edition              = 'Developer'
                        MediaPath            = $TestDrive
                        LogPath              = $TestDrive | Join-Path -ChildPath 'Logs'
                        InstallFolder        = $TestDrive | Join-Path -ChildPath 'SSRS'
                    }
                )
            }

            Should-Invoke -CommandName Format-Path -Exactly -Scope It -Times 3
        }
    }

    Context 'When the passing one path parameter' {
        BeforeAll {
            InModuleScope -ScriptBlock {
                $script:mockSqlRSSetupInstance = [SqlRSSetup] @{
                    InstanceName         = 'SSRS'
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                    Edition              = 'Developer'
                    LogPath              = $TestDrive | Join-Path -ChildPath 'Logs'
                }
            }

            Mock -CommandName Format-Path
        }

        It 'Should call the expected mock' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0

                $script:mockSqlRSSetupInstance.NormalizeProperties(
                    @{
                        InstanceName         = 'SSRS'
                        Action               = 'Install'
                        AcceptLicensingTerms = $true
                        Edition              = 'Developer'
                        LogPath              = $TestDrive | Join-Path -ChildPath 'Logs'
                    }
                )
            }

            Should-Invoke -CommandName Format-Path -Exactly -Scope It -Times 1
        }
    }
}
