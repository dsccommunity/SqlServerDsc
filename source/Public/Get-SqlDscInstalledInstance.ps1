<#
    .SYNOPSIS
        Returns the installed instances on the current node.

    .DESCRIPTION
        Returns the installed instances on the current node.

    .PARAMETER InstanceName
       Specifies the instance name to return instances for.

    .PARAMETER ServiceType
        Specifies the service type to filter instances by. Valid values are
        'DatabaseEngine', 'AnalysisServices', and 'ReportingServices'.

    .INPUTS
        None.

    .OUTPUTS
        `System.Object[]`

    .EXAMPLE
        Get-SqlDscInstalledInstance

        Returns all installed instances.
#>
function Get-SqlDscInstalledInstance
{
    [CmdletBinding()]
    [OutputType([System.Object[]])]
    param
    (
        [Parameter()]
        [System.String]
        $InstanceName,

        [Parameter()]
        [ValidateSet('DatabaseEngine', 'AnalysisServices', 'ReportingServices')]
        [System.String[]]
        $ServiceType
    )

    if ($PSBoundParameters.ContainsKey('InstanceName'))
    {
        $InstanceName = $InstanceName.ToUpper()
    }

    $instances = @()

    try
    {
        $installedServiceType = Get-ChildItem -Path 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names' -ErrorAction 'Stop'
    }
    catch [System.Management.Automation.ItemNotFoundException]
    {
        # SQL Server creates the Instance Names key on the first installation.
        return
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    foreach ($currentServiceType in $installedServiceType)
    {
        $serviceTypeName = switch ($currentServiceType.PSChildName)
        {
            'OLAP'
            {
                'AnalysisServices'

                break
            }

            'SQL'
            {
                'DatabaseEngine'

                break
            }

            'RS'
            {
                'ReportingServices'

                break
            }
        }

        if ($PSBoundParameters.ContainsKey('ServiceType') -and $serviceTypeName -notin $ServiceType)
        {
            continue
        }

        try
        {
            $instanceNames = $currentServiceType.GetValueNames()
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            continue
        }

        foreach ($currentInstanceName in $instanceNames)
        {
            if ($PSBoundParameters.ContainsKey('InstanceName') -and $currentInstanceName -ne $InstanceName)
            {
                continue
            }

            try
            {
                $instanceId = $currentServiceType.GetValue($currentInstanceName)
            }
            catch
            {
                $PSCmdlet.WriteError($_)
                continue
            }

            if ([System.String]::IsNullOrWhiteSpace($currentInstanceName) -or
                $instanceId -isnot [System.String] -or
                [System.String]::IsNullOrWhiteSpace($instanceId))
            {
                $errorMessage = $script:localizedData.Get_SqlDscInstalledInstance_InvalidRegistration -f $currentInstanceName
                $exception = New-Exception -Message $errorMessage
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GSDII0001' -ErrorCategory 'InvalidData' -TargetObject $currentInstanceName

                $PSCmdlet.WriteError($errorRecord)
                continue
            }

            $instances += [PSCustomObject] @{
                ServiceType  = $serviceTypeName
                InstanceName = $currentInstanceName
                InstanceId   = $instanceId
            }
        }
    }

    return $instances
}
