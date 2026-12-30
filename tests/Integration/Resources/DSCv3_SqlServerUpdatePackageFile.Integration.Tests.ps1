[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'DscV3Gdr') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
        $script:dscModuleName = 'SqlServerDsc'
        $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'
        $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
        $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')
    }

    It 'Should manage one approved package and export only the requested directory' {
        $directory = New-Item -Path (Join-Path -Path $TestDrive -ChildPath 'Approved') -ItemType 'Directory' -ErrorAction 'Stop'
        $destinationPath = Join-Path -Path $directory.FullName -ChildPath 'SQLServer2022-KB5042211-x64.exe'
        $adjacentPath = Join-Path -Path $directory.FullName -ChildPath 'readme.txt'
        Set-Content -LiteralPath $adjacentPath -Value 'Approved packages' -ErrorAction 'Stop'

        $desired = @{
            DestinationPath = $destinationPath
            KB              = 'KB5042211'
            _exist          = $true
        }

        $desiredJson = $desired | ConvertTo-Json -Compress

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource get @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.DestinationPath | Should-Be $destinationPath
        $result.actualState._exist | Should-BeFalse

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource test @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.DestinationPath | Should-Be $destinationPath
        $result.afterState._exist | Should-BeTrue
        $result.afterState.KB | Should-Be 'KB5042211'

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource test @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue

        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource get @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.DestinationPath | Should-Be $destinationPath
        $result.actualState._exist | Should-BeTrue
        $result.actualState.KB | Should-Be 'KB5042211'

        $timestamp = (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc
        $rawResult = $desiredJson | dsc --trace-level trace --trace-format json resource set @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState._exist | Should-BeTrue
        (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc | Should-Be $timestamp

        $extra = Save-MockSqlServerUpdatePackage -KB 'KB5022375' -ErrorAction 'Stop'
        $extraPath = Join-Path -Path $directory.FullName -ChildPath $extra.Name
        Copy-Item -LiteralPath $extra.FullName -Destination $extraPath -ErrorAction 'Stop'

        $filterJson = @{ Path = $directory.FullName } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $document.resources.Count | Should-Be 2
        $document.resources.properties.DestinationPath | Should-BeCollection @($destinationPath, $extraPath) -IgnoreOrder
        $document.resources.properties.KB | Should-BeCollection @('KB5042211', 'KB5022375') -IgnoreOrder

        foreach ($entry in $document.resources)
        {
            $entry.type | Should-Be $resourceName
            $entry.properties._exist | Should-BeTrue
            ($entry.properties.PSObject.Properties.Name -contains 'Ensure') | Should-BeFalse
            ($null -eq $entry.properties.SourceCredential) | Should-BeTrue
        }

        $absent = @{
            destinationPath = $destinationPath
            _exist          = $false
        }

        $absentJson = $absent | ConvertTo-Json -Compress
        $rawResult = $absentJson | dsc --trace-level trace --trace-format json resource get @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.DestinationPath | Should-Be $destinationPath
        $result.actualState._exist | Should-BeTrue

        $rawResult = $absentJson | dsc --trace-level trace --trace-format json resource test @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $configuration = @{
            '$schema' = 'https://aka.ms/dsc/schemas/v3/bundled/config/document.json'
            resources = @(
                @{
                    name       = 'Remove SqlServerUpdatePackageFile'
                    type       = 'SqlServerDsc/SqlServerUpdatePackageFile'
                    properties = $absent
                }
            )
        }

        $configurationJson = $configuration | ConvertTo-Json -Depth 6 -Compress
        $rawResult = $configurationJson | dsc --trace-level trace --trace-format json config set --file - --output-format json 2>&1 |
            Select-MockDscOutput
        $exitCode = $LASTEXITCODE
        $exitCode | Should-Be 0
        $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $document.hadErrors | Should-BeFalse
        $document.results.Count | Should-Be 1
        $result = $document.results[0].result
        $result.afterState.DestinationPath | Should-Be $destinationPath
        $result.afterState._exist | Should-BeFalse

        $rawResult = $absentJson | dsc --trace-level trace --trace-format json resource get @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.DestinationPath | Should-Be $destinationPath
        $result.actualState._exist | Should-BeFalse
        Assert-MockSqlServerUpdate -ExpectedVersion '16.0.1000.6' -ExpectedBranch 'Rtm' -ErrorAction 'Stop'
        Test-Path -LiteralPath $destinationPath | Should-BeFalse
        Test-Path -LiteralPath $extraPath -PathType 'Leaf' | Should-BeTrue
        Get-Content -LiteralPath $adjacentPath -ErrorAction 'Stop' | Should-Be 'Approved packages'

        $rawResult = $absentJson | dsc --trace-level trace --trace-format json resource test @resourceParameters --file - 2>&1 |
            Select-MockDscOutput
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue
    }

    BeforeDiscovery {
        $invalidFilters = @(
            @{
                Reason = 'a blank directory'
                InputJson = '{"path":" "}'
            }
            @{
                Reason = 'a request for absent packages'
                InputJson = '{"_exist":false}'
            }
        )
    }

    It 'Should reject <Reason>' -ForEach $invalidFilters {
        $PSNativeCommandUseErrorActionPreference = $false
        $diagnostics = $InputJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1 |
            Select-MockDscOutput -DiagnosticLevel 'ERROR'
        $exitCode = $LASTEXITCODE
        $exitCode | Should-NotBe 0
        ($diagnostics -join ' ').Contains('SSUPF0006') | Should-BeTrue
    }

    It 'Should export no packages without a directory filter' {
        $export = Invoke-MockDscResourceExport -ResourceName $resourceName -ErrorAction 'Stop'

        $export.HasPathWarning | Should-BeTrue

        if ($export.IsIncompleteGet)
        {
            Set-ItResult -Skipped -Because 'The PowerShell adapter fails on empty exports (https://github.com/PowerShell/DSC/issues/1954).'
        }

        $export.ExitCode | Should-Be 0
        $document = $export.StandardOutput | ConvertFrom-Json -ErrorAction 'Stop'
        ($document.resources -is [System.Array]) | Should-BeTrue
        $document.resources.Count | Should-Be 0
    }

    It 'Should export no packages from an empty directory' {
        $directory = New-Item -Path (Join-Path -Path $TestDrive -ChildPath 'Empty') -ItemType 'Directory' -ErrorAction 'Stop'
        $filter = @{ Path = $directory.FullName }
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

    It 'Should report a failed read for a package export path that is a file' {
        $file = Join-Path -Path $TestDrive -ChildPath 'not-a-directory.txt'
        Set-Content -LiteralPath $file -Value 'not a directory' -ErrorAction 'Stop'
        $filterJson = @{ Path = $file } | ConvertTo-Json -Compress

        $previousNativeExitCode = $global:LASTEXITCODE
        $previousNativePreference = $PSNativeCommandUseErrorActionPreference
        $PSNativeCommandUseErrorActionPreference = $false

        try
        {
            $diagnostics = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1 |
                Select-MockDscOutput -DiagnosticLevel 'ERROR'
            ($LASTEXITCODE -eq 0) | Should-BeFalse
            ($diagnostics -join ' ').Contains('SSUPF0007') | Should-BeTrue
        }
        finally
        {
            $PSNativeCommandUseErrorActionPreference = $previousNativePreference
            $global:LASTEXITCODE = $previousNativeExitCode
        }
    }
}
