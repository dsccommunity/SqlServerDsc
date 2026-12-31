[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)\..\.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }

    $script:moduleName = $ProjectName

    Remove-Module -Name $script:moduleName -Force -ErrorAction SilentlyContinue

    Get-Module -Name $script:moduleName -ListAvailable |
        Select-Object -First 1 |
            Import-Module -Force -ErrorAction 'Stop'
}

BeforeAll {
    # Convert-Path required for PS7 or Join-Path fails
    $projectPath = "$($PSScriptRoot)\..\.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }

    $script:moduleName = $ProjectName

    $sourcePath = (
        Get-ChildItem -Path $projectPath\*\*.psd1 |
            Where-Object -FilterScript {
                ($_.Directory.Name -match 'source|src' -or $_.Directory.Name -eq $_.BaseName) `
                    -and $(
                    try
                    {
                        Test-ModuleManifest -Path $_.FullName -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $false
                    }
                )
            }
    ).Directory.FullName
}

Describe 'Changelog Management' -Tag 'Changelog' {
    It 'Changelog has been updated' -Skip:(
        -not ([bool](Get-Command git -ErrorAction SilentlyContinue) -and
            [bool](&(Get-Process -Id $PID).Path -NoProfile -Command 'git rev-parse --is-inside-work-tree 2>$null'))
    ) {
        # Get the list of changed files compared with branch main
        $headCommit = &git rev-parse HEAD
        $defaultBranchCommit = &git rev-parse origin/main
        $filesChanged = &git @('diff', "$defaultBranchCommit...$headCommit", '--name-only')
        $filesStagedAndUnstaged = &git @('diff', 'HEAD', '--name-only')

        $filesChanged += $filesStagedAndUnstaged

        # Only check if there are any changed files.
        if ($filesChanged)
        {
            $filesChanged | Should-ContainCollection 'CHANGELOG.md' -Because 'the CHANGELOG.md must be updated with at least one entry in the Unreleased section for each PR'
        }
    }

    It 'Changelog format compliant with keepachangelog format' -Skip:(![bool](Get-Command git -EA SilentlyContinue)) {
        $null = Get-ChangelogData -Path (Join-Path $ProjectPath 'CHANGELOG.md') -ErrorAction 'Stop'
    }

    It 'Changelog should have an Unreleased header' -Skip:$skipTest {
        (Get-ChangelogData -Path (Join-Path -Path $ProjectPath -ChildPath 'CHANGELOG.md') -ErrorAction 'Stop').Unreleased | Should-BeTruthy
    }
}

Describe 'General module control' -Tags 'FunctionalQuality' {
    BeforeAll {
        $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
        $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    }

    It 'Should import without errors' {
        # Do not use -Force. Doing so, or unloading the module in AfterAll, causes
        # PowerShell class types to get new identities, breaking type comparisons.
        $null = Import-Module -Name $script:moduleName -ErrorAction 'Stop'

        Get-Module -Name $script:moduleName | Should-BeTruthy
    }

    It 'Should expose no nullable enum properties to Windows PowerShell DSC' {
        $resourceNames = (Get-Module -Name $script:moduleName).ExportedDscResources
        $resourceNames.Count | Should-BeGreaterThan 0

        $unsupportedProperties = InModuleScope -Parameters @{ ResourceNames = $resourceNames } -ScriptBlock {
            Set-StrictMode -Version 1.0

            foreach ($resourceName in $ResourceNames)
            {
                $resourceType = $resourceName -as [System.Type]
                if ($null -eq $resourceType)
                {
                    continue
                }

                foreach ($property in $resourceType.GetProperties())
                {
                    if (-not $property.IsDefined([DscProperty], $false))
                    {
                        continue
                    }

                    $underlyingType = [System.Nullable]::GetUnderlyingType($property.PropertyType)
                    if ($null -ne $underlyingType -and $underlyingType.IsEnum)
                    {
                        '{0}.{1} uses Nullable[{2}]' -f $resourceName, $property.Name, $underlyingType.Name
                    }
                }
            }
        }

        $unsupportedProperties | Should-BeNull
    }

    It 'Should remove without error' {
        $null = Remove-Module -Name $script:moduleName -ErrorAction 'Stop'

        Get-Module $script:moduleName | Should-BeFalsy
    }
}

BeforeDiscovery {
    # Include private functions in the test cases.
    $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
    $PSDefaultParameterValues['InModuleScope:ModuleName'] = $script:moduleName
    $allModuleFunctions = InModuleScope -Parameters @{ ProjectName = $script:moduleName } -ScriptBlock {
        Get-Command -Module $ProjectName -CommandType Function
    }

    # Build test cases.
    $testCasesAllModuleFunction = foreach ($function in $allModuleFunctions)
    {
        @{
            Name = $function.Name
        }
    }

    $allPublicCommand = (Get-Command -Module $script:moduleName).Name

    $testCasesPublicCommand = foreach ($command in $allPublicCommand)
    {
        @{
            Name = $command
        }
    }
}

Describe 'Quality for module' -Tags 'TestQuality' {
    BeforeDiscovery {
        if (Get-Command -Name Invoke-ScriptAnalyzer -ErrorAction SilentlyContinue)
        {
            $scriptAnalyzerRules = Get-ScriptAnalyzerRule
        }
        else
        {
            if ($ErrorActionPreference -ne 'Stop')
            {
                Write-Warning -Message 'ScriptAnalyzer not found!'
            }
            else
            {
                throw 'ScriptAnalyzer not found!'
            }
        }
    }

    It 'Should have a unit test for <Name>' -ForEach $testCasesAllModuleFunction {
        Get-ChildItem -Path 'tests\' -Recurse -Include "$Name.Tests.ps1" | Should-BeTruthy
    }

    It 'Should pass Script Analyzer for <Name>' -ForEach $testCasesAllModuleFunction -Skip:(-not $scriptAnalyzerRules) {
        $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

        $pssaResult = (Invoke-ScriptAnalyzer -Path $functionFile.FullName)
        $report = $pssaResult | Format-Table -AutoSize | Out-String -Width 110
        $pssaResult | Should-BeFalsy -Because "some rule triggered.`r`n`r`n $report"
    }
}

Describe 'Comment-based help structure' -Tags 'helpQuality' {
    Context 'Validating comment-based help structure for <Name>' -ForEach $testCasesAllModuleFunction -Tag 'helpQuality' {
        BeforeAll {
            $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

            $scriptFileRawContent = Get-Content -Raw -Path $functionFile.FullName
        }

        It 'Should not have invalid help directives in comment-based help for <Name>' {
            # Valid help directives (case-insensitive) from:
            # https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_comment_based_help
            $validDirectives = @(
                'SYNOPSIS'
                'DESCRIPTION'
                'PARAMETER'
                'EXAMPLE'
                'INPUTS'
                'OUTPUTS'
                'NOTES'
                'LINK'
                'COMPONENT'
                'ROLE'
                'FUNCTIONALITY'
                'FORWARDHELPTARGETNAME'
                'FORWARDHELPCATEGORY'
                'REMOTEHELPRUNSPACE'
                'EXTERNALHELP'
            )

            # Find the comment-based help block
            if ($scriptFileRawContent -match '(?s)<#(.*?)#>')
            {
                $helpBlock = $Matches[1]

                # Split into lines to check each one
                $helpLines = $helpBlock -split "`n"

                $invalidDirectives = foreach ($line in $helpLines)
                {
                    # Check if line starts with whitespace followed by a period and text
                    if ($line -match '^\s+\.([a-zA-Z]+)')
                    {
                        $directive = $Matches[1]

                        # Check if it's a valid directive
                        if ($directive -notin $validDirectives)
                        {
                            $directive
                        }
                    }
                }

                $invalidDirectives | Should-BeFalsy -Because ('invalid help directives found that will break help parsing: {0}' -f ($invalidDirectives -join ', '))
            }
        }

        It 'Should not have comments within multi-line example code blocks for <Name>' {
            <#
                PlatyPS expects .EXAMPLE blocks to have: code (no comments) → blank line → description.
                Comments (lines starting with #) within the code portion cause "Expect Heading" errors
                during documentation generation because PlatyPS interprets them incorrectly.
            #>
            if ($scriptFileRawContent -match '(?s)<#(.*?)#>')
            {
                $helpBlock = $Matches[1]

                # Find all .EXAMPLE blocks
                $exampleMatches = [regex]::Matches($helpBlock, '(?s)\.EXAMPLE\s*\r?\n(.*?)(?=\r?\n\s*\.(?:EXAMPLE|PARAMETER|SYNOPSIS|DESCRIPTION|INPUTS|OUTPUTS|NOTES|LINK|COMPONENT|ROLE|FUNCTIONALITY)|$)')

                $examplesWithComments = @()

                foreach ($exampleMatch in $exampleMatches)
                {
                    $exampleContent = $exampleMatch.Groups[1].Value
                    $exampleLines = $exampleContent -split '\r?\n'

                    # Find where the description starts (first line after a blank line that follows code)
                    $inCodeBlock = $true

                    foreach ($line in $exampleLines)
                    {
                        $trimmedLine = $line.Trim()

                        if ($inCodeBlock)
                        {
                            if ([string]::IsNullOrEmpty($trimmedLine))
                            {
                                # Blank line - marks end of code block
                                $inCodeBlock = $false
                            }
                            elseif ($trimmedLine -match '^#(?!region|endregion)')
                            {
                                # Found a comment in the code block (excluding #region/#endregion)
                                $examplesWithComments += $trimmedLine
                            }
                        }
                    }
                }

                $examplesWithComments | Should-BeFalsy -Because ('comments within example code blocks break PlatyPS documentation generation: {0}' -f ($examplesWithComments -join ', '))
            }
        }

        It 'Should not have blank lines within multi-line example code blocks for <Name>' {
            <#
                PlatyPS expects .EXAMPLE blocks to have: code → blank line → description.
                Blank lines within the code portion (before the description separator) cause
                the documentation generator to incorrectly interpret the code block structure.
            #>
            if ($scriptFileRawContent -match '(?s)<#(.*?)#>')
            {
                $helpBlock = $Matches[1]

                # Find all .EXAMPLE blocks
                $exampleMatches = [regex]::Matches($helpBlock, '(?s)\.EXAMPLE\s*\r?\n(.*?)(?=\r?\n\s*\.(?:EXAMPLE|PARAMETER|SYNOPSIS|DESCRIPTION|INPUTS|OUTPUTS|NOTES|LINK|COMPONENT|ROLE|FUNCTIONALITY)|$)')

                $examplesWithBlankLines = @()

                foreach ($exampleMatch in $exampleMatches)
                {
                    $exampleContent = $exampleMatch.Groups[1].Value
                    $exampleLines = $exampleContent -split '\r?\n'
                    $inCodeBlock = $true
                    $lineNum = 0

                    foreach ($line in $exampleLines)
                    {
                        $lineNum++
                        $trimmedLine = $line.Trim()

                        if ($inCodeBlock)
                        {
                            if ([string]::IsNullOrEmpty($trimmedLine))
                            {
                                # Check if next non-empty line looks like code (starts with $, command, [, or @{)
                                $remainingLines = $exampleLines[$lineNum..($exampleLines.Length - 1)]
                                $nextNonEmpty = $remainingLines | Where-Object -FilterScript { $_.Trim() } | Select-Object -First 1

                                if ($nextNonEmpty -and ($nextNonEmpty.Trim() -match '^\$|^[A-Z][a-z]+-|^\[|^@\{'))
                                {
                                    $examplesWithBlankLines += "blank line at position $lineNum followed by: $($nextNonEmpty.Trim().Substring(0, [Math]::Min(30, $nextNonEmpty.Trim().Length)))..."
                                }

                                $inCodeBlock = $false
                            }
                        }
                    }
                }

                $examplesWithBlankLines | Should-BeFalsy -Because ('blank lines within example code blocks break PlatyPS documentation generation: {0}' -f ($examplesWithBlankLines -join '; '))
            }
        }
    }
}

