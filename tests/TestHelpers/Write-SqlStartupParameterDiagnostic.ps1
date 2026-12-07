function Write-SqlStartupParameterDiagnostic
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String] $InstanceName,

        [Parameter(Mandatory = $true)]
        [System.String] $Phase
    )

    # Diagnostics must not hide the original integration-test failure.
    $snapshot = [ordered] @{ Phase = $Phase; InstanceName = $InstanceName }
    try
    {
        $service = Get-SqlDscManagedComputerService -InstanceName $InstanceName -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
        $snapshot.ProviderStartupParameters = $service.StartupParameters
    }
    catch
    {
        $snapshot.ProviderReadError = $_.Exception.Message
    }

    try
    {
        $instanceNames = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL' -ErrorAction 'Stop'
        $instanceId = $instanceNames.PSObject.Properties[$InstanceName].Value
        if ([System.String]::IsNullOrWhiteSpace($instanceId))
        {
            throw 'SQL instance registry mapping was not found.'
        }

        $snapshot.RegistryPath = 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\{0}\MSSQLServer\Parameters' -f $instanceId
        $parameters = Get-ItemProperty -LiteralPath $snapshot.RegistryPath -ErrorAction 'Stop'
        $snapshot.RegistryStartupParameters = [ordered] @{}
        foreach ($property in $parameters.PSObject.Properties | Where-Object { $_.Name -match '^SQLArg[0-9]+$' } | Sort-Object -Property Name)
        {
            $snapshot.RegistryStartupParameters[$property.Name] = $property.Value
        }
    }
    catch
    {
        $snapshot.RegistryReadError = $_.Exception.Message
    }

    # JSON preserves control characters and the original Unicode text for comparison.
    Write-Information -MessageData ($snapshot | ConvertTo-Json -Depth 4 -Compress) -InformationAction 'Continue'
}
