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
        ./New-TestSqlServerUpdateExecutable.ps1 -Path '/tmp/test.exe' -Version '16.0.4003.1' -KB '5022375' -BuildLabel 'qfe-cu1'
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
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
    $BuildLabel,

    [Parameter()]
    [System.Management.Automation.SwitchParameter]
    $Force
)

if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
{
    $ConfirmPreference = 'None'
}

$description = "Write a synthetic SQL Server update resource to $Path."
$confirmation = "Write a synthetic executable to $Path?"
if (-not $PSCmdlet.ShouldProcess($description, $confirmation, 'Create test fixture'))
{
    return
}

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
