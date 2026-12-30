<#
    .SYNOPSIS
        Installs the requested SqlServer module version for CI.

    .DESCRIPTION
        Installs the requested version from PSGallery if it is missing.
        Verifies that PowerShell can find that version after installation.

    .PARAMETER Version
        Specifies the exact version of SqlServer to install.

    .EXAMPLE
        Install-CISqlServerModule -Version '22.4.5.1' -ErrorAction 'Stop'

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        The discovery block is easier to read when it specifies the required
        SqlServer version in one call. This helper handles installation for
        all users and verifies that PowerShell can find that version.
#>
function Install-CISqlServerModule
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version
    )

    $moduleSpecification = @{
        ModuleName      = 'SqlServer'
        RequiredVersion = $Version
    }

    if (Get-Module -FullyQualifiedName $moduleSpecification -ListAvailable)
    {
        return
    }

    $installParameters = @{
        Name            = 'SqlServer'
        Version         = $Version
        Scope           = 'AllUsers'
        Repository      = 'PSGallery'
        TrustRepository = $true
        Confirm         = $false
        ErrorAction     = 'Stop'
    }

    Install-PSResource @installParameters

    if (-not (Get-Module -FullyQualifiedName $moduleSpecification -ListAvailable))
    {
        throw "SqlServer $Version is unavailable after installation."
    }
}

<#
    .SYNOPSIS
        Removes installed PowerShell modules from a CI agent.

    .DESCRIPTION
        Removes all available versions before SqlServerDsc loads SQL assemblies.
        This lets the CI job select the required SQL module version.

    .PARAMETER Name
        Specifies an array of module names to remove. Defaults to 'SqlServer' and
        'SQLPS'.

    .EXAMPLE
        Remove-CIPowerShellModule -Name 'SqlServer'

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        Use only on disposable CI agents because this helper deletes module
        directories. The pipeline is easier to read when one call names the
        modules to remove and the helper finds and deletes each version.
#>
function Remove-CIPowerShellModule
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter()]
        [System.String[]]
        $Name = @('SqlServer', 'SQLPS')
    )

    Write-Information -MessageData 'Checking if any path in $env:PSModulePath contain a module that are not suppose to be present.' -InformationAction 'Continue'

    $sqlServerModule = Get-Module -Name $Name -ListAvailable

    if ($sqlServerModule)
    {
        $existingModulesString = $sqlServerModule |
            Select-Object -Property @(
                'Name',
                'Version',
                @{
                    Name = 'Prerelease'
                    Expression = { $_.PrivateData.PSData.Prerelease }
                },
                'Path'
            ) |
            Out-String

        Write-Information -MessageData ('Existing modules: {0}' -f $existingModulesString) -InformationAction 'Continue'

        Write-Information -MessageData 'Removing the found modules.' -InformationAction 'Continue'

        # Remove versions, removes each file to detect if any file cannot be removed (e.g. locked assembly).
        $sqlServerModule |
            ForEach-Object -Process {
                Write-Information -MessageData ('Removing module version: {0}' -f $_.ModuleBase) -InformationAction 'Continue'

                $_.ModuleBase |
                    Remove-Item -Recurse -Force -ErrorAction 'Stop'
            }

        # Remove the module folder that is left by previous call.
        $sqlServerModule |
            ForEach-Object -Process {
                $parentFolder = Split-Path -Path $_.ModuleBase

                # Only remove if the path exist and does not end with '/Modules'.
                if ($parentFolder -notmatch 'modules$' -and (Test-Path -Path $parentFolder))
                {
                    Write-Information -MessageData ('Removing module folder: {0}' -f $parentFolder) -InformationAction 'Continue'

                    $parentFolder |
                        Remove-Item -Recurse -Force -ErrorAction 'Stop'
                }
            }
    }
    else
    {
        Write-Information -MessageData 'No existing SqlServer or SQLPS modules, nothing to remove.' -InformationAction 'Continue'
    }
}

