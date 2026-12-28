<#
    .SYNOPSIS
        Quality test that runs the Script Analyzer with the Script Analyzer settings
        file in the .vscode folder.

    .NOTES
        In addition to the custom rules that are part of this repository's Script
        Analyzer settings file, it will also run the HQRM test that has been run by
        the build task 'DscResource_Tests_Stop_On_Fail'. When the issue in the
        repository DscResource.Test is resolved this should not be needed. See issue
        https://github.com/dsccommunity/DscResource.Test/issues/100.
#>
[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    <#
        Need to add the SMO stub classes so that the analyzer rule 'UseSyntacticallyCorrectExamples'
        (from Indented.ScriptAnalyzerRules) can properly parse parameters that uses SMO types,
        e.g. [Microsoft.SqlServer.Management.Smo.Server].
    #>
    if ($IsLinux -or $IsMacOS)
    {
        # .NET Core requires different assemblies than .NET Framework
        $referencedAssemblies = @(
            'System.Collections'
            'System.Collections.Specialized'
            'System.ComponentModel.TypeConverter'
            'System.Data.Common'
            'System.Linq'
            'System.Net.Primitives'
            'netstandard'
        )
    }
    else
    {
        $referencedAssemblies = @(
            'System.Data'
            'System.Xml'
        )
    }

    Add-Type -Path "$PSScriptRoot/../Unit/Stubs/SMO.cs" -ReferencedAssemblies $referencedAssemblies

    $repositoryPath = Resolve-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath '../..')
    $sourcePath = Join-Path -Path $repositoryPath -ChildPath 'source'

    $moduleFiles = Get-ChildItem -Path $sourcePath -Recurse -Include @('*.psm1', '*.ps1')

    $testCases = foreach ($moduleFile in $moduleFiles)
    {
        # Skipping Examples on Linux and macOS as they cannot be parsed.
        if (($IsLinux -or $IsMacOs) -and $moduleFile.FullName -match 'Examples')
        {
            continue
        }

        <#
            Skipping prefix.psl because it contains `using module` using a relative
            path which is not available when testing the source (only when built).
        #>
        if ($moduleFile.FullName -match 'prefix\.ps1')
        {
            continue
        }

        $moduleFilePathNormalized = $moduleFile.FullName -replace '\\', '/'
        $repositoryPathNormalized = $repositoryPath -replace '\\', '/'
        $escapedRepositoryPath = [System.Text.RegularExpressions.RegEx]::Escape($repositoryPathNormalized)
        $relativePath = $moduleFilePathNormalized -replace ($escapedRepositoryPath + '/')

        @{
            ScriptPath   = $moduleFile.FullName
            RelativePath = $relativePath
        }
    }
}

Describe 'Script Analyzer Rules' {
    Context 'When there are source files' {
        BeforeAll {
            $repositoryPath = Resolve-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath '../..')
            $scriptAnalyzerSettingsPath = Join-Path -Path $repositoryPath -ChildPath '.vscode/analyzersettings.psd1'

            $parseErrorTypes = @(
                'TypeNotFound'
                'RequiresModuleInvalid'
            )
        }

        It 'Should pass all PS Script Analyzer rules for file ''<RelativePath>''' -ForEach $testCases {
            # Filter out reported parse errors that is unable to be resolved in source files
            $pssaError = Invoke-ScriptAnalyzer -Path $ScriptPath -Settings $scriptAnalyzerSettingsPath |
                Where-Object -FilterScript {
                    $_.RuleName -notin $parseErrorTypes
                }

            # A resource can use InstanceName as its only key. Check inheritance
            # with the PowerShell parser before dismissing an isolated file error.
            if ($RelativePath -like 'source/Classes/*' -and $pssaError.RuleName -contains 'DscResourceMissingKeyProperty')
            {
                $parent = Get-Content -Path "$repositoryPath/source/Classes/011.SqlResourceBase.ps1" -Raw
                $resource = Get-Content -Path $ScriptPath -Raw
                $parseErrors = $null
                $null = [System.Management.Automation.Language.Parser]::ParseInput(
                    "$parent`n$resource", [ref] $null, [ref] $parseErrors
                )

                if ($parseErrors.ErrorId -notcontains 'DscResourceMissingKeyProperty')
                {
                    $pssaError = $pssaError |
                        Where-Object -FilterScript { $_.RuleName -ne 'DscResourceMissingKeyProperty' }
                }
            }

            $report = $pssaError | Format-Table -AutoSize | Out-String -Width 200

            $pssaError | Should-BeCollection -Because "all script analyzer rules should pass.`r`n`r`n $report`r`n" -Count 0
        }
    }
}
