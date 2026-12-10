function Get-SqlIntegrationMediaTime
{
    throw 'Media readiness timing is not implemented.'
}

function Wait-SqlIntegrationMediaVolume
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object] $DiskImage,

        [System.Double] $TimeoutSeconds = 60,

        [System.Double] $PollIntervalSeconds = 2
    )

    throw 'Mounted media readiness is not implemented.'
}

Export-ModuleMember -Function Wait-SqlIntegrationMediaVolume