<#
    .SYNOPSIS
        Creates a minimal builds workbook for package tests.

    .DESCRIPTION
        Writes XML worksheets with synthetic releases in the Microsoft
        workbook format. The file is for the offline tests.

    .PARAMETER Path
        Specifies the path to the test workbook.

    .EXAMPLE
        New-MockSqlServerBuildReference -Path '/tmp/builds.xlsx'

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        Offline tests are easier to read when one call creates the build
        workbook. Writing XML and assembling the ZIP archive inline would
        obscure the build and KB values each test checks.
#>
function New-MockSqlServerBuildReference
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    Add-Type -AssemblyName 'System.IO.Compression' -ErrorAction 'Stop'
    $parts = @{
        'xl/workbook.xml' = @'
<workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets><sheet name="2022" sheetId="1" r:id="rId1"/></sheets>
</workbook>
'@
        'xl/_rels/workbook.xml.rels' = @'
<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>
'@
        'xl/sharedStrings.xml' = @'
<sst>
  <si><t>Build Number</t></si>
  <si><t>KB Number</t></si>
  <si><t>KB URL</t></si>
  <si><t>Servicing Model</t></si>
  <si><t>Cumulative Update</t></si>
  <si><t>Cumulative Update with GDR</t></si>
  <si><t>https://support.microsoft.com/help/5010001</t></si>
  <si><t>https://support.microsoft.com/help/5010002</t></si>
</sst>
'@
        'xl/worksheets/sheet1.xml' = @'
<worksheet>
  <sheetData>
    <row r="1">
      <c r="A1" t="s"><v>0</v></c>
      <c r="B1" t="s"><v>1</v></c>
      <c r="C1" t="s"><v>2</v></c>
      <c r="D1" t="s"><v>3</v></c>
    </row>
    <row r="2">
      <c r="A2"><v>16.0.4100.1</v></c>
      <c r="B2"><v>5010001</v></c>
      <c r="C2" t="s"><v>6</v></c>
      <c r="D2" t="s"><v>4</v></c>
    </row>
    <row r="3">
      <c r="A3"><v>16.0.4100.2</v></c>
      <c r="B3"><v>5010002</v></c>
      <c r="C3" t="s"><v>7</v></c>
      <c r="D3" t="s"><v>5</v></c>
    </row>
  </sheetData>
</worksheet>
'@
    }

    $stream = [System.IO.File]::Open($Path, 'CreateNew', 'ReadWrite')
    try
    {
        $archive = [System.IO.Compression.ZipArchive]::new($stream, 'Create', $true)
        try
        {
            foreach ($part in $parts.GetEnumerator())
            {
                $entry = $archive.CreateEntry($part.Key)
                $writer = [System.IO.StreamWriter]::new($entry.Open())
                try
                {
                    $writer.Write($part.Value)
                }
                finally
                {
                    $writer.Dispose()
                }
            }
        }
        finally
        {
            $archive.Dispose()
        }
    }
    finally
    {
        $stream.Dispose()
    }
}

<#
    .SYNOPSIS
        Creates a synthetic PE file for update package tests.

    .DESCRIPTION
        Writes a PE header and one version resource to a temporary file.
        The file contains no machine code or valid signature.

    .PARAMETER Path
        Specifies the path to the test file.

    .PARAMETER Version
        Specifies the version reported by the fixture.

    .PARAMETER KB
        Specifies the KB number reported by the fixture.

    .PARAMETER BuildLabel
        Specifies the servicing label in the setup stub's FileVersion field.

    .EXAMPLE
        New-MockSqlServerUpdateExecutable -Path '/tmp/test.exe' -Version '16.0.4003.1' -KB '5022375' -BuildLabel 'qfe-cu1'

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        The version, KB number and build label are easier to compare across
        test cases when this helper handles the binary layout of the PE
        headers and version resource.
