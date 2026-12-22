<#
    .SYNOPSIS
        Check the error handling examples from PR #2364 on the current engine.

    .DESCRIPTION
        Run each example in its own runspace. An enclosing try block or the
        build task's error preference would change what the caller observes.

    .PARAMETER ExpectedMajor
        Require Windows PowerShell 5.1 Desktop or PowerShell 7 Core.

    .EXAMPLE
        ./.build/Test-ErrorHandlingExamples.ps1 -ExpectedMajor 7

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
[CmdletBinding()]
[OutputType()]
param
(
    [Parameter(Mandatory = $true)]
    [ValidateSet(5, 7)]
    [System.Int32]
    $ExpectedMajor
)

$ErrorActionPreference = 'Stop'
$version = $PSVersionTable.PSVersion
$edition = $PSVersionTable.PSEdition
Write-Information -MessageData "PowerShell $version ($edition)" -InformationAction Continue

if ($version.Major -ne $ExpectedMajor -or
    ($ExpectedMajor -eq 5 -and ($version.Minor -ne 1 -or $edition -ne 'Desktop')) -or
    ($ExpectedMajor -eq 7 -and $edition -ne 'Core'))
{
    throw "Wrong PowerShell engine. Expected major version $ExpectedMajor."
}

$modulePath = Join-Path -Path $PSScriptRoot -ChildPath '../output/RequiredModules/DscResource.Common/0.24.5/DscResource.Common.psd1'
$modulePath = (Resolve-Path -LiteralPath $modulePath -ErrorAction Stop).Path

