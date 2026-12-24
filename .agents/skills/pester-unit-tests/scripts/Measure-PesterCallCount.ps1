<#
    .SYNOPSIS
        Checks the style of a Pester unit test file.

    .DESCRIPTION
        Parses the file without running it. Checks block names, mock placement,
        call counts, calls outside It, and strict mode in module scope. Flags
        manual error handling in It blocks, uncaptured Should-Throw output,
        and literal exception messages.

    .PARAMETER Path
        Specifies the path to one PowerShell test file.

    .PARAMETER TestedCommand
        Specifies additional commands under test. The checker also uses the file
        name, command names in Describe titles, and MOF resource entry points.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject` with counts, a summary by
        rule and severity, and individual findings.

    .EXAMPLE
        $report = ./Measure-PesterCallCount.ps1 -Path './Report.Tests.ps1' -TestedCommand 'Get-Report'
        $report.Summary | Format-List
#>
using namespace System.Management.Automation.Language

[CmdletBinding()]
[OutputType([System.Management.Automation.PSCustomObject])]
param
(
    [Parameter(Mandatory = $true)]
    [System.String]
    $Path,

    [Parameter()]
    [System.String[]]
    $TestedCommand
)

<#
    .SYNOPSIS
        Checks the statement before a command in module scope.

    .DESCRIPTION
        Looks through assignments, pipelines, and exception assertion blocks.
        Stops at the nearest It, Context, Describe, or InModuleScope block.

    .PARAMETER Command
        Specifies the invocation of the tested command.

    .INPUTS
        None.

    .OUTPUTS
        `System.Boolean` that indicates whether strict mode precedes the call.

    .EXAMPLE
        Test-PrecedingStrictMode -Command $command
#>
function Test-PrecedingStrictMode
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [CommandAst]
        $Command
    )

    $statement = $Command

    while ($null -ne $statement.Parent)
    {
        $parent = $statement.Parent

        if ($parent -is [CommandAst])
        {
            $blockName = $parent.GetCommandName() -replace '^.*\\', ''

            if ($blockName -in @('It', 'Context', 'Describe', 'InModuleScope'))
            {
                return $false
            }
        }

        if ($parent -is [NamedBlockAst] -or $parent -is [StatementBlockAst])
        {
            $index = $parent.Statements.IndexOf($statement)

            if ($index -gt 0)
            {
                $previous = $parent.Statements[$index - 1]

                if ($previous -is [PipelineAst] -and $previous.PipelineElements.Count -eq 1)
                {
                    $setter = $previous.PipelineElements[0]

                    if ($setter -is [CommandAst])
                    {
                        $setterName = $setter.GetCommandName() -replace '^Microsoft\.PowerShell\.Core\\', ''

                        $null, $parameter, $argument, $remaining = $setter.CommandElements

                        if ($setterName -ne 'Set-StrictMode' -or
                            $parameter -isnot [CommandParameterAst] -or
                            $parameter.ParameterName -ne 'Version' -or
                            $null -ne $remaining)
                        {
                            return $false
                        }

                        # A colon attaches the argument to the parameter.
                        if ($null -ne $parameter.Argument)
                        {
                            if ($null -ne $argument)
                            {
                                return $false
                            }

                            $argument = $parameter.Argument
                        }

                        return $argument -is [ConstantExpressionAst] -and $argument.Value -eq '1.0'
                    }
                }

                return $false
            }
        }

        $statement = $parent
    }

    return $false
}

$previousErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = 'Stop'
$resolvedPath = (Resolve-Path -LiteralPath $Path -ErrorAction 'Stop').ProviderPath
$ErrorActionPreference = $previousErrorActionPreference
$parseErrors = $null
$tree = [Parser]::ParseFile($resolvedPath, [ref] $null, [ref] $parseErrors)

if ($parseErrors.Count -gt 0)
{
    throw ($parseErrors -join [System.Environment]::NewLine)
}

$fileName = [System.IO.Path]::GetFileName($resolvedPath) -replace '\.Tests\.ps1$', ''
$targets = @($fileName) + $TestedCommand

if ($fileName -like 'DSC_*')
{
    $targets += 'Get-TargetResource', 'Set-TargetResource', 'Test-TargetResource'
}

$commands = $tree.FindAll({
    param
    (
        [Parameter()]
        [Ast]
        $Node
    )

    $Node -is [CommandAst]
}, $true)

$invokedNames = foreach ($invocation in $commands)
{
    $invocation.GetCommandName() -replace '^.*\\', ''
}

$describeTargets = @{}
$testCount = 0
$assertionCount = 0
$negativeCount = 0
$findings = foreach ($command in $commands)
{
    $name = $command.GetCommandName()

    if (-not $name)
    {
        continue
    }

    $name = ($name -split '\\')[-1]
    $line = $command.Extent.StartLineNumber
    $elements = $command.CommandElements

    if ($name -in @('Describe', 'Context', 'It'))
    {
        if ($name -eq 'It')
        {
            $testCount++
        }

        $title = $elements[1]

        for ($index = 1; $index -lt $elements.Count; $index++)
        {
            $element = $elements[$index]

            if ($element -is [CommandParameterAst] -and $element.ParameterName -eq 'Name')
            {
                $title = $element.Argument

                if ($null -eq $title)
                {
                    $title = $elements[$index + 1]
                }

                break
            }
        }

        $severity = 'Violation'
        $message = $null

        if ($title -isnot [StringConstantExpressionAst])
        {
            $severity = 'Review'
            $message = "Check the dynamic $name name."
        }
        elseif ([System.String]::IsNullOrWhiteSpace($title.Value))
        {
            $message = "Give the $name block a name."
        }
        elseif ($name -eq 'Describe')
        {
            $entity = (($title.Value.Trim() -split '\s+')[0] -split '\\')[-1]

            if ($entity -match '^\w+-[\w-]+$')
            {
                $describeTargets[$command] = $entity
            }

            if ($entity -notin $targets -and $entity -notin $invokedNames)
            {
                $severity = 'Review'
                $message = "Check that '$($title.Value)' names the entity under test."
            }
        }
        elseif ($name -eq 'Context' -and $title.Value -cnotmatch '^When\b')
        {
            $message = 'Start the Context name with When.'
        }
        elseif ($name -eq 'It' -and ($title.Value -cnotmatch '^Should\b' -or $title.Value -match '\bwhen\b'))
        {
            $message = 'Start the It name with Should and omit the word when.'
        }

        if ($message)
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'BlockName'
                Severity = $severity
                Review   = $message
            }
        }

        continue
    }

    if ($name -eq 'Should-Throw')
    {
        # Follow a bare assertion through InModuleScope to the enclosing It.
        $outputCommand = $command

        while ($true)
        {
            # Merging other streams into success output still passes the record on.
            $redirectsOutput = $outputCommand.Redirections.Where({
                $_ -is [FileRedirectionAst] -and $_.FromStream -in [RedirectionStream]::Output, [RedirectionStream]::All
            })

            $pipeline = $outputCommand.Parent

            if ($redirectsOutput.Count -gt 0 -or $pipeline -isnot [PipelineAst] -or
                $pipeline.PipelineElements[-1] -ne $outputCommand)
            {
                break
            }

            $block = $pipeline.Parent

            # Each executed pipeline in a chain forwards its success output.
            while ($block -is [PipelineChainAst])
            {
                $block = $block.Parent
            }

            # Only statement bodies forward output. Conditions and assignments consume it.
            while ($block -is [StatementBlockAst])
            {
                $statement = $block.Parent

                if ($statement -is [SubExpressionAst] -or $statement -is [ArrayExpressionAst])
                {
                    $block = $statement
                    break
                }

                if ($statement -is [CatchClauseAst])
                {
                    $statement = $statement.Parent
                }

                if ($statement -isnot [IfStatementAst] -and $statement -isnot [SwitchStatementAst] -and
                    $statement -isnot [LoopStatementAst] -and $statement -isnot [TryStatementAst])
                {
                    break
                }

                $block = $statement.Parent
            }

            # Recheck the outer pipeline for redirection or a command that uses the result.
            if ($block -is [ParenExpressionAst] -or $block -is [SubExpressionAst] -or $block -is [ArrayExpressionAst])
            {
                if ($block.Parent -isnot [CommandExpressionAst])
                {
                    break
                }

                $outputCommand = $block.Parent
                continue
            }

            if ($block -isnot [NamedBlockAst])
            {
                break
            }

            $scriptBlock = $block.Parent
            $owner = $scriptBlock.Parent.Parent

            if ($owner -isnot [CommandAst])
            {
                break
            }

            $blockName = $owner.GetCommandName() -replace '^.*\\', ''

            if ($blockName -eq 'It')
            {
                [PSCustomObject] @{
                    Line     = $line
                    Rule     = 'ShouldThrowOutput'
                    Severity = 'Violation'
                    Review   = 'Assign the Should-Throw pipeline to $null unless the test uses the error record.'
                }
            }

            if ($blockName -ne 'InModuleScope')
            {
                break
            }

            $outputCommand = $owner
        }

        # ExceptionMessage is the first positional argument in Pester 6.
        $expectedMessage = $null

        for ($index = 1; $index -lt $elements.Count; $index++)
        {
            $element = $elements[$index]

            if ($element -is [CommandParameterAst])
            {
                $argument = $element.Argument

                if ($null -eq $argument -and
                    $element.ParameterName -notin @('Verbose', 'Debug', 'AllowNonTerminatingError'))
                {
                    $index++
                    $argument = $elements[$index]
                }

                if ($element.ParameterName -eq 'ExceptionMessage')
                {
                    $expectedMessage = $argument
                    break
                }
            }
            elseif ($null -eq $expectedMessage)
            {
                $expectedMessage = $element
            }
        }

        if ($expectedMessage -is [StringConstantExpressionAst] -and $expectedMessage.Value -match '\w')
        {
            [PSCustomObject] @{
                Line     = $expectedMessage.Extent.StartLineNumber
                Rule     = 'LocalizedMessage'
                Severity = 'Review'
                Review   = 'Check whether this literal matches localized product text or an error supplied by the test.'
            }
        }

        continue
    }

    $isAssertion = $name -in @('Should-Invoke', 'Should-NotInvoke')

    if (-not $isAssertion -and $name -ne 'Mock' -and $name -notin $targets -and $name -notin $describeTargets.Values)
    {
        continue
    }

    $blocks = @()
    $describe = $null
    $insideFunction = $false

    for ($parent = $command.Parent; $null -ne $parent; $parent = $parent.Parent)
    {
        if ($parent -is [FunctionDefinitionAst])
        {
            $insideFunction = $true
        }

        if ($parent -isnot [CommandAst])
        {
            continue
        }

        $block = $parent.GetCommandName() -replace '^.*\\', ''

        # InModuleScope can enclose the entire Describe block.
        if ($null -eq $describe -or $block -eq 'InModuleScope')
        {
            $blocks += $block

            if ($block -eq 'Describe')
            {
                $describe = $parent
            }
        }
    }

    if ($name -eq 'Mock')
    {
        $hasForbiddenAncestor = 'It' -in $blocks -or 'InModuleScope' -in $blocks
        $hasSetupAncestor = 'BeforeAll' -in $blocks -or 'BeforeEach' -in $blocks

        if (-not $hasForbiddenAncestor -and $insideFunction -and -not $hasSetupAncestor)
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'MockPlacement'
                Severity = 'Review'
                Review   = 'Check that the function runs in BeforeAll or BeforeEach outside InModuleScope.'
            }
        }
        elseif ($hasForbiddenAncestor -or -not $hasSetupAncestor)
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'MockPlacement'
                Severity = 'Violation'
                Review   = 'Define the mock in BeforeAll or, if needed, BeforeEach outside InModuleScope.'
            }
        }

        continue
    }

    if (-not $isAssertion)
    {
        if ('Mock' -in $blocks -or 'Should-Invoke' -in $blocks -or 'Should-NotInvoke' -in $blocks)
        {
            continue
        }

        if ($name -notin $targets -and ($null -eq $describe -or $name -ne $describeTargets[$describe]))
        {
            continue
        }

        if ('BeforeAll' -in $blocks -or 'BeforeEach' -in $blocks)
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'SetupCall'
                Severity = 'Violation'
                Review   = "Call $name inside It. Moving the call can change setup timing."
            }
        }
        elseif ('It' -notin $blocks)
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'CallPlacement'
                Severity = 'Violation'
                Review   = "Call $name inside It."
            }
        }

        if ('InModuleScope' -in $blocks -and -not (Test-PrecedingStrictMode -Command $command))
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'StrictMode'
                Severity = 'Violation'
                Review   = "Set-StrictMode -Version 1.0 must immediately precede $name."
            }
        }

        continue
    }

    # Inspect only the assertion's arguments. Filters can contain other commands.
    $parameters = @{}
    $hasSplat = $false

    for ($index = 1; $index -lt $elements.Count; $index++)
    {
        $element = $elements[$index]

        if ($element -is [VariableExpressionAst] -and $element.Splatted)
        {
            $hasSplat = $true
        }

        if ($element -is [CommandParameterAst])
        {
            $argument = $element.Argument

            if ($null -eq $argument -and $element.ParameterName -in @('Scope', 'Times'))
            {
                $argument = $elements[$index + 1]
            }

            $parameters[$element.ParameterName] = $argument
        }
    }

    $issues = @()
    $uncertain = @()

    if ('It' -notin $blocks)
    {
        $issues += 'Outside an It block'
    }

    if ($hasSplat)
    {
        $uncertain += 'Review splatted arguments'
    }

    if ($parameters.ContainsKey('Verifiable'))
    {
        $uncertain += 'Check which mocks -Verifiable covers'
    }

    if ($parameters.ContainsKey('ExclusiveFilter'))
    {
        $uncertain += 'Check the expected calls and the calls excluded by -ExclusiveFilter'
    }

    if ($name -eq 'Should-NotInvoke')
    {
        $negativeCount++

        if ($parameters.ContainsKey('Times') -or $parameters.ContainsKey('Exactly'))
        {
            $uncertain += 'Check that the negative assertion excludes all matching calls'
        }
    }
    else
    {
        $assertionCount++
        $times = $parameters.Times

        if ($times -is [ConstantExpressionAst] -and $times.Value -match '^0+$')
        {
            $issues += 'Use Should-NotInvoke for zero calls. Preserve the filter and effective scope.'
        }
        else
        {
            if ($parameters.ContainsKey('Times') -and
                ($times -isnot [ConstantExpressionAst] -or $times.Value -notmatch '^\d+$'))
            {
                $uncertain += 'Review the value of -Times'
            }

            # The Verifiable parameter set does not accept explicit call counts.
            if (-not $hasSplat -and -not $parameters.ContainsKey('Verifiable'))
            {
                foreach ($parameter in @('CommandName', 'Times', 'Exactly', 'Scope'))
                {
                    if (-not $parameters.ContainsKey($parameter))
                    {
                        $issues += "Missing explicit -$parameter"
                    }
                }
            }
        }

        if ($null -ne $parameters.Exactly -and $parameters.Exactly.Extent.Text -eq '$false')
        {
            $issues += 'Use -Exactly for positive call counts'
        }
        elseif ($null -ne $parameters.Exactly -and $parameters.Exactly.Extent.Text -ne '$true')
        {
            $uncertain += 'Review the value of -Exactly'
        }
    }

    if ($parameters.ContainsKey('Scope'))
    {
        if ($parameters.Scope -isnot [StringConstantExpressionAst])
        {
            $uncertain += 'Review the value of -Scope'
        }
        elseif ($parameters.Scope.Value -ne 'It')
        {
            $issues += 'Use -Scope It'
        }
    }

    foreach ($severity in @('Violation', 'Review'))
    {
        $messages = $issues

        if ($severity -eq 'Review')
        {
            $messages = $uncertain
        }

        if ($messages)
        {
            [PSCustomObject] @{
                Line     = $line
                Rule     = 'MockCallCount'
                Severity = $severity
                Review   = $messages -join ', '
            }
        }
    }
}

$catchClauses = $tree.FindAll({ $args[0] -is [CatchClauseAst] }, $true)
$catchFindings = foreach ($clause in $catchClauses)
{
    # Follow the test body through InModuleScope. Stop at a mock, a stub,
    # or another script block that defines separate behavior.
    $insideTest = $false

    for ($parent = $clause.Parent; $null -ne $parent; $parent = $parent.Parent)
    {
        if ($parent -is [FunctionDefinitionAst])
        {
            break
        }

        if ($parent -isnot [ScriptBlockExpressionAst])
        {
            continue
        }

        $owner = $parent.Parent

        if ($owner -isnot [CommandAst])
        {
            break
        }

        $blockName = $owner.GetCommandName() -replace '^.*\\', ''

        if ($blockName -eq 'It')
        {
            $insideTest = $true
            break
        }

        if ($blockName -notin @('InModuleScope', 'ForEach-Object'))
        {
            break
        }
    }

    if (-not $insideTest)
    {
        continue
    }

    $statements = $clause.Body.Statements
    $simpleCatch = $statements.Count -eq 0

    if ($statements.Count -eq 1)
    {
        # Normalize $mockError = $_, return $_, and implicit output of $_.
        $value = $statements[0]

        if ($value -is [AssignmentStatementAst] -and $value.Operator -eq [TokenKind]::Equals -and
            $value.Left -is [VariableExpressionAst])
        {
            $value = $value.Right
        }
        elseif ($value -is [ReturnStatementAst])
        {
            $value = $value.Pipeline
        }

        if ($value -is [PipelineAst] -and $value.PipelineElements.Count -eq 1)
        {
            $value = $value.PipelineElements[0]
        }

        $simpleCatch = $value -is [CommandExpressionAst] -and $value.Redirections.Count -eq 0 -and
            $value.Expression -is [VariableExpressionAst] -and $value.Expression.VariablePath.UserPath -in @('_', 'PSItem')
    }

    $severity = 'Review'
    $message = 'Check whether Should-Throw and its returned error record cover the same behavior.'

    if ($simpleCatch)
    {
        $severity = 'Violation'
        $message = 'Use Should-Throw for an expected terminating error. Call the command directly if you expect success.'
    }

    [PSCustomObject] @{
        Line     = $clause.Extent.StartLineNumber
        Rule     = 'ManualErrorHandling'
        Severity = $severity
        Review   = $message
    }
}

$findings = @($findings) + @($catchFindings)
$groups = $findings | Group-Object -Property Severity, Rule
$summary = foreach ($group in $groups)
{
    $lines = $group.Group.Line | Sort-Object -Unique

    [PSCustomObject] @{
        Severity = $group.Group[0].Severity
        Rule     = $group.Group[0].Rule
        Count    = $group.Count
        Lines    = $lines -join ', '
    }
}

[PSCustomObject] @{
    Path                = $resolvedPath
    ItBlocks            = $testCount
    Assertions          = $assertionCount
    NotInvokeAssertions = $negativeCount
    Summary             = @($summary)
    Findings            = @($findings)
}