#>
function New-MockSqlServerUpdateExecutable
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.String]
        $KB,

        [Parameter(Mandatory = $true)]
        [System.String]
        $BuildLabel
    )

    $bytes = [System.Byte[]]::new(2048)
    $stream = [System.IO.MemoryStream]::new($bytes)
    $writer = [System.IO.BinaryWriter]::new($stream)
    try
    {
        $writer.Write([System.UInt16] 0x5A4D)
        $stream.Position = 0x3C
        $writer.Write([System.UInt32] 0x80)
        $stream.Position = 0x80
        $writer.Write([System.UInt32] 0x4550)
        $stream.Position = 0x86
        $writer.Write([System.UInt16] 1)
        $stream.Position = 0x94
        $writer.Write([System.UInt16] 224)
        $stream.Position = 0x98
        $writer.Write([System.UInt16] 0x10B)
        $stream.Position = 0x108
        $writer.Write([System.UInt32] 0x1000)
        $writer.Write([System.UInt32] 0x600)

        # Map the resource section's virtual address to its file offset.
        $stream.Position = 0x184
        $writer.Write([System.UInt32] 0x1000)
        $writer.Write([System.UInt32] 0x600)
        $writer.Write([System.UInt32] 0x200)

        # Resource tree with one version resource and one language entry.
        $stream.Position = 0x20E
        $writer.Write([System.UInt16] 1)
        $writer.Write([System.UInt32] 16)
        $writer.Write([System.UInt32] 2147483680)
        $stream.Position = 0x22E
        $writer.Write([System.UInt16] 1)
        $writer.Write([System.UInt32] 1)
        $writer.Write([System.UInt32] 2147483712)
        $stream.Position = 0x24E
        $writer.Write([System.UInt16] 1)
        $writer.Write([System.UInt32] 1033)
        $writer.Write([System.UInt32] 0x60)

        $buildStamp = '2022.0160.{0}.{1:00} ((sql2022_rtm_{2}).230101-0000)' -f
            $Version.Build, $Version.Revision, $BuildLabel
        $fields = @(
            'InternalName'
            'boxstub_sql'
            'Package Type'
            'hotfix'
            'Applies to'
            'SQL Server 2022'
            'Package Version'
            $Version.ToString()
            'KB Article Number'
            $KB
            'Baseline'
            '16.0.1000.6'
            'CPU'
            'amd64'
            'FileVersion'
            $buildStamp
        )

        $resource = [System.Text.Encoding]::Unicode.GetBytes(($fields -join [char] 0) + [char] 0)
        $stream.Position = 0x260
        $writer.Write([System.UInt32] 0x1100)
        $writer.Write([System.UInt32] $resource.Length)
        $stream.Position = 0x300
        $writer.Write($resource)
        [System.IO.File]::WriteAllBytes($Path, $bytes)
    }
    finally
    {
        $writer.Dispose()
    }
}

<#
    .SYNOPSIS
        Gets an exact SQL Server 2022 update for a servicing integration test.

    .DESCRIPTION
        Saves the approved build by KB to the fixture directory for the CI job.
        Validates a cached file before returning it. Test cases can then copy
        the file to the approved directory to control when it is available.

    .PARAMETER KB
        The Knowledge Base identifier for the fixture.

    .EXAMPLE
        Save-MockSqlServerUpdatePackage -KB KB5022375 -ErrorAction 'Stop'

    .INPUTS
        None.

    .OUTPUTS
        `System.IO.FileInfo`

        The validated executable.

    .NOTES
        Use this helper only for setup. Keeping cache management and build
        verification here makes it easier to see which KB the test selects
        and when it approves the package.
