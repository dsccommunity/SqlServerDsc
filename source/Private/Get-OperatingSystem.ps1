<#
    .SYNOPSIS
        Gets the operating system CIM instance.

    .DESCRIPTION
        Gets the CIM instance for the Win32_OperatingSystem class. The result
        must include the operating system language (OSLanguage) that Reporting
        Services operations require.

    .EXAMPLE
        Get-OperatingSystem

        Returns the Win32_OperatingSystem CIM instance.

    .EXAMPLE
        (Get-OperatingSystem).OSLanguage

        Returns the operating system language code (e.g., 1033 for English).

    .INPUTS
        None.

    .OUTPUTS
        `Microsoft.Management.Infrastructure.CimInstance`

        Returns the Win32_OperatingSystem CIM instance.
#>
function Get-OperatingSystem
{
    [CmdletBinding()]
    [OutputType([Microsoft.Management.Infrastructure.CimInstance])]
    param ()

    Write-Verbose -Message $script:localizedData.Get_OperatingSystem_Getting

    try
    {
        $operatingSystem = Get-CimInstance -ClassName 'Win32_OperatingSystem' -Namespace 'root/cimv2' -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($null -eq $operatingSystem)
    {
        $exception = New-Exception -Message $script:localizedData.Get_OperatingSystem_FailedToGet
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GOS0001' -ErrorCategory 'ObjectNotFound' -TargetObject 'Win32_OperatingSystem'
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    if (-not $operatingSystem.PSObject.Properties['OSLanguage'] -or -not $operatingSystem.OSLanguage)
    {
        $exception = New-Exception -Message $script:localizedData.Get_OperatingSystem_MissingLanguage
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'GOS0002' -ErrorCategory 'InvalidData' -TargetObject $operatingSystem
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    return $operatingSystem
}
