[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlRSSetup'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_PowerBI' {
    BeforeAll {
        $script:dscModuleName = 'SqlServerDsc'
        $script:dscResourceFriendlyName = 'SqlRSSetup'
        $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
        $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')
        $tempFolder = Get-TemporaryFolder
        $installers = @{
            SSRS  = Join-Path -Path $tempFolder -ChildPath 'SQLServerReportingServices.exe'
            PBIRS = Join-Path -Path $tempFolder -ChildPath 'PowerBIReportServer.exe'
        }

        $PSNativeCommandUseErrorActionPreference = $false
        $dscVersion = dsc --version

        if ($LASTEXITCODE -ne 0)
        {
            throw 'Cannot determine the DSC version.'
        }

        # PowerShell/DSC#1775 omits unset optional properties after preview.5.
        $writesNulls = $dscVersion -match '\b3\.4\.0-preview\.5\b'
    }

    It 'Should advertise export and preserve the required setup properties' {
        $module = Get-Module -Name $script:dscModuleName -ListAvailable | Select-Object -First 1
        $manifestPath = Join-Path -Path $module.ModuleBase -ChildPath 'SqlServerDsc.SqlRSSetup.dsc.adaptedResource.json'
        $manifest = Get-Content -LiteralPath $manifestPath -Raw -ErrorAction 'Stop' |
            ConvertFrom-Json -ErrorAction 'Stop'

        $manifest.type | Should-Be $resourceName
        ($manifest.capabilities -contains 'export') | Should-BeTrue
        $manifest.schema.properties.edition.anyOf[0].enum | Should-BeCollection -IgnoreOrder -Expected @(
            'None', 'Developer', 'Evaluation', 'ExpressAdvanced'
        )
        $manifest.schema.required | Should-BeCollection -IgnoreOrder -Expected @(
            'instanceName', 'action', 'acceptLicensingTerms', 'mediaPath'
        )
    }

    Context 'When installing Power BI Report Server alongside Reporting Services' {
        BeforeDiscovery {
            $missingPath = 'C:\SqlRSSetup-MissingMedia\Setup.exe'
            $exportCases = @(
                @{
                    Scenario = 'without input'
                    Filter   = $null
                    Names    = @('SSRS', 'PBIRS')
                }
                @{
                    Scenario = 'with the SSRS filter'
                    Filter   = @{ instanceName = 'SSRS' }
                    Names    = @('SSRS')
                }
                @{
                    Scenario = 'with the PBIRS filter'
                    Filter   = @{ instanceName = 'PBIRS' }
                    Names    = @('PBIRS')
                }
                @{
                    Scenario = 'with only a media path'
                    Filter   = @{ mediaPath = $missingPath }
                    Names    = @('SSRS', 'PBIRS')
                }
                @{
                    Scenario = 'with an instance name and a media path'
                    Filter   = @{
                        instanceName = 'PBIRS'
                        mediaPath    = $missingPath
                    }
                    Names    = @('PBIRS')
                }
            )
        }

        BeforeAll {
            $folders = @{
                SSRS  = Join-Path -Path $env:ProgramFiles -ChildPath 'SSRS'
                PBIRS = Join-Path -Path $env:ProgramFiles -ChildPath 'Microsoft Power BI Report Server'
            }
            $desired = @{
                InstanceName         = 'PBIRS'
                AcceptLicensingTerms = $true
                Action               = 'Install'
                MediaPath            = $installers.PBIRS
                InstallFolder        = $folders.PBIRS
                Edition              = 'Developer'
                SuppressRestart      = $true
                LogPath              = Join-Path -Path $tempFolder -ChildPath 'PBIRS.log'
                VersionUpgrade       = $true
            }
            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should report that PBIRS is absent' {
            $outputJson = $desiredJson |
                dsc --trace-level trace resource get --resource $resourceName --output-format pretty-json --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            # Some adapters return the requested key even if the resource returns a null key.
            ($result.actualState.instanceName -in @($null, '', 'PBIRS')) | Should-BeTrue
            ([System.String]::IsNullOrEmpty($result.actualState.installFolder)) | Should-BeTrue
            $installed = Get-SqlDscInstalledInstance -ServiceType 'ReportingServices' -InstanceName 'PBIRS' -ErrorAction 'Stop'
            $installed | Should-BeNull
        }

        It 'Should report that installation is necessary' {
            $outputJson = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.inDesiredState | Should-BeFalse
        }

        It 'Should install PBIRS in the requested folder' {
            $outputJson = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.afterState.instanceName | Should-Be 'PBIRS'
            $result.afterState.installFolder | Should-Be $folders.PBIRS
        }

        It 'Should report compliance after installation' {
            $outputJson = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.inDesiredState | Should-BeTrue
        }

        It 'Should return the installed PBIRS instance' {
            $outputJson = $desiredJson | dsc --trace-level trace resource get @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.actualState.instanceName | Should-Be 'PBIRS'
            $result.actualState.installFolder | Should-Be $folders.PBIRS
        }

        It 'Should export the expected installations <Scenario>' -ForEach $exportCases {
            $expectedPath = '{change to correct path}'

            if ($null -eq $Filter)
            {
                $outputJson = dsc --trace-level trace resource export @resourceParameters
            }
            else
            {
                if ($Filter.ContainsKey('mediaPath'))
                {
                    $expectedPath = $Filter.mediaPath
                    Test-Path -LiteralPath $expectedPath | Should-BeFalse
                }

                $filterJson = $Filter | ConvertTo-Json -Compress
                $outputJson = $filterJson | dsc --trace-level trace resource export @resourceParameters --file -
            }

            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $document.resources.Count | Should-Be $Names.Count

            foreach ($name in $Names)
            {
                $matchesForName = @($document.resources | Where-Object -FilterScript {
                    $_.properties.instanceName -ceq $name
                })

                $matchesForName.Count | Should-Be 1
                $matchesForName[0].type | Should-Be $resourceName
                $settings = $matchesForName[0].properties
                $settings.installFolder | Should-Be $folders[$name]
                $settings.action | Should-Be 'Install'
                $settings.acceptLicensingTerms | Should-BeTrue
                ($settings.mediaPath -ceq $expectedPath) | Should-BeTrue
                $settings.edition | Should-Be 'Developer'

                # Only preview.5 can include the unused setup properties, and only as null.
                $allowed = @('instanceName', 'installFolder', 'action', 'acceptLicensingTerms', 'mediaPath', 'edition', 'timeout')

                if ($writesNulls)
                {
                    $unused = @('productKey', 'editionUpgrade', 'logPath', 'suppressRestart', 'forceRestart', 'versionUpgrade')
                    foreach ($property in $unused)
                    {
                        ($null -eq $settings.$property) | Should-BeTrue
                    }

                    $allowed += $unused
                }

                $unexpected = $settings.PSObject.Properties.Name | Where-Object -FilterScript { $_ -notin $allowed }
                ($null -eq $unexpected) | Should-BeTrue

                $testSettings = $settings.PSObject.Copy()
                $testSettings.mediaPath = $installers[$settings.instanceName]

                if ($writesNulls)
                {
                    foreach ($property in $settings.PSObject.Properties)
                    {
                        if ($null -eq $property.Value)
                        {
                            $testSettings.PSObject.Properties.Remove($property.Name)
                        }
                    }
                }

                $testJson = $testSettings | ConvertTo-Json -Compress
                $testOutput = $testJson | dsc --trace-level trace resource test @resourceParameters --file -
                $LASTEXITCODE | Should-Be 0
                Write-Verbose -Message ($testOutput -join [System.Environment]::NewLine) -Verbose
                $result = $testOutput | ConvertFrom-Json -ErrorAction 'Stop'
                $result.inDesiredState | Should-BeTrue
            }
        }

        BeforeDiscovery {
            $invalidFilters = @(
                @{
                    Scenario = 'an unsupported instance name'
                    Json     = '{"instanceName":"Invalid"}'
                    ErrorId  = 'SRSS0019'
                }
                @{
                    Scenario = 'a blank instance name'
                    Json     = '{"instanceName":" "}'
                    ErrorId  = 'SRSS0019'
                }
                @{
                    Scenario = 'an unsupported setup property'
                    Json     = '{"action":"Install"}'
                    ErrorId  = 'SRSS0025'
                }
            )
        }

        It 'Should reject <Scenario> with the resource validation error' -ForEach $invalidFilters {
            $diagnostics = $Json |
                dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1
            $exitCode = $LASTEXITCODE
            # Do not let an expected nonzero exit code fail the pipeline task.
            $global:LASTEXITCODE = 0

            $traceText = $diagnostics -join [System.Environment]::NewLine
            Write-Verbose -Message $traceText -Verbose
            ($exitCode -ne 0) | Should-BeTrue
            $traceText | Should-MatchString ('(?m)^(?=.*"level"\s*:\s*"ERROR").*' + $ErrorId)
        }
    }

    Context 'When the installed SSRS version is unavailable to the edition provider' {
        BeforeAll {
            # The prerequisite installs SSRS on the disposable worker and stops its service.
            # Hide only the version used to locate WMI. Keep the installation registered.
            $versionPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\SSRS\MSSQLServer\CurrentVersion'
            $versionHidden = $false
            $savedName = 'SqlRSSetupTest-' + [System.Guid]::NewGuid().ToString()
            $originalVersion = Get-ItemPropertyValue -LiteralPath $versionPath -Name 'CurrentVersion' -ErrorAction 'Stop'
            Rename-ItemProperty -LiteralPath $versionPath -Name 'CurrentVersion' -NewName $savedName -ErrorAction 'Stop'
            $versionHidden = $true
        }

        AfterAll {
            if ($versionHidden)
            {
                Rename-ItemProperty -LiteralPath $versionPath -Name $savedName -NewName 'CurrentVersion' -ErrorAction 'Stop'
                $restored = Get-ItemPropertyValue -LiteralPath $versionPath -Name 'CurrentVersion' -ErrorAction 'Stop'

                if ($restored -ne $originalVersion)
                {
                    throw 'Could not restore the SSRS version.'
                }
            }
        }

        It 'Should export SSRS with Edition set to None and a product key placeholder' {
            $outputJson = '{"instanceName":"SSRS"}' |
                dsc --trace-level trace resource export @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($outputJson -join [System.Environment]::NewLine) -Verbose
            $document = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $document.resources.Count | Should-Be 1
            $document.resources[0].type | Should-Be $resourceName
            $settings = $document.resources[0].properties
            $settings.instanceName | Should-Be 'SSRS'
            $settings.installFolder | Should-Be (Join-Path -Path $env:ProgramFiles -ChildPath 'SSRS')
            $settings.action | Should-Be 'Install'
            $settings.acceptLicensingTerms | Should-BeTrue
            $settings.mediaPath | Should-Be '{change to correct path}'
            ($settings.productKey -ceq '{change to correct product key, or remove parameter and set edition instead}') |
                Should-BeTrue
            $settings.edition | Should-Be 'None'

            $unexpected = $settings.PSObject.Properties.Name -match 'credential|login|userName|password'
            $unexpected.Count | Should-Be 0

            $testSettings = $settings.PSObject.Copy()
            $testSettings.mediaPath = $installers[$settings.instanceName]

            if ($writesNulls)
            {
                foreach ($property in $settings.PSObject.Properties)
                {
                    if ($null -eq $property.Value)
                    {
                        $testSettings.PSObject.Properties.Remove($property.Name)
                    }
                }
            }

            $testJson = $testSettings | ConvertTo-Json -Compress
            $testOutput = $testJson | dsc --trace-level trace resource test @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            Write-Verbose -Message ($testOutput -join [System.Environment]::NewLine) -Verbose
            $result = $testOutput | ConvertFrom-Json -ErrorAction 'Stop'
            $result.inDesiredState | Should-BeTrue
        }
    }
}
