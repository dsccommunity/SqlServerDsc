<#
    .SYNOPSIS
        Provides readiness checks for integration-test prerequisites.
#>

function Get-IntegrationReadinessTime
{
    throw [System.NotImplementedException]::new('Integration readiness clock is not implemented.')
}

function Wait-SqlIntegrationMediaVolume
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $DiskImage,

        [Parameter()]
        [System.Double]
        $TimeoutSeconds = 60,

        [Parameter()]
        [System.Double]
        $PollIntervalSeconds = 2
    )

    throw [System.NotImplementedException]::new('Integration media readiness is not implemented.')
}

Export-ModuleMember -Function 'Wait-SqlIntegrationMediaVolume'
