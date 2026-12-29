<#
    .EXAMPLE
        Maintain the Sales instance of SQL Server 2022 from an existing share.
        Grant the execution account read access to the share and its files.
        Start the instance before applying this configuration.

        This example permits CU servicing and selects the highest applicable
        build between CU14 and CU14 + GDR. Use the four-part version limits
        that your organization approved.
#>
Configuration Example
{
    Import-DscResource -ModuleName 'SqlServerDsc'

    node localhost
    {
        SqlServerUpdate ApprovedBuild
        {
            InstanceName         = 'Sales'
            Path                 = '\\FileServer\Sql2022Updates'
            MinimumVersion       = '16.0.4135.4'
            MaximumVersion       = '16.0.4140.3'
            ServicingPolicy      = 'CumulativeUpdate'
            AcceptLicensingTerms = $true
        }
    }
}