#>
function Save-MockSqlServerUpdatePackage
{
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('KB5022375', 'KB5038325', 'KB5042578', 'KB5042211')]
        [System.String]
        $KB
    )

    $fixtureDirectory = $env:SQLSERVICING_FIXTURE_PATH

    if ([System.String]::IsNullOrWhiteSpace($fixtureDirectory))
    {
        $message = 'Set SQLSERVICING_FIXTURE_PATH to the servicing integration fixture directory.'
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'MissingFixtureDirectory',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $KB
        ))
    }

    $expectedBuilds = @{
        KB5022375 = [System.Version] '16.0.4003.1'
        KB5038325 = [System.Version] '16.0.4135.4'
        KB5042578 = [System.Version] '16.0.4140.3'
        KB5042211 = [System.Version] '16.0.1125.1'
    }

    $filePath = Join-Path -Path $fixtureDirectory -ChildPath "SQLServer2022-$KB-x64.exe"

    if (-not (Test-Path -LiteralPath $filePath -PathType 'Leaf' -ErrorAction 'Stop'))
    {
        $null = Save-SqlDscServerUpdatePackage -KB $KB -DestinationPath $filePath -Force -ErrorAction 'Stop'
    }

    $expectedBuild = $expectedBuilds[$KB]
    $verified = Test-SqlDscServerUpdatePackage -FilePath $filePath -KB $KB -Version $expectedBuild -ErrorAction 'Stop'

    if (-not $verified)
    {
        $message = "Fixture $KB is invalid or does not contain SQL Server build $expectedBuild."
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'InvalidUpdatePackage',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $filePath
        ))
    }

    Get-Item -LiteralPath $filePath -ErrorAction 'Stop'
}

<#
    .SYNOPSIS
        Removes pre-installed SQL Server components from a Windows CI agent.

    .DESCRIPTION
        Azure Pipelines runs this helper before the PrepareImage tests.
        It removes components that can block SQL Server Sysprep.

    .EXAMPLE
        Remove-CISqlServerFromImage -Verbose

    .INPUTS
        None.

    .OUTPUTS
        None.

    .NOTES
        Use only on disposable Windows agents in Azure Pipelines. The steps
        before the PrepareImage tests are easier to follow when one cleanup
        call replaces the registry searches and uninstall commands.
