[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $script:dscResourceFriendlyName = 'SqlServerUpdate'
}

Describe "$($script:dscResourceFriendlyName)_Integration" -Tag 'Integration_SQL2022_Servicing' -Skip:($env:SERVICING_SUITE -ne 'DscV3Gdr') {
    BeforeAll {
        Import-Module -Name "$PSScriptRoot/../../TestHelpers/CommonTestHelper.psm1" -ErrorAction 'Stop'
        $script:dscModuleName = 'SqlServerDsc'
        $script:dscResourceFriendlyName = 'SqlServerUpdate'
        Import-Module -Name $script:dscModuleName -ErrorAction 'Stop'

        $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:dscModuleName

        $resourceName = "$script:dscModuleName/$script:dscResourceFriendlyName"
        $resourceParameters = @('--resource', $resourceName, '--output-format', 'json')

        # Each test checks the exit code from dsc, including expected failures.
        $PSNativeCommandUseErrorActionPreference = $false
    }

    AfterEach {
        # Clear the native exit code so the next test cannot inherit an expected failure.
        $global:LASTEXITCODE = 0
    }

    It 'Should enforce the GDR build and export a baseline from the running instance' {
        InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse

        $expectedBuild = @{
            InstanceName            = $env:SQLSERVICING_INSTANCE
            ExpectedVersion         = '16.0.1000.6'
            ExpectedServicingBranch = 'Rtm'
        }

        Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'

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

        $rawResult = $desiredJson | dsc --trace-level trace resource get @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.actualState.InstanceName | Should-Be $desired.InstanceName
        $result.actualState.InstalledVersion | Should-Be '16.0.1000.6'

        $rawResult = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeFalse

        $rawResult = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.InstanceName | Should-Be $desired.InstanceName
        $result.afterState.InstalledVersion | Should-Be '16.0.1125.1'
        $result.afterState.ServicingBranch | Should-Be 'Gdr'
        InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse

        $expectedBuild = @{
            InstanceName            = $env:SQLSERVICING_INSTANCE
            ExpectedVersion         = '16.0.1125.1'
            ExpectedKB              = 'KB5042211'
            ExpectedServicingBranch = 'Gdr'
        }

        Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'

        $rawResult = $desiredJson | dsc --trace-level trace resource test @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.inDesiredState | Should-BeTrue

        $rawResult = $desiredJson | dsc --trace-level trace resource set @resourceParameters --file -
        $LASTEXITCODE | Should-Be 0
        $result = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $result.afterState.InstalledVersion | Should-Be '16.0.1125.1'
        InModuleScope -ScriptBlock { Test-PendingRestart -ErrorAction 'Stop' } | Should-BeFalse
        Assert-SqlDscDatabaseEngineBuild @expectedBuild -ErrorAction 'Stop'

        $rawResult = dsc --trace-level trace resource export @resourceParameters
        $LASTEXITCODE | Should-Be 0
        $all = $rawResult | ConvertFrom-Json -ErrorAction 'Stop'
        $current = $all.resources |
            Where-Object -FilterScript { $_.properties.InstanceName -eq $desired.InstanceName }
        @($current).Count | Should-Be 1
        $current.type | Should-Be $resourceName
        $current.properties.MinimumVersion | Should-Be '16.0.1125.1'
        $current.properties.ServicingPolicy | Should-Be 'Gdr'

        $filterJson = @{ InstanceName = $desired.InstanceName } | ConvertTo-Json -Compress
        $rawResult = $filterJson | dsc --trace-level trace resource export @resourceParameters --file -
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

    It 'Should report an export failure for an absent instance' {
        $filterJson = @{ InstanceName = 'DSC_NOT_PRESENT' } | ConvertTo-Json -Compress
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

    It 'Should reject a blank instance filter' {
        $filterJson = @{ InstanceName = ' ' } | ConvertTo-Json -Compress
        $diagnostics = $filterJson | dsc --trace-level trace --trace-format json resource export @resourceParameters --file - 2>&1
        ($LASTEXITCODE -eq 0) | Should-BeFalse
        $traceText = $diagnostics -join [System.Environment]::NewLine
        Write-Verbose -Message $traceText -Verbose
        $traceText | Should-MatchString '(?m)^(?=.*"level"\s*:\s*"ERROR").*InstanceName'
    }
}
