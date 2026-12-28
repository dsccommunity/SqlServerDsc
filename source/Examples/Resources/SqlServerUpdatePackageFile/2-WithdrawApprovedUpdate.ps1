<#
    .EXAMPLE
        Remove one approved update from the folder. Update any configuration that
        uses the file before you withdraw it. The folder, its other files and
        installed updates stay in place.
#>
Configuration Example
{
    Import-DscResource -ModuleName 'SqlServerDsc'

    node localhost
    {
        SqlServerUpdatePackageFile WithdrawnUpdate
        {
            DestinationPath = 'C:\Approved\SQLServer2022-KB5042211-x64.exe'
            Ensure          = 'Absent'
        }
    }
}
