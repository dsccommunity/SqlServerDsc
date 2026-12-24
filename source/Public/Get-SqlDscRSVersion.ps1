<#
    .SYNOPSIS
        Gets the current version of SQL Server Reporting Services or Power BI Report Server.

    .DESCRIPTION
        Reads CurrentVersion from the registry or uses the value in a setup
        configuration. The command does not query the report server CIM provider.
        If the instance name is not registered, the command returns no object.

    .PARAMETER InstanceName
        Specify the name of the local report server instance, such as SSRS or PBIRS.

    .PARAMETER InstanceId
        Supply the registry ID from `Get-SqlDscInstalledInstance` to skip instance
        discovery. On older installations, the ID can differ from the instance name.

    .PARAMETER AllowMissing
        Return no object if the registry has no CurrentVersion value. The command
        still reports an invalid version or a registry access failure.

    .PARAMETER SetupConfiguration
        Supply a setup configuration that includes CurrentVersion. You can
        pipe the output of `Get-SqlDscRSSetupConfiguration` to this command.

    .EXAMPLE
        Get-SqlDscRSVersion -InstanceName 'SSRS'

        Get the installed version of SQL Server Reporting Services.

    .EXAMPLE
        Get-SqlDscRSVersion -InstanceName 'PBIRS' -AllowMissing

        Get the version of Power BI Report Server if the registry contains it.

    .EXAMPLE
        Get-SqlDscRSVersion -InstanceId 'MSRS13.MSSQLSERVER'

        Get the version of a registered SQL Server 2016 report server instance.

    .EXAMPLE
        Get-SqlDscRSVersion -InstanceId 'SSRS' -AllowMissing

        Get the version by registry ID if the version is available.

    .EXAMPLE
        $setupConfiguration = Get-SqlDscRSSetupConfiguration -InstanceName 'SSRS' -Property 'CurrentVersion'
        Get-SqlDscRSVersion -SetupConfiguration $setupConfiguration

        Use the version in the setup object without reading the registry again.

    .EXAMPLE
        Get-SqlDscRSSetupConfiguration -Property 'CurrentVersion' |
            Get-SqlDscRSVersion

        Get the version of each installed report server instance.

    .INPUTS
        `System.Management.Automation.PSCustomObject`

        Accepts setup configuration object via pipeline.

    .OUTPUTS
        `System.Version`

        Returns the version of the Reporting Services instance.
#>
function Get-SqlDscRSVersion
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the examples use pipeline input the rule cannot validate.')]
    [CmdletBinding(DefaultParameterSetName = 'BySetupConfiguration', PositionalBinding = $false)]
    [OutputType([System.Version])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstanceName')]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByInstanceId')]
        [ValidatePattern('^[^\\/]+$')]
        [System.String]
        $InstanceId,

        [Parameter(ParameterSetName = 'ByInstanceName')]
        [Parameter(ParameterSetName = 'ByInstanceId')]
        [System.Management.Automation.SwitchParameter]
        $AllowMissing,

        [Parameter(Mandatory = $true, ParameterSetName = 'BySetupConfiguration', Position = 0, ValueFromPipeline = $true)]
        [System.Object]
        $SetupConfiguration
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'BySetupConfiguration')
        {
            $currentVersion = $SetupConfiguration.CurrentVersion
            $targetObject = $SetupConfiguration
        }
        else
        {
            try
            {
                if ($PSCmdlet.ParameterSetName -eq 'ByInstanceName')
                {
                    $instance = Get-SqlDscInstalledInstance -InstanceName $InstanceName -ServiceType 'ReportingServices' -ErrorAction 'Stop'

                    if (-not $instance)
                    {
                        return
                    }

                    $InstanceId = $instance.InstanceId
                }

                $path = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\MSSQLServer\CurrentVersion' -f $InstanceId
                $currentVersion = Get-RegistryPropertyValue -Path $path -Name 'CurrentVersion' -AllowMissing -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if ($AllowMissing -and [System.String]::IsNullOrEmpty($currentVersion))
            {
                return
            }

            $targetObject = $InstanceId
        }

        if ([System.String]::IsNullOrEmpty($currentVersion))
        {
            Write-Error -Message $script:localizedData.Get_SqlDscRSVersion_VersionNotFound -Category 'ObjectNotFound' -ErrorId 'GSRSV0001' -TargetObject $targetObject
            return
        }

        try
        {
            $version = [System.Version] $currentVersion
        }
        catch
        {
            if ($PSCmdlet.ParameterSetName -eq 'BySetupConfiguration')
            {
                $PSCmdlet.WriteError($_)
                return
            }

            $exception = New-Exception -Message $script:localizedData.Get_SqlDscRSVersion_VersionNotFound -ErrorRecord $_
            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSRSV0001' -ErrorCategory 'InvalidData' -TargetObject $targetObject
            $PSCmdlet.WriteError($errorRecord)
            return
        }

        return $version
    }
}
