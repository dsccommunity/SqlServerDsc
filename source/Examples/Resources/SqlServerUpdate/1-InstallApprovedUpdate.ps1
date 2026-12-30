<#
    .EXAMPLE
        Download an approved GDR package and patch the default SQL Server 2022
        instance. Create C:\Approved and set its permissions first. This example
        uses a historical KB. Select the GDR that you approved for your instance.

        The Service block makes sure the Database Engine service runs before
        patching. Omit the block and its DependsOn entry if another process
        keeps the service running.
#>
Configuration Example
{
    Import-DscResource -ModuleName 'SqlServerDsc'
    Import-DscResource -ModuleName 'PSDesiredStateConfiguration' -Name 'Service'

    node localhost
    {
        SqlServerUpdatePackageFile ApprovedGdr
        {
            DestinationPath = 'C:\Approved\SQLServer2022-KB5042211-x64.exe'
            Ensure          = 'Present'
            KB              = 'KB5042211'
        }

        Service DatabaseEngine
        {
            Name  = 'MSSQLSERVER'
            State = 'Running'
        }

        SqlServerUpdate ApplyApprovedGdr
        {
            InstanceName         = 'MSSQLSERVER'
            Path                 = 'C:\Approved'
            Package              = 'SQLServer2022-KB5042211-x64.exe'
            ServicingPolicy      = 'Gdr'
            AcceptLicensingTerms = $true
            DependsOn            = @(
                '[SqlServerUpdatePackageFile]ApprovedGdr'
                '[Service]DatabaseEngine'
            )
        }
    }
}
