<#
    .SYNOPSIS
        Resolves an exact SQL Server update in the Microsoft Update Catalog.

    .DESCRIPTION
        Looks up an x64 executable by KB. Returns the download URL and the
        SHA-256 checksum when the catalog provides one. The catalog pages
        are parsed as data and their scripts do not run.

    .PARAMETER KB
        Specifies the exact KB identifier.

    .PARAMETER Url
        Select only the catalog entry for this exact download URL.

    .PARAMETER Optional
        Permit a missing catalog entry or unavailable connection for checksum
        lookup. A KB-only lookup still requires an unambiguous result.

    .EXAMPLE
        Get-SqlServerUpdateCatalogFile -KB 'KB5022375'

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns the exact release URL and the Microsoft checksum if available.
#>
function Get-SqlServerUpdateCatalogFile
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidatePattern('^KB\d{6,8}$')]
        [System.String]
        $KB,

        [Parameter()]
        [System.Uri]
        $Url,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Optional
    )

    $catalog = 'https://www.catalog.update.microsoft.com'
    $files = [System.Collections.Generic.Dictionary[System.String, System.Object]]::new([System.StringComparer]::Ordinal)
    try
    {
        $searchPage = Invoke-SqlServerUpdateWebRequest -Uri "$catalog/Search.aspx?q=$KB" -ErrorAction 'Stop'
        $updateIds = [System.Text.RegularExpressions.Regex]::Matches(
            $searchPage.Content, "\bid\s*=\s*['""](?<Id>[0-9a-fA-F-]{36})_link['""]"
        )

        foreach ($updateMatch in $updateIds)
        {
            $updateId = $updateMatch.Groups['Id'].Value
            $validId = [System.Guid]::Empty
            if (-not [System.Guid]::TryParse($updateId, [ref] $validId))
            {
                continue
            }

            $body = @{
                updateIDs = '[{"size":0,"updateID":"{0}","uidInfo":"{0}"}]'.Replace('{0}', $validId.ToString())
            }

            $dialog = Invoke-SqlServerUpdateWebRequest -Uri "$catalog/DownloadDialog.aspx" -Body $body -ErrorAction 'Stop'
            $urlPattern = "(?<Index>downloadInformation\[\d+\]\.files\[\d+\])\.url\s*=\s*'(?<Url>https://[^']+)';"
            $urlMatches = [System.Text.RegularExpressions.Regex]::Matches($dialog.Content, $urlPattern)
            foreach ($urlMatch in $urlMatches)
            {
                $uri = [System.Uri] $urlMatch.Groups['Url'].Value
                if (($Url -and -not [System.String]::Equals($uri.AbsoluteUri, $Url.AbsoluteUri, [System.StringComparison]::Ordinal)) -or
                    $uri.Host -notmatch '(^|\.)download\.windowsupdate\.com$' -or
                    (Get-SqlServerUpdateKbFromUrl -Url $uri) -ne $KB)
                {
                    continue
                }

                $checksum = $null
                $index = [System.Text.RegularExpressions.Regex]::Escape($urlMatch.Groups['Index'].Value)
                if ($dialog.Content -match "$index\.sha256\s*=\s*'(?<Hash>[A-Za-z0-9+/]{43}=)'")
                {
                    $bytes = [System.Convert]::FromBase64String($Matches.Hash)
                    $checksum = [System.BitConverter]::ToString($bytes).Replace('-', '')
                }

                $files[$uri.AbsoluteUri] = [PSCustomObject] @{
                    Url = $uri
                    Sha256 = $checksum
                }

                # Another catalog entry cannot change which URL the caller selected.
                if ($Url -and $checksum)
                {
                    return $files[$uri.AbsoluteUri]
                }
            }
        }
    }
    catch
    {
        if (-not ($Optional -and $_.FullyQualifiedErrorId -like 'ISSUWR0001,*'))
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($files.Count -lt 2)
        {
            # An incomplete lookup cannot supply a checksum.
            return
        }
    }

    if ($Optional -and $files.Count -eq 0)
    {
        return
    }

    if ($files.Count -ne 1)
    {
        $message = $script:localizedData.Get_SqlServerUpdateCatalogFile_NoDownload -f $KB
        $exception = New-Exception -Message $message
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSSUCF0001' -ErrorCategory 'ObjectNotFound' -TargetObject $KB
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    return $files.Values
}
