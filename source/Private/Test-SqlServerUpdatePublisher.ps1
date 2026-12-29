<#
    .SYNOPSIS
        Checks the Microsoft signature and published SHA-256 of a package.

    .DESCRIPTION
        Requires a valid Microsoft Authenticode signature and compares the
        file contents with Microsoft's SHA-256 checksum when available.

    .PARAMETER FilePath
        Specifies the native path to an identified update executable.

    .PARAMETER KB
        Specifies the package's KB number for the warning.

    .PARAMETER Sha256
        Specifies the checksum obtained from the Microsoft Update Catalog.

    .EXAMPLE
        Test-SqlServerUpdatePublisher -FilePath 'C:\Updates\Update.exe' -KB 'KB5022375'

    .INPUTS
        None.

    .OUTPUTS
        `System.Boolean`

        Returns true if the signature and any supplied Microsoft checksum are valid.
#>
function Test-SqlServerUpdatePublisher
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $FilePath,

        [Parameter(Mandatory = $true)]
        [System.String]
        $KB,

        [Parameter()]
        [System.String]
        $Sha256
    )

    try
    {
        $signature = Get-AuthenticodeSignature -LiteralPath $FilePath -ErrorAction 'Stop'
        if ($signature.Status -ne 'Valid' -or $null -eq $signature.SignerCertificate -or
            $signature.SignerCertificate.Subject -notmatch '(?:^|,\s*)CN=Microsoft Corporation(?:,|$)' -or
            $signature.SignerCertificate.Issuer -notmatch '(?:^|,\s*)CN=Microsoft[^,]*(?:PCA|CA)(?:\s|,|$)')
        {
            Write-Warning -Message ($script:localizedData.Test_SqlDscServerUpdatePackage_Untrusted -f $FilePath)
            return $false
        }

        if (-not $Sha256)
        {
            Write-Warning -Message ($script:localizedData.Test_SqlDscServerUpdatePackage_HashUnavailable -f $KB)
            return $true
        }

        $fileHash = Get-FileHash -LiteralPath $FilePath -Algorithm 'SHA256' -ErrorAction 'Stop'
        if ($fileHash.Hash -ne $Sha256)
        {
            Write-Warning -Message ($script:localizedData.Test_SqlDscServerUpdatePackage_HashMismatch -f $FilePath)
            return $false
        }
    }
    catch
    {
        $PSCmdlet.WriteError($_)
        return $false
    }

    return $true
}