# Keep these examples independent of the build, SQL Server, and runner privileges.
$definitions = {
    function Get-ExampleDatabase
    {
        [CmdletBinding()]
        [OutputType([System.Management.Automation.PSCustomObject])]
        param
        (
            [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
            [System.String]
            $Name
        )

        begin
        {
            $sizes = @{
                Sales     = 10
                Inventory = 20
            }
        }

        process
        {
            if (-not $sizes.ContainsKey($Name))
            {
                $message = "Database '$Name' does not exist. (GED0001)"
                $errorParameters = @{
                    Exception     = New-Exception -Message $message
                    ErrorCategory = 'ObjectNotFound'
                    ErrorId       = 'GED0001'
                    TargetObject  = $Name
                }

                $errorRecord = New-ErrorRecord @errorParameters
                $PSCmdlet.WriteError($errorRecord)
                return
            }

            return [PSCustomObject] @{
                Name   = $Name
                SizeMB = $sizes[$Name]
            }
        }
    }

    function Get-SqlDscExampleTotalSize
    {
        [CmdletBinding()]
        [OutputType([System.Int32])]
        param
        (
            [Parameter(Mandatory = $true)]
            [System.String[]]
            $Name
        )

        try
        {
            $databases = $Name | Get-ExampleDatabase -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        $total = 0

        foreach ($database in $databases)
        {
            $total += $database.SizeMB
        }

        return $total
    }

    # Simulate the failure branch of Assert-ElevatedUser even on an elevated agent.
    function Assert-ExampleAccess
    {
        [CmdletBinding()]
        [OutputType()]
        param ()

        $errorParameters = @{
            Exception     = New-Exception -Message 'Elevation required'
            ErrorCategory = 'PermissionDenied'
            ErrorId       = 'UserNotElevated'
            TargetObject  = 'Example'
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    $names = @('Sales', 'Missing', 'Inventory')
}

$cases = @(
    @{
        Name = 'Lookup skips one name and reports a non-terminating error'
        Run = {
            $databases = $names | Get-ExampleDatabase -ErrorVariable lookupErrors
            "success=$? count=$($lookupErrors.Count) target=$($lookupErrors[0].TargetObject)"
            $databases.Name
        }
        Output = 'success=False count=1 target=Missing|Sales|Inventory'
        ErrorId = 'GED0001'
    }
    @{
        Name = 'SilentlyContinue preserves the error variable and the other items'
        Run = {
            $databases = $names | Get-ExampleDatabase -ErrorAction SilentlyContinue -ErrorVariable lookupErrors
            "success=$? count=$($lookupErrors.Count) target=$($lookupErrors[0].TargetObject)"
            $databases.Name
        }
        Output = 'success=False count=1 target=Missing|Sales|Inventory'
    }
    @{
        Name = 'Stop on the lookup prevents later items and triggers catch'
        Run = {
            try
            {
                $names | Get-ExampleDatabase -ErrorAction Stop | ForEach-Object { $_.Name }
                'unexpected'
            }
            catch
            {
                $_.TargetObject
            }
        }
        Output = 'Sales|Missing'
    }
    @{
        Name = 'Complete input produces a total'
        Run = {
            Get-SqlDscExampleTotalSize -Name 'Sales', 'Inventory'
        }
        Output = '30'
    }
    @{
        Name = 'Missing input prevents a partial total and the caller continues'
        Run = {
            Get-SqlDscExampleTotalSize -Name $names
            "caller=$?"
        }
        Output = 'caller=False'
        ErrorId = 'GED0001'
    }
    @{
        Name = 'Stop on the total does not terminate the calling script'
        Run = {
            Get-SqlDscExampleTotalSize -Name $names -ErrorAction Stop
            "caller=$?"
        }
        Output = 'caller=False'
        ErrorId = 'GED0001'
    }
    @{
        Name = 'Caller catches the error and skips dependent work'
        Run = {
            try
            {
                Get-SqlDscExampleTotalSize -Name $names -ErrorAction Stop
                'unexpected'
            }
            catch
            {
                $_.TargetObject
            }

            'caller'
        }
        Output = 'Missing|caller'
    }
    @{
        Name = 'An unguarded assertion lets the calling function continue'
        Run = {
            function Invoke-Example
            {
                [CmdletBinding()]
                [OutputType([System.String])]
                param ()

                Assert-ExampleAccess -ErrorAction Stop
                'continued'
            }

            Invoke-Example
            'caller'
        }
        Output = 'continued|caller'
        ErrorId = 'UserNotElevated'
    }
    @{
        Name = 'A guarded prerequisite stops process and end'
        Run = {
            function Invoke-Example
            {
                [CmdletBinding()]
                [OutputType([System.String])]
                param ()

                begin
                {
                    try
                    {
                        Assert-ExampleAccess -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $PSCmdlet.ThrowTerminatingError($_)
                    }
                }

                process
                {
                    'process'
                }

                end
                {
                    'end'
                }
            }

            Invoke-Example
            "caller=$?"
        }
        Output = 'caller=False'
        ErrorId = 'UserNotElevated'
    }
    @{
        Name = 'Return in begin still permits process and end'
        Run = {
            function Invoke-Example
            {
                [CmdletBinding()]
                [OutputType([System.String])]
                param ()

                begin
                {
                    return
                }

                process
                {
                    'process'
                }

                end
                {
                    'end'
                }
            }

            Invoke-Example
        }
        Output = 'process|end'
    }
    @{
        Name = 'Write-Error inside an advanced function can leave caller success true'
        Run = {
            function Invoke-Example
            {
                [CmdletBinding()]
                [OutputType()]
                param ()

                Write-Error -Message 'Missing' -Category ObjectNotFound -ErrorId 'GED0001' -TargetObject 'Missing'
                return
            }

            Invoke-Example
            "caller=$?"
        }
        Output = 'caller=True'
        ErrorId = 'GED0001'
    }
    @{
        Name = 'Forcing Stop on Write-Error terminates the caller'
        Run = {
            function Invoke-Example
            {
                [CmdletBinding()]
                [OutputType()]
                param ()

                Write-Error -Message 'Forced failure' -ErrorId 'ForcedStop' -ErrorAction Stop
            }

            Invoke-Example
            'unexpected'
        }
        TerminatingId = 'ForcedStop'
    }
    @{
        Name = 'A validation script can reject input with a custom message'
        Run = {
            $script:localizedData = @{ PathParameterInvalid = 'Invalid path {0}' }

            function Test-ExamplePath
            {
                [CmdletBinding()]
                [OutputType([System.String])]
                param
                (
                    [Parameter()]
                    [ValidateScript({
                            if (-not (Test-Path -LiteralPath $_))
                            {
                                throw ($script:localizedData.PathParameterInvalid -f $_)
                            }

                            return $true
                        })]
                    [System.String]
                    $Path
                )

                'accepted'
            }

            Test-ExamplePath -Path '.'

            try
            {
                Test-ExamplePath -Path './missing-file-2364'
            }
            catch
            {
                $_.Exception.Message.Contains('Invalid path ./missing-file-2364')
            }
        }
        Output = 'accepted|True'
    }
    @{
        Name = 'A resource method reports a failed operation with context'
        Run = {
            class ExampleDatabase
            {
                [System.String] $Name = 'Sales'

                [void] Create()
                {
                    [System.Int32]::Parse('invalid')
                }
            }

            class ExampleResource
            {
                [System.Collections.Hashtable] $localizedData = @{ CreateDatabaseFailed = 'Failed to create {0}' }

                [void] Apply()
                {
                    $database = [ExampleDatabase]::new()

                    try
                    {
                        $database.Create()
                    }
                    catch
                    {
                        $message = $this.localizedData.CreateDatabaseFailed -f $database.Name
                        New-InvalidOperationException -Message $message -ErrorRecord $_
                    }

                    throw 'Unexpected continuation'
                }
            }

            try
            {
                [ExampleResource]::new().Apply()
                'unexpected'
            }
            catch
            {
                $_.Exception.Message.Contains('Failed to create Sales')
            }
        }
        Output = 'True'
    }
)

$failures = 0

foreach ($case in $cases)
{
    $engine = [System.Management.Automation.PowerShell]::Create()

    try
    {
        $null = $engine.AddCommand('Import-Module').AddParameter('Name', $modulePath).AddParameter('ErrorAction', 'Stop')
        $null = $engine.Invoke()
        $engine.Commands.Clear()
        $null = $engine.AddScript($definitions.ToString(), $false)
        $null = $engine.Invoke()
        $engine.Commands.Clear()
        $null = $engine.AddScript($case.Run.ToString(), $false)
        $observed = $engine.Invoke() -join '|'
        $errorIds = foreach ($record in $engine.Streams.Error)
        {
            $record.FullyQualifiedErrorId.Split(',')[0]
        }

        $observedIds = $errorIds -join '|'
        $details = "$($case.Name) - output [$observed] errors [$observedIds]"

        if ($case.TerminatingId)
        {
            $failures++
            Write-Warning -Message "FAIL $details. Expected script termination."
        }
        elseif ($observed -cne $case.Output -or $observedIds -cne [System.String] $case.ErrorId)
        {
            $failures++
            Write-Warning -Message "FAIL $details. Expected [$($case.Output)] errors [$($case.ErrorId)]."

            foreach ($record in $engine.Streams.Error)
            {
                Write-Warning -Message $record.ToString()
            }
        }
        else
        {
            Write-Information -MessageData "PASS $details" -InformationAction Continue
        }
    }
    catch
    {
        $cause = $_.Exception.InnerException

        if ($case.TerminatingId -and $cause -is [System.Management.Automation.ActionPreferenceStopException] -and
            $cause.ErrorRecord.FullyQualifiedErrorId.Split(',')[0] -eq $case.TerminatingId)
        {
            Write-Information -MessageData "PASS $($case.Name) - $($case.TerminatingId)" -InformationAction Continue
        }
        else
        {
            $failures++
            Write-Warning -Message "FAIL $($case.Name) - $($_.Exception.Message)"
        }
    }
    finally
    {
        $engine.Dispose()
    }
}

if ($failures -gt 0)
{
    throw "$failures of $($cases.Count) checks failed on PowerShell $version."
}

Write-Information -MessageData "All $($cases.Count) checks passed on PowerShell $version." -InformationAction Continue
