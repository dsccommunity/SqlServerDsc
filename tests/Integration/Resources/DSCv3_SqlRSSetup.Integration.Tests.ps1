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
        $PSNativeCommandUseErrorActionPreference = $false
    }

    It 'Should advertise export and preserve the required setup properties' {
        $module = Get-Module -Name $script:dscModuleName -ListAvailable | Select-Object -First 1
        $manifestPath = Join-Path -Path $module.ModuleBase -ChildPath 'SqlServerDsc.SqlRSSetup.dsc.adaptedResource.json'
        $manifest = Get-Content -LiteralPath $manifestPath -Raw -ErrorAction 'Stop' |
            ConvertFrom-Json -ErrorAction 'Stop'

        $manifest.type | Should-Be $resourceName
        ($manifest.capabilities -contains 'export') | Should-BeTrue
        $manifest.schema.required | Should-ContainCollection -IgnoreOrder -Expected @(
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
            $tempFolder = Get-TemporaryFolder
            $folders = @{
                SSRS  = Join-Path -Path $env:ProgramFiles -ChildPath 'SSRS'
                PBIRS = Join-Path -Path $env:ProgramFiles -ChildPath 'Microsoft Power BI Report Server'
            }
            $desired = @{
                InstanceName         = 'PBIRS'
                AcceptLicensingTerms = $true
                Action               = 'Install'
                MediaPath            = Join-Path -Path $tempFolder -ChildPath 'PowerBIReportServer.exe'
                InstallFolder        = $folders.PBIRS
                Edition              = 'Developer'
                SuppressRestart      = $true
                LogPath              = Join-Path -Path $tempFolder -ChildPath 'PBIRS.log'
                VersionUpgrade       = $true
            }
            $desiredJson = $desired | ConvertTo-Json -Compress
        }

        It 'Should report that PBIRS is absent' {
            $outputJson = $desiredJson | dsc resource get @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            ([System.String]::IsNullOrEmpty($result.actualState.installFolder)) | Should-BeTrue
        }

        It 'Should report that installation is necessary' {
            $outputJson = $desiredJson | dsc resource test @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.inDesiredState | Should-BeFalse
        }

        It 'Should install PBIRS in the requested folder' {
            $outputJson = $desiredJson | dsc resource set @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.afterState.instanceName | Should-Be 'PBIRS'
            $result.afterState.installFolder | Should-Be $folders.PBIRS
        }

        It 'Should report compliance after installation' {
            $outputJson = $desiredJson | dsc resource test @resourceParameters --file -
            $LASTEXITCODE | Should-Be 0
            $result = $outputJson | ConvertFrom-Json -ErrorAction 'Stop'
            $result.inDesiredState | Should-BeTrue
        }

        It 'Should export the expected installations <Scenario>' -ForEach $exportCases {
            $expectedPath = '{change to correct path}'

            if ($null -eq $Filter)
            {
                $outputJson = dsc resource export @resourceParameters 2>$null
            }
            else
            {
                if ($Filter.ContainsKey('mediaPath'))
                {
                    $expectedPath = $Filter.mediaPath
                    Test-Path -LiteralPath $expectedPath | Should-BeFalse
                }

                $filterJson = $Filter | ConvertTo-Json -Compress
                $outputJson = $filterJson | dsc resource export @resourceParameters --file - 2>$null
            }

            $LASTEXITCODE | Should-Be 0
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

                # Only setup settings may appear. This also excludes keys, credentials and sign-in names.
                $allowed = @('instanceName', 'installFolder', 'action', 'acceptLicensingTerms', 'mediaPath', 'edition', 'timeout')
                $unexpected = $settings.PSObject.Properties.Name | Where-Object -FilterScript { $_ -notin $allowed }
                ($null -eq $unexpected) | Should-BeTrue
            }
        }

        It 'Should reject an unsupported instance name with the resource validation error' {
            $diagnostics = '{"instanceName":"Invalid"}' | dsc resource export @resourceParameters --file - 2>&1
            $exitCode = $LASTEXITCODE
            $global:LASTEXITCODE = 0

            ($exitCode -ne 0) | Should-BeTrue
            (($diagnostics -join ' ') -match 'SRSS0019') | Should-BeTrue
        }
    }
}
