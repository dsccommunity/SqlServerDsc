<#
    .SYNOPSIS
        Gets the log file path for SQL Server Reporting Services or Power BI
        Report Server.

    .DESCRIPTION
        Gets the log file folder path for SQL Server Reporting Services (SSRS)
        or Power BI Report Server (PBIRS). The returned path is the ErrorDumpDirectory
        from the instance's setup configuration, which contains the LogFiles folder
        where service logs, portal logs, and memory dumps are stored.

        The command uses ErrorDumpDirectory if the input object includes it.
        Otherwise, the command reads the path from the registry. If a read
        fails, the command reports the error and continues with the next input.

        The returned path can be used with `Get-ChildItem` and `Get-Content` to
        access and read the log files.

        Common log file types in this folder:
        - ReportingServicesService*.log - Web service activity logs
        - RSPortal*.log - Portal access and activity logs
        - SQLDumpr*.mdmp - Memory dumps for error analysis

    .PARAMETER InstanceName
        Specifies the name of the Reporting Services instance. This is typically
        'SSRS' for SQL Server Reporting Services or 'PBIRS' for Power BI Report
        Server. This parameter is mandatory when not passing a configuration object.

    .PARAMETER Configuration
        Supply a configuration from `Get-SqlDscRSConfiguration` or
        `Get-SqlDscRSSetupConfiguration`. Include ErrorDumpDirectory to
        use the supplied path or InstanceName to look up the path.

    .EXAMPLE
        Get-SqlDscRSLogPath -InstanceName 'SSRS'

        Returns the log file folder path for the SQL Server Reporting Services
        instance 'SSRS'.

    .EXAMPLE
        Get-SqlDscRSLogPath -InstanceName 'PBIRS'

        Returns the log file folder path for the Power BI Report Server
        instance 'PBIRS'.

    .EXAMPLE
        Get-SqlDscRSConfiguration -InstanceName 'SSRS' | Get-SqlDscRSLogPath

        Gets the configuration for SSRS and pipes it to Get-SqlDscRSLogPath to
        retrieve the log folder path.

    .EXAMPLE
        Get-SqlDscRSLogPath -InstanceName 'SSRS' | Get-ChildItem -Filter '*.log'

        Gets the log path for SSRS and lists all .log files in that folder.

    .EXAMPLE
        $logPath = Get-SqlDscRSLogPath -InstanceName 'SSRS'
        Get-ChildItem -Path $logPath -Filter 'ReportingServicesService*.log' |
            Sort-Object -Property LastWriteTime -Descending |
            Select-Object -First 1 |
            Get-Content -Tail 100

        Gets the most recent web service log file and displays the last 100 lines.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -Property 'ErrorDumpDirectory' | Get-SqlDscRSLogPath

        Get the log folders for all instances with one setup query.

    .INPUTS
        `System.Management.Automation.PSCustomObject`

        Accepts a setup configuration from `Get-SqlDscRSSetupConfiguration`.

    .INPUTS
        `Microsoft.Management.Infrastructure.CimInstance`

        Accepts MSReportServer_ConfigurationSetting CIM instance via pipeline.

    .OUTPUTS
        `System.String`

        Returns the path to the log files folder for the specified Reporting
        Services instance.
#>
function Get-SqlDscRSLogPath
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the examples use pipeline input the rule cannot validate.')]
    [CmdletBinding(DefaultParameterSetName = 'ByInstanceName')]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstanceName')]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ByConfiguration')]
        [System.Object]
        $Configuration
    )

    process
    {
        $setupConfiguration = $null

        if ($PSCmdlet.ParameterSetName -eq 'ByConfiguration')
        {
            $InstanceName = $Configuration.InstanceName

            if ($Configuration.PSObject.Properties['ErrorDumpDirectory'])
            {
                $setupConfiguration = $Configuration
            }
        }

        if ($null -eq $setupConfiguration)
        {
            Write-Verbose -Message ($script:localizedData.Get_SqlDscRSLogPath_GettingPath -f $InstanceName)

            try
            {
                $setupConfiguration = Get-SqlDscRSSetupConfiguration -InstanceName $InstanceName -Property 'ErrorDumpDirectory' -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                return
            }

            if (-not $setupConfiguration)
            {
                $errorMessage = $script:localizedData.Get_SqlDscRSLogPath_InstanceNotFound -f $InstanceName

                $exception = New-Exception -Message $errorMessage

                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSLP0001' -ErrorCategory 'ObjectNotFound' -TargetObject $InstanceName

                $PSCmdlet.WriteError($errorRecord)
                return
            }
        }

        if ([System.String]::IsNullOrWhiteSpace($setupConfiguration.ErrorDumpDirectory))
        {
            $errorMessage = $script:localizedData.Get_SqlDscRSLogPath_LogPathNotFound -f $InstanceName

            $exception = New-Exception -Message $errorMessage

            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSLP0002' -ErrorCategory 'ObjectNotFound' -TargetObject $InstanceName

            $PSCmdlet.WriteError($errorRecord)
            return
        }

        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSLogPath_FoundPath -f $setupConfiguration.ErrorDumpDirectory)

        return $setupConfiguration.ErrorDumpDirectory
    }
}
