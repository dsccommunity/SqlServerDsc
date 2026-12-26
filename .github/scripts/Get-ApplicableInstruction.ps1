<#
    .SYNOPSIS
        List instruction files and their path patterns or find matches for specific files.

    .DESCRIPTION
        Read the single-line applyTo globs in .github/instructions. By default,
        show the expanded patterns for each instruction file. With Path, return
        each matching instruction file once. Target files do not need to exist.

    .PARAMETER Path
        Supply one or more paths relative to the repository root.

    .PARAMETER AdditionalPath
        Accept additional paths after the first path when using pwsh -File.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        An instruction file path with its patterns, or just the path when you supply Path.

    .EXAMPLE
        ./.github/scripts/Get-ApplicableInstruction.ps1

        Show the instruction map for this session.

    .EXAMPLE
        ./.github/scripts/Get-ApplicableInstruction.ps1 source/Classes/020.SqlAudit.ps1 CHANGELOG.md

        List the instructions for both files.
#>
[CmdletBinding()]
[OutputType([System.String])]
param
(
    [Parameter(Position = 0)]
    [ValidateNotNullOrEmpty()]
    [System.String[]]
    $Path,

    [Parameter(ValueFromRemainingArguments = $true)]
    [ValidateNotNullOrEmpty()]
    [System.String[]]
    $AdditionalPath
)

$ErrorActionPreference = 'Stop'
$paths = ($Path + $AdditionalPath) -replace '\\', '/' -replace '^(\./)+', ''
$directory = Join-Path -Path $PSScriptRoot -ChildPath '../instructions'
$files = Get-ChildItem -LiteralPath $directory -Filter '*.instructions.md' -File | Sort-Object -Property Name
$tokens = @{
    '**/' = '(?:[^/]+/)*'
    '**'  = '.*'
    '*'   = '[^/]*'
    '?'   = '[^/]'
    ','   = '|'
}

foreach ($file in $files)
{
    $content = Get-Content -LiteralPath $file.FullName -Raw
    $sections = $content -split '(?m)^---\r?$', 3

    if ($sections.Count -ne 3 -or $sections[1] -cnotmatch '(?m)^applyTo:[ \t]*(.+)$')
    {
        throw "Missing applyTo in the front matter of $($file.Name)."
    }

    $glob = $Matches[1].Trim().Trim('"', "'")

    if (-not $glob -or $glob -in @('|', '>'))
    {
        throw "Expected a single-line applyTo pattern in $($file.Name)."
    }

    $instruction = ".github/instructions/$($file.Name)"

    if ($glob.Contains('{'))
    {
        # Expand the innermost brace group before splitting the path list.
        $pending = [System.Collections.Generic.Queue[System.String]]::new()
        $pending.Enqueue($glob)
        $patterns = [System.Collections.Generic.List[System.String]]::new()

        while ($pending.Count)
        {
            $item = $pending.Dequeue()
            $group = [regex]::Match($item, '\{([^{}]+)\}')

            if ($group.Success)
            {
                foreach ($choice in $group.Groups[1].Value.Split(','))
                {
                    $pending.Enqueue($item.Remove($group.Index, $group.Length).Insert($group.Index, $choice.Trim()))
                }
            }
            else
            {
                foreach ($part in $item.Split(','))
                {
                    if (-not $patterns.Contains($part.Trim()))
                    {
                        $patterns.Add($part.Trim())
                    }
                }
            }
        }

        $glob = $patterns -join ', '
    }

    if (-not $paths)
    {
        $displayPatterns = $glob -replace ',[ \t]*', ', '
        "${instruction}: $displayPatterns"
        continue
    }

    # Use the same expanded patterns for the map and the path lookup.
    $pattern = $glob -creplace '\*\*/|\*\*|\[[^\]]+\]|,[ \t]*|.', {
        $token = $_.Value.TrimEnd()

        if ($tokens.ContainsKey($token))
        {
            $tokens[$token]
        }
        elseif ($token.StartsWith('['))
        {
            $token
        }
        else
        {
            [System.Text.RegularExpressions.Regex]::Escape($_.Value)
        }
    }

    if ($paths -cmatch "\A(?:$pattern)\z")
    {
        $instruction
    }
}
