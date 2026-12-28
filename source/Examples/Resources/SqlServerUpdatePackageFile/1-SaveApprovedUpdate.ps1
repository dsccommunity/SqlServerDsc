<#
    .EXAMPLE
        Keep an approved SQL Server update in an existing folder. This example
        uses a historical KB. Use the KB approved by your organization.

        The target node needs access to the Microsoft download locations.
        Grant the execution account permission to maintain files in the folder.
#>
Configuration Example
{
    Import-DscResource -ModuleName 'SqlServerDsc'

    node localhost
    {
        SqlServerUpdatePackageFile ApprovedUpdate
        {
            DestinationPath = 'C:\Approved\SQLServer2022-KB5042211-x64.exe'
            Ensure          = 'Present'
            KB              = 'KB5042211'
        }
    }
}
