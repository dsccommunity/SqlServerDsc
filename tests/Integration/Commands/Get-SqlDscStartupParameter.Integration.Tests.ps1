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
}

BeforeAll {
    $script:moduleName = 'SqlServerDsc'

    # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
    # PowerShell class types to get new identities, breaking type comparisons.
    Import-Module -Name $script:moduleName -ErrorAction 'Stop'
}

# cSpell: ignore DSCSQLTEST
Describe 'Get-SqlDscStartupParameter' -Tag @('Integration_SQL2017', 'Integration_SQL2019', 'Integration_SQL2022', 'Integration_SQL2025') {
    BeforeAll {
        Write-Verbose -Message ('Running integration test as user ''{0}''.' -f $env:UserName) -Verbose

        $script:mockInstanceName = 'DSCSQLTEST'
        $script:mockServerName = Get-ComputerName
    }

    Context 'When using parameter set ByServerName' {
        Context 'When getting startup parameters with default parameters' {
            It 'Should return a StartupParameters object for the test instance' {
                $result = Get-SqlDscStartupParameter -InstanceName $script:mockInstanceName -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType (InModuleScope -ModuleName $script:moduleName -ScriptBlock { [StartupParameters] })
                $result.DataFilePath | Should-BeTruthy
                $result.LogFilePath | Should-BeTruthy
                $result.ErrorLogPath | Should-BeTruthy
            }
        }

        Context 'When getting startup parameters for a specific instance' {
            It 'Should return a StartupParameters object for the specified instance' {
                $result = Get-SqlDscStartupParameter -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType (InModuleScope -ModuleName $script:moduleName -ScriptBlock { [StartupParameters] })
                $result.DataFilePath | Should-BeTruthy
                $result.LogFilePath | Should-BeTruthy
                $result.ErrorLogPath | Should-BeTruthy
            }
        }

        Context 'When getting startup parameters for a specific server name' {
            It 'Should return a StartupParameters object for the specified server' {
                $result = Get-SqlDscStartupParameter -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType (InModuleScope -ModuleName $script:moduleName -ScriptBlock { [StartupParameters] })
                $result.DataFilePath | Should-BeTruthy
                $result.LogFilePath | Should-BeTruthy
                $result.ErrorLogPath | Should-BeTruthy
            }
        }

        Context 'When getting startup parameters for a non-existent instance' {
            It 'Should throw an error when the instance does not exist' {
                {
                    Get-SqlDscStartupParameter -ServerName $script:mockServerName -InstanceName 'NonExistentInstance' -ErrorAction 'Stop'
                } | Should-Throw -FullyQualifiedErrorId 'GSDSP0001,Get-SqlDscStartupParameter'
            }
        }
    }

    Context 'When using parameter set ByServiceObject' {
        BeforeAll {
            $script:serviceObject = Get-SqlDscManagedComputerService -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
        }

        Context 'When getting startup parameters using a service object' {
            It 'Should return a StartupParameters object for the service object' {
                $result = Get-SqlDscStartupParameter -ServiceObject $script:serviceObject -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType (InModuleScope -ModuleName $script:moduleName -ScriptBlock { [StartupParameters] })
                $result.DataFilePath | Should-BeTruthy
                $result.LogFilePath | Should-BeTruthy
                $result.ErrorLogPath | Should-BeTruthy
            }
        }

        Context 'When getting startup parameters using pipeline input' {
            It 'Should accept ServiceObject from pipeline and return StartupParameters' {
                $result = $script:serviceObject | Get-SqlDscStartupParameter -ErrorAction 'Stop'

                $result | Should-BeTruthy
                $result | Should-HaveType (InModuleScope -ModuleName $script:moduleName -ScriptBlock { [StartupParameters] })
                $result.DataFilePath | Should-BeTruthy
                $result.LogFilePath | Should-BeTruthy
                $result.ErrorLogPath | Should-BeTruthy
            }
        }

        Context 'When passing wrong service type' {
            BeforeAll {
                # Get a non-DatabaseEngine service for testing
                $script:wrongServiceObject = Get-SqlDscManagedComputerService -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ServiceType 'SqlServerAgent' -ErrorAction 'Stop'
            }

            It 'Should throw an error when the service type is not DatabaseEngine' {
                {
                    Get-SqlDscStartupParameter -ServiceObject $script:wrongServiceObject -ErrorAction 'Stop'
                } | Should-Throw
            }
        }
    }

    # BEGIN TEMPORARY SQL STARTUP LOG PATH BOUNDARY DIAGNOSTICS.
    Context 'When the focused replay uses the direct WMI collector' {
        It 'Should read one startup log argument from the provider' -Skip:($env:SQLSERVERDSC_TRACE_STARTUP_FAIL_FAST -cne '1') {
            $reader = Get-SqlDscManagedComputerService -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
            $startupType = InModuleScope -ModuleName $script:moduleName -ScriptBlock { [StartupParameters] }

            $paths = $startupType::ReadReplayProviderLogPaths($reader)

            @($paths).Count | Should-Be 1
            $paths[0] | Should-MatchString '^-l'
        }
    }
    # END TEMPORARY SQL STARTUP LOG PATH BOUNDARY DIAGNOSTICS.

    Context 'When validating output properties' {
        BeforeAll {
            $script:result = Get-SqlDscStartupParameter -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ErrorAction 'Stop'
        }

        It 'Should return an object with expected DataFilePath property' {
            $script:result.DataFilePath | Should-BeTruthy
            $script:result.DataFilePath | Should-HaveType ([System.String])
            $script:result.DataFilePath | Should-MatchString '\.mdf$'
        }

        It 'Should return an object with expected LogFilePath property' {
            # BEGIN TEMPORARY SQL STARTUP LOG PATH DIAGNOSTICS: compare
            # the parser input, parsed path, and persisted -l value on failure.
            # After you identify the cause, remove this block and keep the assertions below.
            if (-not $script:result.LogFilePath -or @(@($script:result.LogFilePath) -notmatch '\.ldf$').Count -gt 0)
            {
                try
                {
                    $windowsBuild = [System.Environment]::OSVersion.Version
                    $windowsVersionKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
                    $windowsRevision = Get-ItemPropertyValue -Path $windowsVersionKey -Name 'UBR' -ErrorAction 'SilentlyContinue'
                    $imageVersion = if ($env:ImageVersion) { $env:ImageVersion } else { 'not available' }
                    $imageOS = if ($env:ImageOS) { $env:ImageOS } else { 'not available' }

                    Write-Verbose -Message ('LogFilePath environment: Windows {0}; UBR {1}; PowerShell {2} {3}; .NET {4}; runner image {5} {6}.' -f
                        $windowsBuild, $windowsRevision, $PSVersionTable.PSEdition, $PSVersionTable.PSVersion, [System.Environment]::Version, $imageOS, $imageVersion) -Verbose

                    $smoServiceType = 'Microsoft.SqlServer.Management.Smo.Wmi.Service' -as [System.Type]

                    if ($smoServiceType)
                    {
                        $smoAssembly = $smoServiceType.Assembly
                        $smoFileVersion = $smoAssembly.GetCustomAttributes([System.Reflection.AssemblyFileVersionAttribute], $false) |
                            Select-Object -First 1 -ExpandProperty Version

                        Write-Verbose -Message ('LogFilePath environment: SMO/WMI {0}; file version {1}.' -f $smoAssembly.GetName().FullName, $smoFileVersion) -Verbose
                    }
                }
                catch
                {
                    Write-Verbose -Message ('LogFilePath environment: Could not collect runtime versions ({0}).' -f $_.Exception.GetType().Name) -Verbose
                }

                # Log only the -l argument, not the complete startup parameter string.
                $writeLogPathDiagnostic = {
                    param (
                        [System.String] $Source,
                        [System.String] $Value
                    )

                    $codeUnits = ($Value.ToCharArray() | ForEach-Object -Process { 'U+{0:X4}' -f [System.Int32] $_ }) -join ' '
                    Write-Verbose -Message ('LogFilePath diagnostic: {0} ({1} code units): {2}' -f $Source, $Value.Length, $codeUnits) -Verbose
                }

                try
                {
                    # This is a new SMO/WMI read, not the original parser input.
                    $diagnosticService = Get-SqlDscManagedComputerService -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'

                    if (-not $diagnosticService)
                    {
                        throw 'No Database Engine service was returned for the diagnostic read.'
                    }

                    $wmiLogParameters = ([System.String] $diagnosticService.StartupParameters -csplit ';') -cmatch '^-l'

                    foreach ($parameter in $wmiLogParameters)
                    {
                        & $writeLogPathDiagnostic -Source 'SMO/WMI -l (separate read)' -Value $parameter
                    }

                    if (-not $wmiLogParameters)
                    {
                        Write-Verbose -Message 'LogFilePath diagnostic: No -l argument found in the separate SMO/WMI read.' -Verbose
                    }
                }
                catch
                {
                    Write-Verbose -Message ('LogFilePath diagnostic: Could not read SMO/WMI startup parameters ({0}).' -f $_.Exception.GetType().Name) -Verbose
                }

                foreach ($path in $script:result.LogFilePath)
                {
                    & $writeLogPathDiagnostic -Source 'Parsed LogFilePath' -Value $path
                }

                try
                {
                    $sqlInstanceNameKey = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL'
                    $sqlInstanceId = Get-ItemPropertyValue -Path $sqlInstanceNameKey -Name $script:mockInstanceName -ErrorAction 'Stop'
                    $sqlParametersKey = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\MSSQLServer\Parameters' -f $sqlInstanceId
                    $sqlParameters = Get-ItemProperty -Path $sqlParametersKey -ErrorAction 'Stop'
                    $registryLogParameters = $sqlParameters.PSObject.Properties | Where-Object -FilterScript {
                        $_.Name -match '^SQLArg\d+$' -and $_.Value -cmatch '^-l'
                    }

                    foreach ($parameter in $registryLogParameters)
                    {
                        & $writeLogPathDiagnostic -Source ('Registry {0}' -f $parameter.Name) -Value $parameter.Value
                    }

                    if (-not $registryLogParameters)
                    {
                        Write-Verbose -Message 'LogFilePath diagnostic: No -l argument found in the registry.' -Verbose
                    }

                    $sqlSetupKey = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\Setup' -f $sqlInstanceId
                    $sqlPatchLevel = Get-ItemPropertyValue -Path $sqlSetupKey -Name 'PatchLevel' -ErrorAction 'SilentlyContinue'

                    if ($sqlPatchLevel)
                    {
                        Write-Verbose -Message ('LogFilePath environment: SQL Server Setup PatchLevel {0}.' -f $sqlPatchLevel) -Verbose
                    }
                }
                catch
                {
                    Write-Verbose -Message ('LogFilePath diagnostic: Could not read the registry ({0}).' -f $_.Exception.GetType().Name) -Verbose
                }
            }
            # END TEMPORARY SQL STARTUP LOG PATH DIAGNOSTICS

            $script:result.LogFilePath | Should-BeTruthy
            $script:result.LogFilePath | Should-HaveType ([System.String])
            $script:result.LogFilePath | Should-MatchString '\.ldf$'
        }

        It 'Should return an object with expected ErrorLogPath property' {
            $script:result.ErrorLogPath | Should-BeTruthy
            $script:result.ErrorLogPath | Should-HaveType ([System.String])
            $script:result.ErrorLogPath | Should-MatchString 'ERRORLOG$'
        }

        It 'Should return TraceFlag property as expected type' {
            # TraceFlag can be null, a single UInt32, or an array
            if ($null -ne $script:result.TraceFlag) {
                # Check if it's either a single UInt32 or UInt32 array
                ($script:result.TraceFlag -is [System.UInt32]) -or ($script:result.TraceFlag -is [System.UInt32[]]) | Should-BeTrue -Because 'TraceFlag can be a single value or array depending on how many flags are set'
            } else {
                $script:result.TraceFlag | Should-BeFalsy -Because 'TraceFlag can be empty/null if no trace flags are set'
            }
        }

        It 'Should return InternalTraceFlag property as expected type' {
            # InternalTraceFlag can be null, a single UInt32, or an array
            if ($null -ne $script:result.InternalTraceFlag) {
                # Check if it's either a single UInt32 or UInt32 array
                ($script:result.InternalTraceFlag -is [System.UInt32]) -or ($script:result.InternalTraceFlag -is [System.UInt32[]]) | Should-BeTrue -Because 'InternalTraceFlag can be a single value or array depending on how many flags are set'
            } else {
                $script:result.InternalTraceFlag | Should-BeFalsy -Because 'InternalTraceFlag can be empty/null if no internal trace flags are set'
            }
        }
    }

    Context 'When comparing results from different parameter sets' {
        It 'Should return the same results for ByServerName and ByServiceObject parameter sets' {
            $resultByServerName = Get-SqlDscStartupParameter -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ErrorAction 'Stop'

            $serviceObject = Get-SqlDscManagedComputerService -ServerName $script:mockServerName -InstanceName $script:mockInstanceName -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
            $resultByServiceObject = Get-SqlDscStartupParameter -ServiceObject $serviceObject -ErrorAction 'Stop'

            $resultByServerName.DataFilePath | Should-BeCollection $resultByServiceObject.DataFilePath
            $resultByServerName.LogFilePath | Should-BeCollection $resultByServiceObject.LogFilePath
            $resultByServerName.ErrorLogPath | Should-BeCollection $resultByServiceObject.ErrorLogPath

            $resultByServerName.TraceFlag | Should-BeNull
            $resultByServerName.InternalTraceFlag | Should-BeNull
        }
    }
}
