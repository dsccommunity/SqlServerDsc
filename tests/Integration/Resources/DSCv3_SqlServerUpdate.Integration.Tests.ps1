[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdate'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'DscV3Gdr') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
        $script:dscModuleName = 'SqlServerDsc'
        $script:dscResourceFriendlyName = 'SqlServerUpdate'
        Import-Module -Name $script:dscModuleName -ErrorAction 'Stop'

        $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
        $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')
    }

    It 'Should enforce the GDR build and export a baseline from the running instance' {
        Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm' -ErrorAction 'Stop'

        $fixture = Save-MockSqlServerUpdatePackage -KB 'KB5042211' -ErrorAction 'Stop'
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

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource get @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.InstanceName | Should-Be $desired.InstanceName
        $result.actualState.InstalledVersion | Should-Be '16.0.1000.6'

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource test @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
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

        Assert-MockSqlServerUpdate @expected -ErrorAction 'Stop'

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource test @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.InstalledVersion | Should-Be '16.0.1125.1'
        Assert-MockSqlServerUpdate @expected -ErrorAction 'Stop'

        $rawResult = dsc --trace-level trace --trace-format json resource export @resourceParameters 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $all = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $current = $all.resources |
            Where-Object -FilterScript { $_.properties.InstanceName -eq $desired.InstanceName }
        @($current).Count | Should-Be 1
        $current.type | Should-Be $resourceName
        $current.properties.MinimumVersion | Should-Be '16.0.1125.1'
        $current.properties.ServicingPolicy | Should-Be 'Gdr'

        $filterJson = @{ InstanceName = $desired.InstanceName } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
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
        $filter = @{ InstanceName = 'DSC_NOT_PRESENT' }
        $export = Invoke-MockDscResourceExport -ResourceName $resourceName -Filter $filter -ErrorAction 'Stop'

        if ($export.IsIncompleteGet)
        {
            Set-ItResult -Skipped -Because 'The PowerShell adapter fails on empty exports (https://github.com/PowerShell/DSC/issues/1954).'
        }

        $export.ExitCode | Should-Be 0
        $document = $export.StandardOutput | ConvertFrom-Json -ErrorAction 'Stop'
        ($document.resources -is [System.Array]) | Should-BeTrue
        $document.resources.Count | Should-Be 0
    }

    It 'Should reject a blank instance filter' {
        $filterJson = @{ InstanceName = ' ' } | ConvertTo-Json -Compress
        $previousNativeExitCode = $global:LASTEXITCODE
        $previousNativePreference = $PSNativeCommandUseErrorActionPreference
        $PSNativeCommandUseErrorActionPreference = $false

        try
        {
            $diagnostics = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1 |
                Select-MockDscOutput -DiagnosticLevel 'ERROR'
            ($LASTEXITCODE -eq 0) | Should-BeFalse
            ($diagnostics -join ' ').Contains('InstanceName') | Should-BeTrue
        }
        finally
        {
            $PSNativeCommandUseErrorActionPreference = $previousNativePreference
            # Keep the expected failure from becoming the CI task's exit code.
            $global:LASTEXITCODE = $previousNativeExitCode
        }
    }
}
