<#
    .SYNOPSIS
        Gets a release identifier from a conventional package URL.

    .DESCRIPTION
        Reads the KB number from the executable name used by Microsoft
        Download Center and the Microsoft Update Catalog.

    .PARAMETER Url
        Specifies the URL of an update executable.

    .EXAMPLE
        Get-SqlServerUpdateKbFromUrl -Url 'https://downloads.example.com/SQLServer2022-KB5022375-x64.exe'
#>
function Get-SqlServerUpdateKbFromUrl
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Url
    )

    if ($Url.IsAbsoluteUri -and $Url.Scheme -eq 'https' -and -not $Url.UserInfo -and -not $Url.Fragment -and
        [System.Uri]::UnescapeDataString($Url.Segments[-1]) -match
        '^SQLServer20\d{2}[-_]KB(?<KB>\d{6,8})[-_]x64(?:_[a-f0-9]{40})?\.exe$')
    {
        return 'KB' + $Matches.KB
    }
}
