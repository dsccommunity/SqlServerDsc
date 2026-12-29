<#
    .SYNOPSIS
        Gets the local identity of a SQL Server update executable.

    .DESCRIPTION
        Reads the embedded version resources. It uses the setup stub's build
        label to identify the servicing branch where that label is available.

    .PARAMETER FilePath
        Specifies the native path to the executable.

    .EXAMPLE
        Get-SqlServerUpdateFileIdentity -FilePath 'C:\Updates\Update.exe'

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns the package identity if the file is a SQL Server update.
#>
function Get-SqlServerUpdateFileIdentity
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $FilePath
    )

    if ([System.IO.Path]::GetExtension($FilePath) -ne '.exe')
    {
        return
    }

    try
    {
        $file = Get-Item -LiteralPath $FilePath -Force -ErrorAction 'Stop'
        if ($file -isnot [System.IO.FileInfo])
        {
            return
        }

        $resources = @(Read-SqlServerUpdateVersionResource -FilePath $FilePath -ErrorAction 'Stop')
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    # The package resource stores these fields as aligned UTF-16 strings.
    # Require a known package wrapper and full package metadata, independent of
    # the file's external name. Treat unrecognized version labels as unknown.
    $packageResource = @(
        $resources | Where-Object -FilterScript {
            $_ -match 'InternalName\0{1,2}(?:boxstub_sql|SFXCAB\.EXE)\0' -and
            $_ -match 'Package Type\0{1,2}hotfix\0' -and
            $_ -match 'Applies to\0{1,2}SQL Server 20\d{2}\0'
        }
    )

    if ($packageResource.Count -ne 1)
    {
        return
    }

    if ($packageResource[0] -notmatch 'Package Version\0{1,2}(?<Version>\d+\.\d+\.\d+\.\d+)\0')
    {
        return
    }

    $version = $null
    if (-not [System.Version]::TryParse($Matches.Version, [ref] $version) -or $version.Major -lt 14)
    {
        return
    }

    if ($packageResource[0] -notmatch 'KB Article Number\0{1,2}(?<KB>\d{6,8})\0')
    {
        return
    }

    $kbNumber = 'KB' + $Matches.KB
    $baseline = $null
    $architecture = $null
    $updateType = 'Unknown'
    $branch = 'Unknown'
    $updateLevel = $null

    if ($packageResource[0] -match 'Baseline\0{1,2}(?<Baseline>\d+\.\d+\.\d+\.\d+)\0')
    {
        $null = [System.Version]::TryParse($Matches.Baseline, [ref] $baseline)
    }

    if ($packageResource[0] -match 'CPU\0{1,2}(?<Architecture>amd64|arm64|x86)\0')
    {
        $architecture = $Matches.Architecture
    }

    $stampPattern = 'FileVersion\0{1,2}(?<Year>20\d{2})\.0*(?<SqlVersion>\d+)\.(?<Build>\d+)\.(?<Revision>\d+)' +
        '\s+\(+sql20\d{2}_rtm_(?<Label>[^).\0\s]+)\)'

    foreach ($resource in $resources)
    {
        if ($resource -match $stampPattern -and [System.Int32] $Matches.SqlVersion -eq ($version.Major * 10 + $version.Minor) -and
            [System.Int32] $Matches.Build -eq $version.Build -and [System.Int32] $Matches.Revision -eq $version.Revision)
        {
            $label = $Matches.Label

            if ($label -match '^gdr\d*$')
            {
                $updateType = 'Gdr'
                $branch = 'Gdr'
            }
            elseif ($label -match '^(?:qfe[-_])?cu(?<Level>\d+)(?<Security>[-_]gdr\d*)?$')
            {
                $updateLevel = 'CU' + $Matches.Level
                $branch = 'CumulativeUpdate'
                $updateType = 'CumulativeUpdate'
                if ($Matches['Security'])
                {
                    $updateType = 'CumulativeUpdateGdr'
                }
            }

            break
        }
    }

    return [PSCustomObject] @{
        Version = $version
        KB = $kbNumber
        UpdateType = $updateType
        ServicingBranch = $branch
        UpdateLevel = $updateLevel
        BaselineVersion = $baseline
        Architecture = $architecture
        FilePath = $FilePath
        Source = 'File'
        KBUrl = [System.Uri] "https://support.microsoft.com/help/$($kbNumber.Substring(2))"
    }
}