#>
function Remove-CISqlServerFromImage
{
    [CmdletBinding()]
    [OutputType()]
    param ()

    $ErrorActionPreference = 'Stop'

    if ($env:TF_BUILD -ne 'True' -or [System.Environment]::OSVersion.Platform -ne 'Win32NT')
    {
        $message = 'Remove pre-installed SQL Server components only on a Windows Azure Pipelines agent.'
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'WindowsCIAgentRequired',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $env:COMPUTERNAME
        ))
    }

    Write-Information -MessageData 'Starting removal of pre-installed SQL Server components from CI image...' -InformationAction 'Continue'

    # Registry paths to check for installed products
    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )

    Write-Verbose -Message 'Scanning registry for SQL Server products...'

    $allProducts = Get-ItemProperty -Path $uninstallKeys -ErrorAction 'SilentlyContinue'

    # Define patterns to match SQL Server related products
    $sqlServerPatterns = @(
        '*SQL Server*LocalDB*',
        '*SQL Server*Client*',
        '*SQL Server*Shared*',
        '*SQL Server*Browser*',
        '*SQL Server*Management*',
        '*SQL Server*Tools*',
        '*SQL Server*Native*Client*',
        '*SQL Server*ODBC*',
        '*SQL Server*OLE*DB*',
        '*SQL Server*T-SQL*',
        '*SQL Server*Command*Line*Utilities*',
        '*SQL Server*Data*Tier*',
        '*Microsoft*ODBC*Driver*SQL*Server*',
        '*Microsoft*OLE*DB*Driver*SQL*Server*'
    )

    # Find all SQL Server related products
    $sqlServerProducts = $allProducts | Where-Object {
        $displayName = $_.DisplayName

        if (-not $displayName)
        {
            return $false
        }

        foreach ($pattern in $sqlServerPatterns)
        {
            if ($displayName -like $pattern)
            {
                return $true
            }
        }

        return $false
    }

    if (-not $sqlServerProducts)
    {
        Write-Information -MessageData 'No pre-installed SQL Server components found on this CI image.' -InformationAction 'Continue'

        return
    }

    Write-Information -MessageData ('Found {0} SQL Server related product(s) to remove:' -f $sqlServerProducts.Count) -InformationAction 'Continue'

    foreach ($product in $sqlServerProducts)
    {
        Write-Information -MessageData ('  - {0} (Version: {1})' -f $product.DisplayName, $product.DisplayVersion) -InformationAction 'Continue'
    }

    Write-Information -MessageData '' -InformationAction 'Continue'

    $removedCount = 0
    $failedCount = 0
    $skippedCount = 0

    foreach ($product in $sqlServerProducts)
    {
        $productName = $product.DisplayName
        $productCode = $product.PSChildName
        $uninstallString = $product.UninstallString

        Write-Verbose -Message ('Processing: {0}' -f $productName)

        # Skip if no uninstall information is available
        if (-not $productCode -and -not $uninstallString)
        {
            Write-Warning -Message ('Skipping {0}: No uninstall information found.' -f $productName)
            $skippedCount++

            continue
        }

        try
        {
            Write-Information -MessageData ('Uninstalling: {0}...' -f $productName) -InformationAction 'Continue'

            # Determine uninstall method based on product code format
            if ($productCode -match '^\{[A-F0-9\-]+\}$')
            {
                # MSI product - use msiexec
                $uninstallArgs = @(
                    '/x'
                    $productCode
                    '/qn'
                    '/norestart'
                    '/L*v'
                    (Join-Path -Path $env:TEMP -ChildPath ('SqlServerUninstall_{0}.log' -f $productCode))
                )

                Write-Verbose -Message ('Using msiexec to uninstall product code: {0}' -f $productCode)

                $previousErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Continue'

                $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $uninstallArgs -Wait -PassThru -NoNewWindow

                $ErrorActionPreference = $previousErrorActionPreference

                if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010)
                {
                    Write-Information -MessageData ('Successfully uninstalled: {0}' -f $productName) -InformationAction 'Continue'
                    $removedCount++
                }
                else
                {
                    Write-Warning -Message ('Failed to uninstall {0}. Exit code: {1}' -f $productName, $process.ExitCode)
                    $failedCount++
                }
            }
            elseif ($uninstallString)
            {
                # Custom uninstaller
                Write-Verbose -Message ('Using custom uninstaller: {0}' -f $uninstallString)

                # Parse uninstall string to separate executable and arguments
                if ($uninstallString -match '^"([^"]+)"(.*)$')
                {
                    $executable = $Matches[1]
                    $arguments = $Matches[2].Trim()
                }
                else
                {
                    $executable = $uninstallString
                    $arguments = ''
                }

                # Add silent flags if not already present
                if ($arguments -notmatch '/quiet|/silent|/s\b|/qn')
                {
                    $arguments += ' /quiet /norestart'
                }

                Write-Verbose -Message ('Executable: {0}' -f $executable)
                Write-Verbose -Message ('Arguments: {0}' -f $arguments)

                if (Test-Path -Path $executable)
                {
                    $previousErrorActionPreference = $ErrorActionPreference
                    $ErrorActionPreference = 'Continue'

                    $process = Start-Process -FilePath $executable -ArgumentList $arguments -Wait -PassThru -NoNewWindow

                    $ErrorActionPreference = $previousErrorActionPreference

                    if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010)
                    {
                        Write-Information -MessageData ('Successfully uninstalled: {0}' -f $productName) -InformationAction 'Continue'
                        $removedCount++
                    }
                    else
                    {
                        Write-Warning -Message ('Failed to uninstall {0}. Exit code: {1}' -f $productName, $process.ExitCode)
                        $failedCount++
                    }
                }
                else
                {
                    Write-Warning -Message ('Uninstaller not found: {0}' -f $executable)
                    $failedCount++
                }
            }
            else
            {
                Write-Warning -Message ('Skipping {0}: Unable to determine uninstall method.' -f $productName)
                $skippedCount++
            }
        }
        catch
        {
            Write-Warning -Message ('Error uninstalling {0}: {1}' -f $productName, $_.Exception.Message)
            $failedCount++
        }
    }

    Write-Information -MessageData '' -InformationAction 'Continue'
    Write-Information -MessageData 'SQL Server component removal summary:' -InformationAction 'Continue'
    Write-Information -MessageData ('  - Successfully removed: {0}' -f $removedCount) -InformationAction 'Continue'
    Write-Information -MessageData ('  - Failed to remove: {0}' -f $failedCount) -InformationAction 'Continue'
    Write-Information -MessageData ('  - Skipped: {0}' -f $skippedCount) -InformationAction 'Continue'

    if ($failedCount -gt 0)
    {
        Write-Warning -Message 'Some SQL Server components could not be removed. This may cause issues with PrepareImage operations.'
    }
    elseif ($removedCount -gt 0)
    {
        Write-Information -MessageData 'All SQL Server components were successfully removed.' -InformationAction 'Continue'
        Write-Information -MessageData 'A system restart may be required for changes to take full effect.' -InformationAction 'Continue'
    }
}

