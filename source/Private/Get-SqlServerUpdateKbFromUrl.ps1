<#
    .SYNOPSIS
        Gets a release identifier from a conventional package URL.

    .DESCRIPTION
        Reads the KB number from the executable name used by Microsoft
        Download Center and the Microsoft Update Catalog.

    .PARAMETER Url
        Specifies the URL of an update executable.

    .PARAMETER DestinationPath
        Use the original release name at the destination for a mirror URL
        that omits the KB number.

    .EXAMPLE
        Get-SqlServerUpdateKbFromUrl -Url 'https://downloads.example.com/SQLServer2022-KB5022375-x64.exe'

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Returns the KB number if the file name identifies a release.
#>
function Get-SqlServerUpdateKbFromUrl
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Url,

        [Parameter()]
        [System.String]
        $DestinationPath
    )

    if (-not $Url.IsAbsoluteUri -or $Url.Scheme -ne 'https' -or $Url.UserInfo -or $Url.Fragment)
    {
        return
    }

    $pattern = '^SQLServer20\d{2}[-_]KB(?<KB>\d{6,8})[-_]x64(?:_[a-f0-9]{40})?\.exe$'
    try
    {
        $filename = [System.Uri]::UnescapeDataString($Url.Segments[-1])
        if ($filename -match $pattern -or
            ($DestinationPath -and [System.IO.Path]::GetFileName($DestinationPath) -match $pattern))
        {
            return 'KB' + $Matches.KB
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
