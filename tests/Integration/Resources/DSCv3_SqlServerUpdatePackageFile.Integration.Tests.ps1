[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_SQL2022' -Skip:($env:SQLSERVICING_SUITE -ne 'DscV3Gdr') {
    BeforeAll {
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
            Ensure          = 'Present'
        }

        $desiredJson = $desired | ConvertTo-Json -Compress

        $rawResult = $desiredJson | dsc resource get @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.DestinationPath | Should-Be $destinationPath
        $result.actualState.Ensure | Should-Be 'Absent'

        $rawResult = $desiredJson | dsc resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $desiredJson | dsc resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.DestinationPath | Should-Be $destinationPath
        $result.afterState.Ensure | Should-Be 'Present'
        $result.afterState.KB | Should-Be 'KB5042211'

        $rawResult = $desiredJson | dsc resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue

        $timestamp = (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc
        $rawResult = $desiredJson | dsc resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.Ensure | Should-Be 'Present'
        (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc | Should-Be $timestamp

        $extra = & "$PSScriptRoot/../Commands/Scripts/Save-CISqlServerUpdatePackage.ps1" -KB 'KB5022375'
        $extraPath = Join-Path -Path $directory.FullName -ChildPath $extra.Name
        Copy-Item -LiteralPath $extra.FullName -Destination $extraPath -ErrorAction 'Stop'

        $rawResult = dsc resource export @resourceParameters
        $LASTEXITCODE | Should-Be 0
        $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        ($null -ne $document.resources) | Should-BeTrue
        $document.resources.Count | Should-Be 0

        $filterJson = @{ Path = $directory.FullName } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc resource export @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $document.resources.Count | Should-Be 2
        $document.resources.properties.DestinationPath | Should-BeCollection @($destinationPath, $extraPath) -IgnoreOrder
        $document.resources.properties.KB | Should-BeCollection @('KB5042211', 'KB5022375') -IgnoreOrder

        foreach ($entry in $document.resources)
        {
            $entry.type | Should-Be $resourceName
            $entry.properties.Ensure | Should-Be 'Present'
            ($null -eq $entry.properties.SourceCredential) | Should-BeTrue
        }

        $absent = @{
            DestinationPath = $destinationPath
            Ensure          = 'Absent'
        }

        $absentJson = $absent | ConvertTo-Json -Compress
        $rawResult = $absentJson | dsc resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $absentJson | dsc resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.DestinationPath | Should-Be $destinationPath
        $result.afterState.Ensure | Should-Be 'Absent'

        $rawResult = $absentJson | dsc resource get @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.Ensure | Should-Be 'Absent'
        Test-Path -LiteralPath $destinationPath | Should-BeFalse
        Test-Path -LiteralPath $extraPath -PathType 'Leaf' | Should-BeTrue
        Get-Content -LiteralPath $adjacentPath -ErrorAction 'Stop' | Should-Be 'Approved packages'

        $rawResult = $absentJson | dsc resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue
    }

    It 'Should export no packages from an empty directory' {
        $directory = New-Item -Path (Join-Path -Path $TestDrive -ChildPath 'Empty') -ItemType 'Directory' -ErrorAction 'Stop'
        $filterJson = @{ Path = $directory.FullName } | ConvertTo-Json -Compress

        $rawResult = $filterJson | dsc resource export @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $document = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        ($null -ne $document.resources) | Should-BeTrue
        $document.resources.Count | Should-Be 0
    }

    It 'Should report a failed read for a package export path that is a file' {
        $file = Join-Path -Path $TestDrive -ChildPath 'not-a-directory.txt'
        Set-Content -LiteralPath $file -Value 'not a directory' -ErrorAction 'Stop'
        $filterJson = @{ Path = $file } | ConvertTo-Json -Compress

        $previousNativePreference = $PSNativeCommandUseErrorActionPreference
        $PSNativeCommandUseErrorActionPreference = $false

        try
        {
            $diagnostics = $filterJson | dsc resource export @resourceParameters --file - 2>&1
            ($LASTEXITCODE -eq 0) | Should-BeFalse
            ($diagnostics -join [System.Environment]::NewLine) | Should-MatchString 'not-a-directory\.txt'
        }
        finally
        {
            $PSNativeCommandUseErrorActionPreference = $previousNativePreference
        }
    }
}
