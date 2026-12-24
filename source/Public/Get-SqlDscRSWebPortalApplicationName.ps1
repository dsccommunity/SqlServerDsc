<#
    .SYNOPSIS
        Gets the Reporting Services web portal application name based on version.

    .DESCRIPTION
        Gets the Reporting Services web portal application name based on the SQL
        Server major version. SQL Server 2016 (version 13) and later use
        'ReportServerWebApp', while earlier versions use 'ReportManager'.

        Supply a version from `Get-SqlDscRSVersion` or a setup object
        that includes CurrentVersion.

        See more information at:
        https://docs.microsoft.com/en-us/sql/reporting-services/breaking-changes-in-sql-server-reporting-services-in-sql-server-2016

    .PARAMETER SetupConfiguration
        Supply a setup object from `Get-SqlDscRSSetupConfiguration` that
        includes CurrentVersion.

    .PARAMETER Version
        Supply the report server version from `Get-SqlDscRSVersion`.

    .EXAMPLE
        $version = Get-SqlDscRSVersion -InstanceName 'SSRS'
        Get-SqlDscRSWebPortalApplicationName -Version $version

        Get the web portal application name using a known version.

    .EXAMPLE
        Get-SqlDscRSVersion -InstanceName 'SSRS' | Get-SqlDscRSWebPortalApplicationName

        Get the web portal application name for the installed report server.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'CurrentVersion' |
            Get-SqlDscRSWebPortalApplicationName

        Returns 'ReportServerWebApp' or 'ReportManager' based on the SQL Server
        version, using pipeline input from the setup configuration object.

    .INPUTS
        `System.Version`

        Accepts the report server version via the pipeline.

    .INPUTS
        `System.Management.Automation.PSCustomObject`

        Accepts setup configuration object via pipeline.

    .OUTPUTS
        `System.String`

        Returns either 'ReportServerWebApp' for SQL Server 2016 and later,
        or 'ReportManager' for earlier versions.
#>
function Get-SqlDscRSWebPortalApplicationName
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the examples use pipeline input the rule cannot validate.')]
    [CmdletBinding(DefaultParameterSetName = 'ByVersion', PositionalBinding = $false)]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'ByVersion', ValueFromPipeline = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true, ParameterSetName = 'BySetupConfiguration', Position = 0, ValueFromPipeline = $true)]
        [System.Object]
        $SetupConfiguration
    )

    process
    {
        Write-Debug -Message $script:localizedData.Get_SqlDscRSWebPortalApplicationName_GettingApplicationName

        if ($PSCmdlet.ParameterSetName -eq 'BySetupConfiguration')
        {
            try
            {
                $Version = Get-SqlDscRSVersion -SetupConfiguration $SetupConfiguration -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if (-not $Version)
            {
                return
            }
        }

        <#
            SQL Server Reporting Services Web Portal application name changed
            in SQL Server 2016 (version 13).
        #>
        if ($Version.Major -ge 13)
        {
            $reportsApplicationName = 'ReportServerWebApp'
        }
        else
        {
            $reportsApplicationName = 'ReportManager'
        }

        Write-Debug -Message ($script:localizedData.Get_SqlDscRSWebPortalApplicationName_ApplicationName -f $reportsApplicationName)

        return $reportsApplicationName
    }
}
