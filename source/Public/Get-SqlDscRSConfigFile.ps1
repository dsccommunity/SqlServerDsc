<#
    .SYNOPSIS
        Gets the RsReportServer.config configuration file as an XML object.

    .DESCRIPTION
        Gets the RsReportServer.config configuration file for SQL Server
        Reporting Services (SSRS) or Power BI Report Server (PBIRS) as an
        XML document object. This allows programmatic access to configuration
        settings using standard XML navigation or XPath queries.

        Use InstanceName to look up the file path in the registry. If you
        already have the setup configuration, use SetupConfiguration to read
        the file without another registry lookup. Use Path to specify the
        file directly.

    .PARAMETER InstanceName
        Specifies the name of the Reporting Services instance. This is typically
        'SSRS' for SQL Server Reporting Services or 'PBIRS' for Power BI Report
        Server. This parameter is mandatory when not passing a configuration object
        or a direct path.

    .PARAMETER SetupConfiguration
        Supply a setup configuration from `Get-SqlDscRSSetupConfiguration`.
        The command reads the file at ConfigFilePath and uses InstanceName
        in diagnostic messages. This parameter accepts pipeline input.

    .PARAMETER Path
        Specifies the direct path to the RsReportServer.config file. Use this
        parameter to read configuration files from non-standard locations or
        backup copies.

    .EXAMPLE
        Get-SqlDscRSConfigFile -InstanceName 'SSRS'

        Returns the rsreportserver.config file content as an XML object for
        the SSRS instance.

    .EXAMPLE
        Get-SqlDscRSConfigFile -InstanceName 'PBIRS'

        Returns the rsreportserver.config file content as an XML object for
        the Power BI Report Server instance.

    .EXAMPLE
        $setup = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'InstanceName', 'ConfigFilePath'
        Get-SqlDscRSConfigFile -SetupConfiguration $setup

        Read the SSRS configuration file as XML using the path in the setup object.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -Property 'InstanceName', 'ConfigFilePath' |
            Get-SqlDscRSConfigFile

        Read the configuration file for each installed report server instance.

    .EXAMPLE
        Get-SqlDscRSConfigFile -Path 'C:\Backup\rsreportserver.config'

        Reads the configuration file from the specified path.

    .EXAMPLE
        $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS'
        $config.Configuration.Service.IsSchedulingService

        Gets the config file and accesses the scheduling service setting directly
        using dot notation.

    .EXAMPLE
        $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS'
        $config.SelectSingleNode('//Authentication/AuthenticationTypes')

        Uses XPath to query the authentication types configuration section.

    .EXAMPLE
        $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS'
        $config.SelectNodes('//Extension[@Name]') | ForEach-Object { $_.Name }

        Uses XPath to list all extension names defined in the configuration.

    .EXAMPLE
        $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS'
        $config.Configuration.URLReservations.Application |
            Where-Object { $_.Name -eq 'ReportServerWebService' } |
            Select-Object -ExpandProperty URLs

        Gets the URL reservations for the Report Server Web Service application.

    .EXAMPLE
        $config = Get-SqlDscRSConfigFile -InstanceName 'SSRS'
        $smtpServer = $config.SelectSingleNode('//RSEmailDPConfiguration/SMTPServer')
        if ($smtpServer) { $smtpServer.InnerText }

        Uses XPath to retrieve the SMTP server configuration for email delivery.

    .INPUTS
        `System.Object`

        Accepts the setup configuration object from `Get-SqlDscRSSetupConfiguration` via
        pipeline.

    .OUTPUTS
        `System.Xml.XmlDocument`

        Returns the configuration file content as an XML document object.

    .NOTES
        For more information about the RsReportServer.config configuration file,
        see the Microsoft documentation:
        https://learn.microsoft.com/en-us/sql/reporting-services/report-server/rsreportserver-config-configuration-file
#>
function Get-SqlDscRSConfigFile
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the examples use pipeline input and XPath the rule cannot validate.')]
    [CmdletBinding(DefaultParameterSetName = 'ByInstanceName')]
    [OutputType([System.Xml.XmlDocument])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstanceName')]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = 'ByConfiguration')]
        [System.Object]
        $SetupConfiguration,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByPath')]
        [System.String]
        $Path
    )

    process
    {
        $configFilePath = $null

        switch ($PSCmdlet.ParameterSetName)
        {
            'ByInstanceName'
            {
                Write-Verbose -Message ($script:localizedData.Get_SqlDscRSConfigFile_GettingConfigFile -f $InstanceName)

                try
                {
                    $setupConfiguration = Get-SqlDscRSSetupConfiguration -InstanceName $InstanceName -Property 'ConfigFilePath' -ErrorAction 'Stop'
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

                if (-not $setupConfiguration)
                {
                    $errorMessage = $script:localizedData.Get_SqlDscRSConfigFile_InstanceNotFound -f $InstanceName

                    $exception = New-Exception -Message $errorMessage

                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSCF0001' -ErrorCategory 'ObjectNotFound' -TargetObject $InstanceName

                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                if ([System.String]::IsNullOrWhiteSpace($setupConfiguration.ConfigFilePath))
                {
                    $errorMessage = $script:localizedData.Get_SqlDscRSConfigFile_ConfigFilePathNotFound -f $InstanceName

                    $exception = New-Exception -Message $errorMessage

                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSCF0002' -ErrorCategory 'ObjectNotFound' -TargetObject $InstanceName

                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                $configFilePath = $setupConfiguration.ConfigFilePath
            }

            'ByConfiguration'
            {
                Write-Verbose -Message ($script:localizedData.Get_SqlDscRSConfigFile_GettingConfigFile -f $SetupConfiguration.InstanceName)

                if ([System.String]::IsNullOrWhiteSpace($SetupConfiguration.ConfigFilePath))
                {
                    $errorMessage = $script:localizedData.Get_SqlDscRSConfigFile_ConfigFilePathNotFound -f $SetupConfiguration.InstanceName

                    $exception = New-Exception -Message $errorMessage

                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSCF0002' -ErrorCategory 'ObjectNotFound' -TargetObject $SetupConfiguration.InstanceName

                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                $configFilePath = $SetupConfiguration.ConfigFilePath
            }

            'ByPath'
            {
                Write-Verbose -Message ($script:localizedData.Get_SqlDscRSConfigFile_ReadingFromPath -f $Path)

                try
                {
                    if (-not (Test-Path -Path $Path -PathType 'Leaf' -ErrorAction 'Stop'))
                    {
                        $errorMessage = $script:localizedData.Get_SqlDscRSConfigFile_FileNotFound -f $Path

                        $exception = New-Exception -Message $errorMessage

                        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSCF0004' -ErrorCategory 'ObjectNotFound' -TargetObject $Path

                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

                $configFilePath = $Path
            }
        }

        Write-Verbose -Message ($script:localizedData.Get_SqlDscRSConfigFile_FoundConfigFile -f $configFilePath)

        try
        {
            $configContent = Get-Content -LiteralPath $configFilePath -Force -ErrorAction 'Stop'
            [System.Xml.XmlDocument] $configXml = $configContent -join [System.Environment]::NewLine
        }
        catch
        {
            $errorMessage = $script:localizedData.Get_SqlDscRSConfigFile_FailedToReadConfigFile -f $configFilePath

            $exception = New-Exception -Message $errorMessage -ErrorRecord $_

            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSCF0003' -ErrorCategory 'ReadError' -TargetObject $configFilePath

            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        return $configXml
    }
}
