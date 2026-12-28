<#
    .SYNOPSIS
        Applies one approved GDR through the LCM.

    .DESCRIPTION
        Enforces the same minimum and maximum version on the GDR branch.
        Disables the Windows reboot request for the CI agent.

    .EXAMPLE
        DSC_SqlServerUpdate_Gdr_Config @configurationParameters
#>
Configuration DSC_SqlServerUpdate_Gdr_Config
{
    Import-DscResource -ModuleName SqlServerDsc

    node $AllNodes.NodeName
    {
        SqlServerUpdate ApprovedUpdate
        {
            InstanceName         = $Node.InstanceName
            Path                 = $Node.PackageDirectory
            ServicingPolicy      = 'Gdr'
            MinimumVersion       = '16.0.1125.1'
            MaximumVersion       = '16.0.1125.1'
            AcceptLicensingTerms = $true
            SuppressReboot       = $true
        }
    }
}
