[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'DscV3Gdr') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
        $script:dscModuleName = 'SqlServerDsc'
        $script:dscResourceFriendlyName = 'SqlServerUpdatePackageFile'
        $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
        $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')

        # Each test checks the exit code from dsc, including expected failures.
        $PSNativeCommandUseErrorActionPreference = $false
    }

    AfterEach {
        # Clear the native exit code so the next test cannot inherit an expected failure.
        $global:LASTEXITCODE = 0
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

        $rawResult = $desiredJson | dsc --trace-level trace resource get @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.DestinationPath | Should-Be $destinationPath
        $result.actualState.Ensure | Should-Be 'Absent'

        $rawResult = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.DestinationPath | Should-Be $destinationPath
        $result.afterState.Ensure | Should-Be 'Present'
        $result.afterState.KB | Should-Be 'KB5042211'

        $rawResult = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue

        $timestamp = (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc
        $rawResult = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.Ensure | Should-Be 'Present'
        (Get-Item -LiteralPath $destinationPath -ErrorAction 'Stop').LastWriteTimeUtc | Should-Be $timestamp

        $extra = Save-MockSqlServerUpdatePackage -KB 'KB5022375' -ErrorAction 'Stop'
        $extraPath = Join-Path -Path $directory.FullName -ChildPath $extra.Name
        Copy-Item -LiteralPath $extra.FullName -Destination $extraPath -ErrorAction 'Stop'

        $filterJson = @{ Path = $directory.FullName } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc --trace-level trace resource export @resourceParameters --file -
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
        $rawResult = $absentJson | dsc --trace-level trace resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $absentJson | dsc --trace-level trace resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.DestinationPath | Should-Be $destinationPath
        $result.afterState.Ensure | Should-Be 'Absent'

        $rawResult = $absentJson | dsc --trace-level trace resource get @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.Ensure | Should-Be 'Absent'
        Test-Path -LiteralPath $destinationPath | Should-BeFalse
        Test-Path -LiteralPath $extraPath -PathType 'Leaf' | Should-BeTrue
        Get-Content -LiteralPath $adjacentPath -ErrorAction 'Stop' | Should-Be 'Approved packages'

        $rawResult = $absentJson | dsc --trace-level trace resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue
    }

    It 'Should report an export failure without a directory filter' {
        $output = dsc --trace-level trace --trace-format json resource export @resourceParameters 2>&1
        $dscExitCode = $LASTEXITCODE
        $diagnostics = $output | Where-Object -FilterScript { $_ -is [System.Management.Automation.ErrorRecord] }
        $traceText = $diagnostics -join [System.Environment]::NewLine
        Write-Verbose -Message $traceText -Verbose

        # The PowerShell adapter fails on empty exports (https://github.com/PowerShell/DSC/issues/1954).
        # After the fix, require exit code 0 and an empty resources array.
        $dscExitCode | Should-Be 2
        $traceText | Should-MatchString '(?m)^(?=.*"level"\s*:\s*"ERROR").*Incomplete GET for resource'

        $standardOutput = $output | Where-Object -FilterScript { $_ -is [System.String] }

        if ($standardOutput)
        {
            $document = $standardOutput | ConvertFrom-Json -ErrorAction 'Stop'
            ($document.resources -is [System.Array] -and $document.resources.Count -eq 0) | Should-BeFalse
        }
    }

    It 'Should report an export failure for an empty directory' {
        $directory = New-Item -Path (Join-Path -Path $TestDrive -ChildPath 'Empty') -ItemType 'Directory' -ErrorAction 'Stop'
        $filterJson = @{ Path = $directory.FullName } | ConvertTo-Json -Compress
        $output = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1
        $dscExitCode = $LASTEXITCODE
        $diagnostics = $output | Where-Object -FilterScript { $_ -is [System.Management.Automation.ErrorRecord] }
        $traceText = $diagnostics -join [System.Environment]::NewLine
        Write-Verbose -Message $traceText -Verbose

        # The PowerShell adapter fails on empty exports (https://github.com/PowerShell/DSC/issues/1954).
        # After the fix, require exit code 0 and an empty resources array.
        $dscExitCode | Should-Be 2
        $traceText | Should-MatchString '(?m)^(?=.*"level"\s*:\s*"ERROR").*Incomplete GET for resource'

        $standardOutput = $output | Where-Object -FilterScript { $_ -is [System.String] }

        if ($standardOutput)
        {
            $document = $standardOutput | ConvertFrom-Json -ErrorAction 'Stop'
            ($document.resources -is [System.Array] -and $document.resources.Count -eq 0) | Should-BeFalse
        }
    }

    It 'Should report a failed read for a package export path that is a file' {
        $file = Join-Path -Path $TestDrive -ChildPath 'not-a-directory.txt'
        Set-Content -LiteralPath $file -Value 'not a directory' -ErrorAction 'Stop'
        $filterJson = @{ Path = $file } | ConvertTo-Json -Compress

        $diagnostics = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1
        ($LASTEXITCODE -eq 0) | Should-BeFalse
        $traceText = $diagnostics -join [System.Environment]::NewLine
        Write-Verbose -Message $traceText -Verbose
        $traceText | Should-MatchString '(?m)^(?=.*"level"\s*:\s*"ERROR").*not-a-directory\.txt'
    }
}