<#
    .SYNOPSIS
        Saves the SQL Server Setup logs for a failed servicing job.

    .DESCRIPTION
        Copies summary and detail logs written since the RTM installation.
        Preserves the Setup directory structure and masks lines that contain
        password or product key settings.

    .PARAMETER LogRoot
        Specifies the SQL Server Setup bootstrap log directory.

    .PARAMETER Destination
        Specifies the staging directory for the pipeline artifact.

    .PARAMETER Since
        Specifies the start of the update tests.

    .EXAMPLE
        Save-CISqlServerSetupLog -LogRoot $logRoot -Destination $stagingDirectory -Since $startTime

    .INPUTS
        None.

    .OUTPUTS
        `System.Boolean`

        Returns true if the function saved at least one log.

    .NOTES
        The pipeline is easier to read when one call prepares the logs for
        publication after a failure. This helper filters logs by time,
        preserves their paths and masks sensitive settings.
#>
function Save-CISqlServerSetupLog
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $LogRoot,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Destination,

        [Parameter(Mandatory = $true)]
        [System.DateTime]
        $Since
    )

    if (-not (Test-Path -LiteralPath $LogRoot -PathType 'Container'))
    {
        return $false
    }

    $rootPath = (Get-Item -LiteralPath $LogRoot -ErrorAction 'Stop').FullName.TrimEnd([System.IO.Path]::DirectorySeparatorChar)
    $hasLogs = $false
    $logs = Get-ChildItem -LiteralPath $rootPath -File -Recurse -ErrorAction 'Continue' |
        Where-Object -FilterScript {
            $_.LastWriteTimeUtc -ge $Since.ToUniversalTime() -and
            ($_.Name -in 'Summary.txt', 'Detail.txt' -or $_.Name -like 'Summary_*.txt')
        }

    foreach ($log in $logs)
    {
        $relativePath = $log.FullName.Substring($rootPath.Length + 1)
        $target = Join-Path -Path $Destination -ChildPath $relativePath
        try
        {
            $content = Get-Content -LiteralPath $log.FullName -Raw -ErrorAction 'Stop'
            $null = New-Item -Path (Split-Path -Path $target -Parent) -ItemType 'Directory' -Force -ErrorAction 'Stop'
            $content -replace '(?im)^.*\b(?:\w*PASSWORD|\w*PWD|PID|PRODUCT\s*KEY)\s*[:=].*$', '[redacted]' |
                Set-Content -LiteralPath $target -Encoding 'utf8' -ErrorAction 'Stop'
            $hasLogs = $true
        }
        catch
        {
            Write-Warning -Message "Could not collect SQL Server Setup log '$relativePath'."
        }
    }

    return $hasLogs
}