Describe 'Help for module' -Tags 'helpQuality' {
    Context 'Validating help for <Name>' -ForEach $testCasesAllModuleFunction -Tag 'helpQuality' {
        BeforeAll {
            $functionFile = Get-ChildItem -Path $sourcePath -Recurse -Include "$Name.ps1"

            $scriptFileRawContent = Get-Content -Raw -Path $functionFile.FullName

            $parseErrors = $null
            $abstractSyntaxTree = [System.Management.Automation.Language.Parser]::ParseInput($scriptFileRawContent, [ref] $null, [ref] $parseErrors)

            if ($parseErrors)
            {
                foreach ($parseError in $parseErrors)
                {
                    Write-Warning -Message ('Parse error in {0}: {1}' -f $functionFile.FullName, $parseError.Message)
                }
            }

            $astSearchDelegate = { $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }

            $parsedFunction = $abstractSyntaxTree.FindAll( $astSearchDelegate, $true ) |
                Where-Object -FilterScript {
                    $_.Name -eq $Name
                }

            $script:functionHelp = $parsedFunction.GetHelpContent()
        }

        It 'Should have .SYNOPSIS' {
            $functionHelp.Synopsis | Should-BeTruthy
        }

        It 'Should have a .DESCRIPTION with length greater than 40 characters for <Name>' {
            $functionHelp.Description.Length | Should-BeGreaterThan 40
        }

        It 'Should have at least one (1) example for <Name>' {
            $functionHelp.Examples.Count | Should-BeGreaterThan 0
            $functionHelp.Examples[0] | Should-MatchString ([regex]::Escape($function.Name))
            $functionHelp.Examples[0].Length | Should-BeGreaterThan ($function.Name.Length + 10)
        }

        It 'Should have described all parameters for <Name>' {
            $parameters = $parsedFunction.Body.ParamBlock.Parameters.Name.VariablePath.ForEach({ $_.ToString() })

            foreach ($parameter in $parameters)
            {
                $functionHelp.Parameters.($parameter.ToUpper()) | Should-BeTruthy -Because ('the parameter {0} must have a description' -f $parameter)
                $functionHelp.Parameters.($parameter.ToUpper()).Length | Should-BeGreaterThan 25 -Because ('the parameter {0} must have descriptive description' -f $parameter)
            }
        }
    }
}
