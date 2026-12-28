[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdate'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'DscV3Gdr') {
    BeforeAll {
        $script:dscModuleName = 'SqlServerDsc'
        $script:dscResourceFriendlyName = 'SqlServerUpdate'
        Import-Module -Name $script:dscModuleName -ErrorAction 'Stop'

        $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
        $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')
    }

    It 'Should enforce the GDR build and export a baseline from the running instance' {
        $scripts = Join-Path -Path $PSScriptRoot -ChildPath '../Commands/Scripts'
        & "$scripts/Assert-CISqlServerUpdate.ps1" -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm'

        $fixture = & "$scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5042211'
        Copy-Item -LiteralPath $fixture.FullName -Destination $env:SQLSERVICING_APPROVED_PATH -ErrorAction 'Stop'

        $desired = @{
            InstanceName         = $env:SQLSERVICING_INSTANCE
            Path                 = $env:SQLSERVICING_APPROVED_PATH
            ServicingPolicy      = 'Gdr'
            MinimumVersion       = '16.0.1125.1'
            MaximumVersion       = '16.0.1125.1'
            AcceptLicensingTerms = $true
            SuppressReboot       = $true
        }

        $desiredJson = $desired | ConvertTo-Json -Compress

        $rawResult = $desiredJson | dsc resource get @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.InstanceName | Should-Be $desired.InstanceName
        $result.actualState.InstalledVersion | Should-Be '16.0.1000.6'

        $rawResult = $desiredJson | dsc resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $desiredJson | dsc resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.InstanceName | Should-Be $desired.InstanceName
        $result.afterState.InstalledVersion | Should-Be '16.0.1125.1'
        $result.afterState.ServicingBranch | Should-Be 'Gdr'
        $expected = @{
            ExpectedVersion   = '16.0.1125.1'
            ExpectedKB        = 'KB5042211'
            ExpectedBranch    = 'Gdr'
            RemainingCoverage = 'DSC v3 repeat enforcement and exports'
        }

        & "$scripts/Assert-CISqlServerUpdate.ps1" @expected

        $rawResult = $desiredJson | dsc resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue

        $rawResult = $desiredJson | dsc resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.InstalledVersion | Should-Be '16.0.1125.1'
        & "$scripts/Assert-CISqlServerUpdate.ps1" @expected

        $rawResult = dsc resource export @resourceParameters
        $LASTEXITCODE | Should-Be 0
        $all = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $current = $all.resources |
            Where-Object -FilterScript { $_.properties.InstanceName -eq $desired.InstanceName }
        @($current).Count | Should-Be 1
        $current.type | Should-Be $resourceName
        $current.properties.MinimumVersion | Should-Be '16.0.1125.1'
        $current.properties.ServicingPolicy | Should-Be 'Gdr'

        $filterJson = @{ InstanceName = $desired.InstanceName } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc resource export @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $filtered = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $filtered.resources.Count | Should-Be 1
        $filtered.resources[0].type | Should-Be $resourceName
        $filtered.resources[0].properties.InstanceName | Should-Be $desired.InstanceName
        $filtered.resources[0].properties.MinimumVersion | Should-Be '16.0.1125.1'
        $filtered.resources[0].properties.ServicingPolicy | Should-Be 'Gdr'

        foreach ($entry in @($all.resources) + @($filtered.resources))
        {
            $properties = $entry.properties
            ($null -eq $properties.Credential -and $null -eq $properties.SourceCredential) | Should-BeTrue
            ([System.String]::IsNullOrEmpty($properties.Protocol) -and $null -eq $properties.Port) | Should-BeTrue
            ([System.String]::IsNullOrEmpty($properties.Path) -and
                [System.String]::IsNullOrEmpty($properties.Package) -and
                [System.String]::IsNullOrEmpty($properties.MaximumVersion) -and
                -not $properties.AcceptLicensingTerms) | Should-BeTrue
        }
    }

    It 'Should export no baseline for an instance that is absent' {
        $filterJson = @{ InstanceName = 'DSC_NOT_PRESENT' } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc resource export @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        ($null -ne $document.resources) | Should-BeTrue
        $document.resources.Count | Should-Be 0
    }

    It 'Should reject a blank instance filter' {
        $filterJson = @{ InstanceName = ' ' } | ConvertTo-Json -Compress
        $previousNativeExitCode = $global:LASTEXITCODE
        $previousNativePreference = $PSNativeCommandUseErrorActionPreference
        $PSNativeCommandUseErrorActionPreference = $false

        try
        {
            $diagnostics = $filterJson | dsc resource export @resourceParameters --file - 2>&1
            ($LASTEXITCODE -eq 0) | Should-BeFalse
            ($diagnostics -join [System.Environment]::NewLine) | Should-MatchString 'InstanceName'
        }
        finally
        {
            $PSNativeCommandUseErrorActionPreference = $previousNativePreference
            # Keep the expected failure from becoming the CI task's exit code.
            $global:LASTEXITCODE = $previousNativeExitCode
        }
    }
}
