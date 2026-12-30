<#
    .SYNOPSIS
        Checks whether the Windows LCM can register a Boolean DSC property.

    .DESCRIPTION
        Runs only on a disposable Windows PowerShell agent. Compares a minimal
        resource with the six resource schemas from Azure Pipelines build 14565.
        Records the value the LCM passes to Test() without contacting SQL Server.

    .PARAMETER PropertyName
        The property name for this agent. Each agent tests one spelling.

    .EXAMPLE
        Invoke-CILcmPropertyDiagnostic -PropertyName '_exist'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Invoke-CILcmPropertyDiagnostic
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('_exist', 'Exist')]
        [System.String]
        $PropertyName
    )

    if ($env:TF_BUILD -ne 'True' -or $PSVersionTable.PSEdition -ne 'Desktop' -or $PSVersionTable.PSVersion.Minor -ne 1)
    {
        throw 'Use an isolated Windows PowerShell 5.1 Azure Pipelines agent.'
    }

    $ErrorActionPreference = 'Stop'
    $root = Join-Path -Path $env:AGENT_TEMPDIRECTORY -ChildPath 'diagnostic'
    $modules = Join-Path -Path $env:ProgramFiles -ChildPath 'WindowsPowerShell\Modules'
    $modulePath = Join-Path -Path $modules -ChildPath 'SqlServerDsc'
    $probePath = Join-Path -Path $modules -ChildPath 'LcmProbe'
    if ((Test-Path -LiteralPath $modulePath) -or (Test-Path -LiteralPath $probePath))
    {
        throw 'The diagnostic requires a clean agent without SqlServerDsc or LcmProbe.'
    }

    $resources = [ordered] @{
        LcmProbe                      = "Name = 'Sample'"
        SqlAgentMail                  = "InstanceName = 'Test'`nProfileName = 'Profile'"
        SqlAuditSpecification         = "InstanceName = 'Test'`nName = 'Audit'"
        SqlDatabaseMailAccount        = "InstanceName = 'Test'`nAccountName = 'Account'"
        SqlDatabaseMailProfile        = "InstanceName = 'Test'`nProfileName = 'Profile'"
        SqlDatabaseMailProfileAccount = "InstanceName = 'Test'`nProfileName = 'Profile'`nAccountName = 'Account'"
        SqlServerUpdatePackageFile    = "DestinationPath = 'C:\Diagnostic.exe'`nKB = 'KB5042211'"
    }

    # Keep the resource metadata intact. Test() records the value received from
    # the LCM so a successful compilation alone cannot count as a successful test.
    $recordValue = @'
[System.IO.File]::WriteAllText('MARKER', $this._exist.ToString())
        return $true
'@
    $probe = @'
[DscResource()]
class LcmProbe
{
    [DscProperty(Key)]
    [System.String] $Name

    [DscProperty()]
    [System.Boolean] $_exist = $true

    [LcmProbe] Get() { return $this }
    [System.Boolean] Test() { RECORD_VALUE }
    [void] Set() { throw 'Set must not run in this diagnostic.' }
}
'@
    $marker = Join-Path -Path $root -ChildPath 'received.txt'
    $recordValue = $recordValue.Replace('MARKER', $marker)
    $probe = $probe.Replace('RECORD_VALUE', $recordValue).Replace('_exist', $PropertyName)
    $null = New-Item -Path $probePath -ItemType Directory
    Set-Content -LiteralPath "$probePath\LcmProbe.psm1" -Value $probe -Encoding UTF8
    New-ModuleManifest -Path "$probePath\LcmProbe.psd1" -RootModule 'LcmProbe.psm1' -ModuleVersion '1.0.0' -DscResourcesToExport 'LcmProbe'

    Copy-Item -LiteralPath "$root\builtModule\SqlServerDsc" -Destination $modulePath -Recurse
    $scriptPath = Join-Path -Path $modulePath -ChildPath '17.6.0\SqlServerDsc.psm1'
    $module = Get-Content -LiteralPath $scriptPath -Raw
    $original = 'return ([ResourceBase] $this).Test()'
    foreach ($resource in $resources.Keys)
    {
        if ($resource -eq 'LcmProbe')
        {
            continue
        }

        $start = $module.IndexOf("class $resource :")
        $end = $module.IndexOf("`n}", $start)
        $class = $module.Substring($start, $end - $start)
        if (-not $class.Contains($original) -or -not $class.Contains('$_exist = $true'))
        {
            throw "Unexpected class definition for $resource in build 14565."
        }

        $module = $module.Replace($class, $class.Replace($original, $recordValue).Replace('_exist', $PropertyName))
    }

    Set-Content -LiteralPath $scriptPath -Value $module -Encoding UTF8
    $configuration = @'
Configuration CheckProperty
{
    Import-DscResource -ModuleName MODULE_NAME -Name RESOURCE_NAME
    Node localhost
    {
        RESOURCE_NAME Sample
        {
            RESOURCE_KEYS
            ASSIGNMENT
        }
    }
}
'@
    $failures = 0
    Write-Information -MessageData "Windows $([System.Environment]::OSVersion.Version), PowerShell $($PSVersionTable.PSVersion), property $PropertyName" -InformationAction Continue
    foreach ($resource in $resources.Keys)
    {
        $moduleName = if ($resource -eq 'LcmProbe') { 'LcmProbe' } else { 'SqlServerDsc' }
        $definition = $configuration.Replace('MODULE_NAME', $moduleName).Replace('RESOURCE_NAME', $resource).Replace('RESOURCE_KEYS', $resources[$resource])
        foreach ($case in @('Omitted', 'True', 'False'))
        {
            $step = 'Compile'
            $id = "$resource $PropertyName $case"
            try
            {
                $assignment = if ($case -eq 'Omitted') { '' } else { '{0} = ${1}' -f $PropertyName, $case }
                $directory = Join-Path -Path $root -ChildPath "$resource-$case"
                $null = New-Item -Path $directory -ItemType Directory
                $configurationScript = Join-Path -Path $directory -ChildPath 'CheckProperty.ps1'
                Set-Content -LiteralPath $configurationScript -Value $definition.Replace('ASSIGNMENT', $assignment) -Encoding UTF8
                . $configurationScript
                $null = CheckProperty -OutputPath $directory -ErrorAction Stop
                $reference = Join-Path -Path $directory -ChildPath 'localhost.mof'
                $null = Get-Item -LiteralPath $reference

                $step = 'Test-DscConfiguration'
                [System.IO.File]::WriteAllText($marker, 'NotCalled')
                $result = Test-DscConfiguration -ReferenceConfiguration $reference -ErrorAction Stop
                $step = 'CheckValue'
                $received = [System.IO.File]::ReadAllText($marker)
                $expected = ($case -ne 'False').ToString()
                if (-not $result.InDesiredState -or $received -ne $expected)
                {
                    throw "Expected $expected and received $received."
                }

                Write-Information -MessageData "RESULT $id PASS Test() received $received" -InformationAction Continue
            }
            catch
            {
                $failures++
                Write-Information -MessageData "RESULT $id FAIL $step $($_.FullyQualifiedErrorId) $($_.Exception.Message)" -InformationAction Continue
            }
        }
    }

    if ($failures)
    {
        throw "$failures of 21 cases failed for $PropertyName. See the RESULT lines above."
    }
}

<#
    .SYNOPSIS
        Ensure the correct module stubs are loaded.

    .PARAMETER SQLVersion
        The major version of the SQL instance.

    .PARAMETER ModuleName
        The name of the module to load the stubs for. Default is 'SqlServer'.

    .OUTPUTS
        [System.String]

        The name of the module that was imported if the parameter PassThru was specified.
#>
function Import-SqlModuleStub
{
    [CmdletBinding(DefaultParameterSetName = 'Module')]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'Version')]
        [System.UInt32]
        $SQLVersion,

        [Parameter(ParameterSetName = 'Module')]
        [ValidateSet('SQLPS', 'SqlServer')]
        [System.String]
        $ModuleName = 'SqlServer',

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $PassThru
    )

    <#
        Translate the module names to their appropriate stub name.
        This must be the correct casing to work cross-platform.
    #>
    $modulesAndStubs = @{
        SQLPS     = 'SQLPSStub'
        SqlServer = 'SqlServerStub'
    }

    # Determine which module to ensure is loaded based on the parameters passed
    if ( $PsCmdlet.ParameterSetName -eq 'Version' )
    {
        if ( $SQLVersion -le 12 )
        {
            $ModuleName = 'SQLPS'
        }
        elseif ( $SQLVersion -ge 13 )
        {
            $ModuleName = 'SqlServer'
        }
    }

    # Get the stub name
    $stubModuleName = $modulesAndStubs.$ModuleName

    # Ensure none of the other stub modules are loaded
    [System.Array] $otherStubModules = $modulesAndStubs.Values | Where-Object -FilterScript {
        $_ -ne $stubModuleName
    }

    Get-Module -Name $otherStubModules -All | Remove-Module -Force

    # If the desired module is not loaded, load it now
    if ( -not ( Get-Module -Name $stubModuleName ) )
    {
        # Build the path to the module stub
        $moduleStubPath = Join-Path -Path ( Join-Path -Path ( Join-Path -Path ( Split-Path -Path $PSScriptRoot -Parent ) -ChildPath Unit ) -ChildPath Stubs ) -ChildPath "$($stubModuleName).psm1"

        Import-Module -Name $moduleStubPath -Force -Global -WarningAction 'SilentlyContinue'
    }

    if ($PassThru.IsPresent)
    {
        return $stubModuleName
    }
}

<#
    .SYNOPSIS
        Ensure the module stubs are unloaded.
#>
function Remove-SqlModuleStub
{
    [CmdletBinding()]
    param
    (
        [Parameter()]
        [ValidateSet('SQLPSStub', 'SqlServerStub')]
        [System.String[]]
        $Name = @(
            # Possible stub modules.
            'SQLPSStub'
            'SqlServerStub'
        )
    )

    Get-Module $Name -All | Remove-Module -Force
}

<#
    .SYNOPSIS
        Installs the PowerShell module 'LoopbackAdapter' from PowerShell Gallery
        and creates a new network loopback adapter.

    .PARAMETER AdapterName
        The name of the loopback adapter to create.
#>
function New-IntegrationLoopbackAdapter
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $AdapterName
    )

    $loopbackAdapterModuleName = 'LoopbackAdapter'

    # Ensure the loopback adapter module is downloaded
    if (-not (Get-Module -Name $loopbackAdapterModuleName -ListAvailable))
    {
        throw ('Missing module ''{0}''' -f $loopbackAdapterModuleName)
    }

    # Import the loopback adapter module
    Import-Module -Name $loopbackAdapterModuleName -Force

    $loopbackAdapterParameters = @{
        Name = $AdapterName
    }

    try
    {
        # Does the loopback adapter already exist?
        $null = Get-LoopbackAdapter @loopbackAdapterParameters
    }
    catch
    {
        # The loopback Adapter does not exist so create it
        $loopbackAdapterParameters['Force'] = $true
        $loopbackAdapterParameters['ErrorAction'] = 'Stop'

        $null = New-LoopbackAdapter @loopbackAdapterParameters
    } # try
} # function New-IntegrationLoopbackAdapter

<#
    .SYNOPSIS
        Removes a new network loopback adapter.

    .PARAMETER AdapterName
        The name of the loopback adapter to remove.
#>
function Remove-IntegrationLoopbackAdapter
{
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [String]
        $AdapterName
    )

    $loopbackAdapterParameters = @{
        Name = $AdapterName
    }

    try
    {
        # Does the loopback adapter exist?
        $null = Get-LoopbackAdapter @loopbackAdapterParameters
    }
    catch
    {
        # Loopback Adapter does not exist - do nothing
        return
    }

    if ($env:APPVEYOR)
    {
        # Running in AppVeyor so force silent uninstall of LoopbackAdapter
        $forceUninstall = $true
    }
    else
    {
        $forceUninstall = $false
    }

    $loopbackAdapterParameters['Force'] = $forceUninstall

    # Remove Loopback Adapter
    Remove-LoopbackAdapter @loopbackAdapterParameters
} # function Remove-IntegrationLoopbackAdapter

<#
    .SYNOPSIS
        Returns the IP network address from an IPv4 address and prefix length.

    .PARAMETER IpAddress
        The IP address to look up.

    .PARAMETER PrefixLength
        The prefix length of the network.
#>
function Get-NetIPAddressNetwork
{
    param
    (
        [Parameter(Mandatory = $true)]
        [IPAddress]
        $IPAddress,

        [Parameter(Mandatory = $true)]
        [System.UInt32]
        $PrefixLength
    )

    $cidrNotation = $PrefixLength

    # Create array to hold our output mask.
    $subnetMaskOctet = @()

    # For loop to run through each octet.
    for ($octetNumber = 0; $octetNumber -lt 4; $octetNumber++)
    {
        # If there are 8 or more bits left.
        if ($cidrNotation -gt 7)
        {
            # Add 255 to mask array, and subtract 8 bits.
            $subnetMaskOctet += [byte] 255
            $cidrNotation -= 8
        }
        else
        {
            <#
                Bits are less than 8, calculate octet bits and
                zero out the $cidrNotation variable.
            #>
            $subnetMaskOctet += [byte] 255 -shl (8 - $cidrNotation)
            $cidrNotation = 0
        }
    }

    # Convert the calculated octets to the subnet representation.
    $subnetMask = [IPAddress] ($subnetMaskOctet -join '.')

    $networkAddress = ([IPAddress]($IPAddress.Address -band $subnetMask.Address)).IPAddressToString

    $networkObject = [PSCustomObject] @{
        IPAddress      = $IPAddress
        PrefixLength   = $PrefixLength
        SubnetMask     = $subnetMask
        NetworkAddress = $networkAddress
    }

    return $networkObject
}

<#
    .SYNOPSIS
        This command will create a new self-signed certificate to be used to
        secure Sql Server connection.

    .OUTPUTS
        Returns the created certificate. Writes the path to the public
        certificate in the machine environment variable $env:sqlPrivateCertificatePath,
        and the certificate thumbprint in the machine environment variable
        $env:SqlCertificateThumbprint.
#>
function New-SQLSelfSignedCertificate
{
    [CmdletBinding()]
    param ()

    $sqlPublicCertificatePath = Join-Path -Path $env:temp -ChildPath 'SqlPublicKey.cer'
    $sqlPrivateCertificatePath = Join-Path -Path $env:temp -ChildPath 'SqlPrivateKey.cer'
    $sqlPrivateKeyPassword = ConvertTo-SecureString -String "1234" -Force -AsPlainText

    $certificateSubject = $env:COMPUTERNAME

    <#
        There are build workers still on Windows Server 2012 R2 so let's
        use the alternate method of New-SelfSignedCertificate.
    #>
    Import-Module -Name 'PSPKI'

    $newSelfSignedCertificateExParameters = @{
        Subject            = "CN=$certificateSubject"
        EKU                = 'Server Authentication'
        KeyUsage           = 'KeyEncipherment, DataEncipherment'
        <#
            Include 'localhost' so that connections to 'localhost\<instance>' pass
            the server certificate name validation, which is enforced by default
            by SQL Server 2025 (Microsoft.Data.SqlClient) when encryption is used.
        #>
        SAN                = @("dns:$certificateSubject", 'dns:localhost')
        FriendlyName       = 'Sql Encryption certificate'
        Path               = $sqlPrivateCertificatePath
        Password           = $sqlPrivateKeyPassword
        Exportable         = $true
        KeyLength          = 2048
        ProviderName       = 'Microsoft Enhanced Cryptographic Provider v1.0'
        AlgorithmName      = 'RSA'
        SignatureAlgorithm = 'SHA256'
    }

    $certificate = New-SelfSignedCertificateEx @newSelfSignedCertificateExParameters

    Write-Verbose -Message ('Created self-signed certificate ''{0}'' with thumbprint ''{1}''.' -f $certificate.Subject, $certificate.Thumbprint)

    # Update a machine and session environment variable with the path to the private certificate.
    [Environment]::SetEnvironmentVariable('SqlPrivateCertificatePath', $sqlPrivateCertificatePath, 'Machine')
    Write-Verbose -Message ('Machine environment variable SqlPrivateCertificatePath set to ''{0}''' -f [System.Environment]::GetEnvironmentVariable('SqlPrivateCertificatePath', 'Machine'))

    $env:SqlPrivateCertificatePath = $sqlPrivateCertificatePath
    Write-Verbose -Message ('Session environment variable $env:SqlPrivateCertificatePath set to ''{0}''' -f $env:SqlPrivateCertificatePath)

    # Update a machine and session environment variable with the thumbprint of the certificate.
    [Environment]::SetEnvironmentVariable('SqlCertificateThumbprint', $certificate.Thumbprint, 'Machine')
    Write-Verbose -Message ('Machine environment variable $env:SqlCertificateThumbprint set to ''{0}''' -f [System.Environment]::GetEnvironmentVariable('SqlCertificateThumbprint', 'Machine'))

    $env:SqlCertificateThumbprint = $certificate.Thumbprint
    Write-Verbose -Message ('Session environment variable $env:SqlCertificateThumbprint set to ''{0}''' -f $env:SqlCertificateThumbprint)

    # Import the created certificate into the Local Machine Trusted Root store
    try
    {
        Import-PfxCertificate -FilePath $sqlPrivateCertificatePath -Password $sqlPrivateKeyPassword -CertStoreLocation 'Cert:\LocalMachine\Root' -ErrorAction Stop | Out-Null
        Write-Verbose -Message ('Imported certificate into Cert:\\LocalMachine\\Root with thumbprint ''{0}''.' -f $certificate.Thumbprint)
    }
    catch
    {
        Write-Warning -Message ('Failed to import certificate into trusted root store: {0}' -f $_.Exception.Message)
    }

    return $certificate
}

<#
    .SYNOPSIS
        Returns $true if the environment variable CONFIGURATION is set to the value
        passed in the parameter Category.

    .PARAMETER Category
        One or more categories to check if they are set in $env:TEST_CONFIGURATION.
#>
function Test-ContinuousIntegrationTaskCategory
{
    [OutputType([System.Boolean])]
    [CmdletBinding()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Category
    )

    $result = $false

    if ($env:TEST_CONFIGURATION -in $Category)
    {
        $result = $true
    }

    return $result
}

<#
    .SYNOPSIS
        Used to test arguments passed to Start-SqlSetupProcess while inside and It-block.

        This function must be called inside a Mock, since it depends being run inside an It-block.

    .PARAMETER Argument
        A string containing all the arguments separated with space and each argument should start with '/'.
        Only the first string in the array is evaluated.

    .PARAMETER ExpectedArgument
        A hash table containing all the expected arguments.
#>
function Test-SetupArgument
{
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Argument,

        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $ExpectedArgument
    )

    $argumentHashTable = @{}

    # Break the argument string into a hash table
    ($Argument -split ' ?/') | ForEach-Object -Process {
        <#
            This regex must support different types of values, and no values:
            /ENU /ACTION="Install" /FEATURES=SQLENGINE /SQLSYSADMINACCOUNTS="COMPANY\sqladmin" "COMPANY\SQLAdmins" /FailoverClusterDisks="Backup; SysData; TempDbData; TempDbLogs; UserData; UserLogs"
        #>
        if ($_ -imatch '(\w+)(=([^\/]+)"?)?')
        {
            $key = $Matches[1]
            if ($key -in @('FailoverClusterDisks', 'FailoverClusterIPAddresses'))
            {
                $value = ($Matches[3] -replace '" "', '; ') -replace '"', ''
            }
            elseif ($key -in @('SkipRules'))
            {
                # Do no transformation.
                $value = $Matches[3]
            }
            else
            {
                $value = ($Matches[3] -replace '" "', ' ') -replace '"', ''
            }

            $argumentHashTable.Add($key, $value)
        }
    }

    $actualValues = $argumentHashTable.Clone()

    # Limit the output in the console when everything is fine.
    if ($actualValues.Count -ne $ExpectedArgument.Count)
    {
        Write-Warning -Message 'Verified the setup argument count (expected vs actual)'
        Write-Warning -Message ('Expected: {0}' -f ($ExpectedArgument.Keys -join ','))
        Write-Warning -Message ('Actual: {0}' -f ($actualValues.Keys -join ','))
    }

    # Start by checking whether we have the same number of parameters
    $actualValues.Count | Should -Be $ExpectedArgument.Count `
        -Because ('the expected arguments was: {0}' -f ($ExpectedArgument.Keys -join ','))

    Write-Verbose -Message 'Verified actual setup argument values against expected setup argument values'

    foreach ($argumentKey in $ExpectedArgument.Keys)
    {
        $argumentKeyName = $actualValues.GetEnumerator() |
            Where-Object -FilterScript {
                $_.Name -eq $argumentKey
            } | Select-Object -ExpandProperty 'Name'

        $argumentKeyName | Should -Be $argumentKey -Because 'the argument should have been included when setup.exe was called'

        $argumentValue = $actualValues.$argumentKey
        $argumentValue | Should -Be $ExpectedArgument.$argumentKey -Because 'the argument should have been set to the correct value when calling setup.exe'
    }
}

<#
    .SYNOPSIS
        Installs the requested SqlServer module version for CI.

    .DESCRIPTION
        Installs the requested version from PSGallery if it is missing.
        Verifies that PowerShell can find that version after installation.

    .PARAMETER Version
        Specifies the exact version of SqlServer to install.

    .EXAMPLE
        Install-SqlServerModuleForCI -Version '22.4.5.1' -ErrorAction 'Stop'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Install-SqlServerModuleForCI
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version
    )

    $moduleSpecification = @{
        ModuleName      = 'SqlServer'
        RequiredVersion = $Version
    }

    if (Get-Module -FullyQualifiedName $moduleSpecification -ListAvailable)
    {
        return
    }

    $installParameters = @{
        Name            = 'SqlServer'
        Version         = $Version
        Scope           = 'AllUsers'
        Repository      = 'PSGallery'
        TrustRepository = $true
        Confirm         = $false
        ErrorAction     = 'Stop'
    }

    Install-PSResource @installParameters

    if (-not (Get-Module -FullyQualifiedName $moduleSpecification -ListAvailable))
    {
        throw "SqlServer $Version is unavailable after installation."
    }
}

<#
    .SYNOPSIS
        Remove installed module.

    .PARAMETER Name
        Specifies an array of module names to remove. Defaults to 'SqlServer' and
        'SQLPS'.

    .NOTES
        Removes any existing versions of the SqlServer and SQLPS module.
        Importing module SqlServerDsc will import the module SqlServer or SQLPS.
        If SqlServer is imported it will render it locked and it is not possible
        to switch to another version. Also, regardless of SqlServer or SQLPS it
        could load the wrong assembly versions which will break SqlServerDsc if,
        for example, SqlServer is switch to another version.
#>
function Remove-PowerShellModuleFromCI
{
    param
    (
        [Parameter()]
        [System.String[]]
        $Name = @('SqlServer', 'SQLPS')
    )

    Write-Information -MessageData 'Checking if any path in $env:PSModulePath contain a module that are not suppose to be present.' -InformationAction 'Continue'

    $sqlServerModule = Get-Module -Name $Name -ListAvailable

    if ($sqlServerModule)
    {
        $existingModulesString = $sqlServerModule |
            Select-Object -Property @(
                'Name',
                'Version',
                @{
                    Name = 'Prerelease'
                    Expression = { $_.PrivateData.PSData.Prerelease }
                },
                'Path'
            ) |
            Out-String

        Write-Information -MessageData ('Existing modules: {0}' -f $existingModulesString) -InformationAction 'Continue'

        Write-Information -MessageData 'Removing the found modules.' -InformationAction 'Continue'

        # Remove versions, removes each file to detect if any file cannot be removed (e.g. locked assembly).
        $sqlServerModule |
            ForEach-Object -Process {
                Write-Information -MessageData ('Removing module version: {0}' -f $_.ModuleBase) -InformationAction 'Continue'

                $_.ModuleBase |
                    Remove-Item -Recurse -Force -ErrorAction 'Stop'
            }

        # Remove the module folder that is left by previous call.
        $sqlServerModule |
            ForEach-Object -Process {
                $parentFolder = Split-Path -Path $_.ModuleBase

                # Only remove if the path exist and does not end with '/Modules'.
                if ($parentFolder -notmatch 'modules$' -and (Test-Path -Path $parentFolder))
                {
                    Write-Information -MessageData ('Removing module folder: {0}' -f $parentFolder) -InformationAction 'Continue'

                    $parentFolder |
                        Remove-Item -Recurse -Force -ErrorAction 'Stop'
                }
            }
    }
    else
    {
        Write-Information -MessageData 'No existing SqlServer or SQLPS modules, nothing to remove.' -InformationAction 'Continue'
    }
}

<#
    .SYNOPSIS
        Creates a minimal builds workbook for package tests.

    .DESCRIPTION
        Writes XML worksheets with synthetic releases in the Microsoft
        workbook format. The file is for the offline tests.

    .PARAMETER Path
        Specifies the path to the test workbook.

    .EXAMPLE
        New-MockSqlServerBuildReference -Path '/tmp/builds.xlsx'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function New-MockSqlServerBuildReference
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path
    )

    Add-Type -AssemblyName 'System.IO.Compression' -ErrorAction 'Stop'
    $parts = @{
        'xl/workbook.xml' = @'
<workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets><sheet name="2022" sheetId="1" r:id="rId1"/></sheets>
</workbook>
'@
        'xl/_rels/workbook.xml.rels' = @'
<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>
'@
        'xl/sharedStrings.xml' = @'
<sst>
  <si><t>Build Number</t></si>
  <si><t>KB Number</t></si>
  <si><t>KB URL</t></si>
  <si><t>Servicing Model</t></si>
  <si><t>Cumulative Update</t></si>
  <si><t>Cumulative Update with GDR</t></si>
  <si><t>https://support.microsoft.com/help/5010001</t></si>
  <si><t>https://support.microsoft.com/help/5010002</t></si>
</sst>
'@
        'xl/worksheets/sheet1.xml' = @'
<worksheet>
  <sheetData>
    <row r="1">
      <c r="A1" t="s"><v>0</v></c>
      <c r="B1" t="s"><v>1</v></c>
      <c r="C1" t="s"><v>2</v></c>
      <c r="D1" t="s"><v>3</v></c>
    </row>
    <row r="2">
      <c r="A2"><v>16.0.4100.1</v></c>
      <c r="B2"><v>5010001</v></c>
      <c r="C2" t="s"><v>6</v></c>
      <c r="D2" t="s"><v>4</v></c>
    </row>
    <row r="3">
      <c r="A3"><v>16.0.4100.2</v></c>
      <c r="B3"><v>5010002</v></c>
      <c r="C3" t="s"><v>7</v></c>
      <c r="D3" t="s"><v>5</v></c>
    </row>
  </sheetData>
</worksheet>
'@
    }

    $stream = [System.IO.File]::Open($Path, 'CreateNew', 'ReadWrite')
    try
    {
        $archive = [System.IO.Compression.ZipArchive]::new($stream, 'Create', $true)
        try
        {
            foreach ($part in $parts.GetEnumerator())
            {
                $entry = $archive.CreateEntry($part.Key)
                $writer = [System.IO.StreamWriter]::new($entry.Open())
                try
                {
                    $writer.Write($part.Value)
                }
                finally
                {
                    $writer.Dispose()
                }
            }
        }
        finally
        {
            $archive.Dispose()
        }
    }
    finally
    {
        $stream.Dispose()
    }
}

<#
    .SYNOPSIS
        Creates a synthetic PE file for update package tests.

    .DESCRIPTION
        Writes a PE header and one version resource to a temporary file.
        The file contains no machine code or valid signature.

    .PARAMETER Path
        Specifies the path to the test file.

    .PARAMETER Version
        Specifies the version reported by the fixture.

    .PARAMETER KB
        Specifies the KB number reported by the fixture.

    .PARAMETER BuildLabel
        Specifies the servicing label in the setup stub's FileVersion field.

    .EXAMPLE
        New-MockSqlServerUpdateExecutable -Path '/tmp/test.exe' -Version '16.0.4003.1' -KB '5022375' -BuildLabel 'qfe-cu1'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function New-MockSqlServerUpdateExecutable
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [System.Version]
        $Version,

        [Parameter(Mandatory = $true)]
        [System.String]
        $KB,

        [Parameter(Mandatory = $true)]
        [System.String]
        $BuildLabel
    )

    $bytes = [System.Byte[]]::new(2048)
    $stream = [System.IO.MemoryStream]::new($bytes)
    $writer = [System.IO.BinaryWriter]::new($stream)
    try
    {
        $writer.Write([System.UInt16] 0x5A4D)
        $stream.Position = 0x3C
        $writer.Write([System.UInt32] 0x80)
        $stream.Position = 0x80
        $writer.Write([System.UInt32] 0x4550)
        $stream.Position = 0x86
        $writer.Write([System.UInt16] 1)
        $stream.Position = 0x94
        $writer.Write([System.UInt16] 224)
        $stream.Position = 0x98
        $writer.Write([System.UInt16] 0x10B)
        $stream.Position = 0x108
        $writer.Write([System.UInt32] 0x1000)
        $writer.Write([System.UInt32] 0x600)

        # Map the resource section's virtual address to its file offset.
        $stream.Position = 0x184
        $writer.Write([System.UInt32] 0x1000)
        $writer.Write([System.UInt32] 0x600)
        $writer.Write([System.UInt32] 0x200)

        # Resource tree with one version resource and one language entry.
        $stream.Position = 0x20E
        $writer.Write([System.UInt16] 1)
        $writer.Write([System.UInt32] 16)
        $writer.Write([System.UInt32] 2147483680)
        $stream.Position = 0x22E
        $writer.Write([System.UInt16] 1)
        $writer.Write([System.UInt32] 1)
        $writer.Write([System.UInt32] 2147483712)
        $stream.Position = 0x24E
        $writer.Write([System.UInt16] 1)
        $writer.Write([System.UInt32] 1033)
        $writer.Write([System.UInt32] 0x60)

        $buildStamp = '2022.0160.{0}.{1:00} ((sql2022_rtm_{2}).230101-0000)' -f
            $Version.Build, $Version.Revision, $BuildLabel
        $fields = @(
            'InternalName'
            'boxstub_sql'
            'Package Type'
            'hotfix'
            'Applies to'
            'SQL Server 2022'
            'Package Version'
            $Version.ToString()
            'KB Article Number'
            $KB
            'Baseline'
            '16.0.1000.6'
            'CPU'
            'amd64'
            'FileVersion'
            $buildStamp
        )

        $resource = [System.Text.Encoding]::Unicode.GetBytes(($fields -join [char] 0) + [char] 0)
        $stream.Position = 0x260
        $writer.Write([System.UInt32] 0x1100)
        $writer.Write([System.UInt32] $resource.Length)
        $stream.Position = 0x300
        $writer.Write($resource)
        [System.IO.File]::WriteAllBytes($Path, $bytes)
    }
    finally
    {
        $writer.Dispose()
    }
}

<#
    .SYNOPSIS
        Gets an exact SQL Server 2022 update for a servicing integration test.

    .DESCRIPTION
        Saves the approved build by KB to the fixture directory for the CI job.
        Validates a cached file before returning it. Test cases can then copy
        the file to the approved directory to control when it is available.

    .PARAMETER KB
        The Knowledge Base identifier for the fixture.

    .EXAMPLE
        Save-MockSqlServerUpdatePackage -KB KB5022375 -ErrorAction 'Stop'

    .INPUTS
        None.

    .OUTPUTS
        `System.IO.FileInfo`

        The validated executable.
#>
function Save-MockSqlServerUpdatePackage
{
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('KB5022375', 'KB5038325', 'KB5042578', 'KB5042211')]
        [System.String]
        $KB
    )

    $fixtureDirectory = $env:SQLSERVICING_FIXTURE_PATH

    if ([System.String]::IsNullOrWhiteSpace($fixtureDirectory))
    {
        $message = 'Set SQLSERVICING_FIXTURE_PATH to the servicing integration fixture directory.'
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'MissingFixtureDirectory',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $KB
        ))
    }

    $expectedBuilds = @{
        KB5022375 = [System.Version] '16.0.4003.1'
        KB5038325 = [System.Version] '16.0.4135.4'
        KB5042578 = [System.Version] '16.0.4140.3'
        KB5042211 = [System.Version] '16.0.1125.1'
    }

    $filePath = Join-Path -Path $fixtureDirectory -ChildPath "SQLServer2022-$KB-x64.exe"

    if (-not (Test-Path -LiteralPath $filePath -PathType 'Leaf' -ErrorAction 'Stop'))
    {
        $null = Save-SqlDscServerUpdatePackage -KB $KB -DestinationPath $filePath -Force -ErrorAction 'Stop'
    }

    $expectedBuild = $expectedBuilds[$KB]
    $verified = Test-SqlDscServerUpdatePackage -FilePath $filePath -KB $KB -Version $expectedBuild -ErrorAction 'Stop'

    if (-not $verified)
    {
        $message = "Fixture $KB is invalid or does not contain SQL Server build $expectedBuild."
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'InvalidUpdatePackage',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $filePath
        ))
    }

    Get-Item -LiteralPath $filePath -ErrorAction 'Stop'
}

<#
    .SYNOPSIS
        Checks the observed build and reboot requirement in a servicing test.

    .DESCRIPTION
        Records the outcome reported by the installer, when available. Checks
        the bundled pending restart command and queries the running instance
        for the expected build, servicing branch and Knowledge Base identifier.
        Stops the test if a restart or an unexpected build blocks further work.

    .PARAMETER ExpectedVersion
        The expected four-part Database Engine version.

    .PARAMETER ExpectedKB
        The expected Knowledge Base identifier. Omit for an RTM build.

    .PARAMETER ExpectedBranch
        The expected servicing branch.

    .PARAMETER Result
        The result returned by an update installation command, when available.

    .PARAMETER RemainingCoverage
        Scenarios that cannot proceed if Windows needs a restart.

    .EXAMPLE
        Assert-MockSqlServerUpdate -ExpectedVersion 16.0.1000.6 -ExpectedBranch Rtm -ErrorAction 'Stop'

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Assert-MockSqlServerUpdate
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Version]
        $ExpectedVersion,

        [Parameter()]
        [System.String]
        $ExpectedKB,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Rtm', 'Gdr', 'CumulativeUpdate')]
        [System.String]
        $ExpectedBranch,

        [Parameter()]
        [System.Management.Automation.PSObject]
        $Result,

        [Parameter()]
        [System.String]
        $RemainingCoverage = 'Verification of the running build and the remaining tests in this job'
    )

    $sqlServerDsc = Get-Module -Name 'SqlServerDsc'

    if (-not $sqlServerDsc)
    {
        $message = 'Import the built SqlServerDsc module before checking SQL Server servicing.'
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'SqlServerDscNotLoaded',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, 'SqlServerDsc'
        ))
    }

    if ($null -ne $Result)
    {
        $outcome = $Result | Select-Object -Property InstanceName, PreviousVersion, TargetVersion, InstalledVersion, Status,
            ExitCode, RebootRequired, LogPath
        Write-Information -MessageData ($outcome | ConvertTo-Json -Compress) -InformationAction 'Continue'
    }

    $pendingRestart = & $sqlServerDsc { Test-PendingRestart -ErrorAction 'Stop' }

    if ($pendingRestart -or ($null -ne $Result -and $Result.RebootRequired))
    {
        $message = "Windows requires a reboot. Outstanding coverage in this job includes $RemainingCoverage."
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'RestartRequired',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $env:SQLSERVICING_INSTANCE
        ))
    }

    $assertParameters = @{
        InstanceName            = $env:SQLSERVICING_INSTANCE
        ExpectedVersion         = $ExpectedVersion
        ExpectedServicingBranch = $ExpectedBranch
    }

    if ($ExpectedKB)
    {
        $assertParameters.ExpectedKB = $ExpectedKB
    }

    Assert-SqlDscDatabaseEngineBuild @assertParameters -ErrorAction 'Stop'

    $servicing = "$ExpectedBranch $ExpectedKB".TrimEnd()
    Write-Information -MessageData "Verified SQL Server build $ExpectedVersion ($servicing). Windows does not require a reboot." -InformationAction 'Continue'
}

<#
    .SYNOPSIS
        Runs a DSC v3 resource export and captures its result.

    .DESCRIPTION
        Separates standard output from diagnostics and identifies the Incomplete
        GET error from PowerShell/DSC #1954. Restores the previous native exit code.

    .PARAMETER ResourceName
        The qualified name of the adapted DSC resource.

    .PARAMETER Filter
        The optional filter to pass to DSC on standard input.

    .EXAMPLE
        $export = Invoke-MockDscResourceExport -ResourceName 'SqlServerDsc/SqlServerUpdatePackageFile'

    .EXAMPLE
        $export = Invoke-MockDscResourceExport -ResourceName 'SqlServerDsc/SqlServerUpdate' -Filter @{ InstanceName = 'DSC_NOT_PRESENT' }

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns ExitCode, StandardOutput and IsIncompleteGet.
#>
function Invoke-MockDscResourceExport
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $ResourceName,

        [Parameter()]
        [System.Collections.Hashtable]
        $Filter
    )

    $resourceParameters = @('--resource', $ResourceName, '--output-format', 'json')
    $previousNativeExitCode = $global:LASTEXITCODE
    $PSNativeCommandUseErrorActionPreference = $false

    try
    {
        if ($PSBoundParameters.ContainsKey('Filter'))
        {
            $filterJson = $Filter | ConvertTo-Json -Compress -ErrorAction 'Stop'
            $output = $filterJson | dsc resource export @resourceParameters --file - 2>&1
        }
        else
        {
            $output = dsc resource export @resourceParameters 2>&1
        }

        $exitCode = $LASTEXITCODE
    }
    finally
    {
        $global:LASTEXITCODE = $previousNativeExitCode
    }

    $diagnostics = $output | Where-Object -FilterScript { $_ -is [System.Management.Automation.ErrorRecord] }
    $standardOutput = $output | Where-Object -FilterScript { $_ -is [System.String] }

    return [PSCustomObject] @{
        ExitCode        = $exitCode
        StandardOutput  = $standardOutput -join [System.Environment]::NewLine
        IsIncompleteGet = $exitCode -eq 2 -and $diagnostics -match 'Incomplete GET for resource'
    }
}

<#
    .SYNOPSIS
        Removes pre-installed SQL Server components from a Windows CI agent.

    .DESCRIPTION
        Azure Pipelines runs this helper before the PrepareImage tests.
        It removes components that can block SQL Server Sysprep.

    .EXAMPLE
        Remove-CISqlServerFromImage -Verbose

    .INPUTS
        None.

    .OUTPUTS
        None.
#>
function Remove-CISqlServerFromImage
{
    [CmdletBinding()]
    [OutputType()]
    param ()

    $ErrorActionPreference = 'Stop'

    if ($env:TF_BUILD -ne 'True' -or [System.Environment]::OSVersion.Platform -ne 'Win32NT')
    {
        $message = 'Remove pre-installed SQL Server components only on a Windows Azure Pipelines agent.'
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'WindowsCIAgentRequired',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $env:COMPUTERNAME
        ))
    }

    Write-Information -MessageData 'Starting removal of pre-installed SQL Server components from CI image...' -InformationAction 'Continue'

    # Registry paths to check for installed products
    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )

    Write-Verbose -Message 'Scanning registry for SQL Server products...'

    $allProducts = Get-ItemProperty -Path $uninstallKeys -ErrorAction 'SilentlyContinue'

    # Define patterns to match SQL Server related products
    $sqlServerPatterns = @(
        '*SQL Server*LocalDB*',
        '*SQL Server*Client*',
        '*SQL Server*Shared*',
        '*SQL Server*Browser*',
        '*SQL Server*Management*',
        '*SQL Server*Tools*',
        '*SQL Server*Native*Client*',
        '*SQL Server*ODBC*',
        '*SQL Server*OLE*DB*',
        '*SQL Server*T-SQL*',
        '*SQL Server*Command*Line*Utilities*',
        '*SQL Server*Data*Tier*',
        '*Microsoft*ODBC*Driver*SQL*Server*',
        '*Microsoft*OLE*DB*Driver*SQL*Server*'
    )

    # Find all SQL Server related products
    $sqlServerProducts = $allProducts | Where-Object {
        $displayName = $_.DisplayName

        if (-not $displayName)
        {
            return $false
        }

        foreach ($pattern in $sqlServerPatterns)
        {
            if ($displayName -like $pattern)
            {
                return $true
            }
        }

        return $false
    }

    if (-not $sqlServerProducts)
    {
        Write-Information -MessageData 'No pre-installed SQL Server components found on this CI image.' -InformationAction 'Continue'

        return
    }

    Write-Information -MessageData ('Found {0} SQL Server related product(s) to remove:' -f $sqlServerProducts.Count) -InformationAction 'Continue'

    foreach ($product in $sqlServerProducts)
    {
        Write-Information -MessageData ('  - {0} (Version: {1})' -f $product.DisplayName, $product.DisplayVersion) -InformationAction 'Continue'
    }

    Write-Information -MessageData '' -InformationAction 'Continue'

    $removedCount = 0
    $failedCount = 0
    $skippedCount = 0

    foreach ($product in $sqlServerProducts)
    {
        $productName = $product.DisplayName
        $productCode = $product.PSChildName
        $uninstallString = $product.UninstallString

        Write-Verbose -Message ('Processing: {0}' -f $productName)

        # Skip if no uninstall information is available
        if (-not $productCode -and -not $uninstallString)
        {
            Write-Warning -Message ('Skipping {0}: No uninstall information found.' -f $productName)
            $skippedCount++

            continue
        }

        try
        {
            Write-Information -MessageData ('Uninstalling: {0}...' -f $productName) -InformationAction 'Continue'

            # Determine uninstall method based on product code format
            if ($productCode -match '^\{[A-F0-9\-]+\}$')
            {
                # MSI product - use msiexec
                $uninstallArgs = @(
                    '/x'
                    $productCode
                    '/qn'
                    '/norestart'
                    '/L*v'
                    (Join-Path -Path $env:TEMP -ChildPath ('SqlServerUninstall_{0}.log' -f $productCode))
                )

                Write-Verbose -Message ('Using msiexec to uninstall product code: {0}' -f $productCode)

                $previousErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Continue'

                $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $uninstallArgs -Wait -PassThru -NoNewWindow

                $ErrorActionPreference = $previousErrorActionPreference

                if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010)
                {
                    Write-Information -MessageData ('Successfully uninstalled: {0}' -f $productName) -InformationAction 'Continue'
                    $removedCount++
                }
                else
                {
                    Write-Warning -Message ('Failed to uninstall {0}. Exit code: {1}' -f $productName, $process.ExitCode)
                    $failedCount++
                }
            }
            elseif ($uninstallString)
            {
                # Custom uninstaller
                Write-Verbose -Message ('Using custom uninstaller: {0}' -f $uninstallString)

                # Parse uninstall string to separate executable and arguments
                if ($uninstallString -match '^"([^"]+)"(.*)$')
                {
                    $executable = $Matches[1]
                    $arguments = $Matches[2].Trim()
                }
                else
                {
                    $executable = $uninstallString
                    $arguments = ''
                }

                # Add silent flags if not already present
                if ($arguments -notmatch '/quiet|/silent|/s\b|/qn')
                {
                    $arguments += ' /quiet /norestart'
                }

                Write-Verbose -Message ('Executable: {0}' -f $executable)
                Write-Verbose -Message ('Arguments: {0}' -f $arguments)

                if (Test-Path -Path $executable)
                {
                    $previousErrorActionPreference = $ErrorActionPreference
                    $ErrorActionPreference = 'Continue'

                    $process = Start-Process -FilePath $executable -ArgumentList $arguments -Wait -PassThru -NoNewWindow

                    $ErrorActionPreference = $previousErrorActionPreference

                    if ($process.ExitCode -eq 0 -or $process.ExitCode -eq 3010)
                    {
                        Write-Information -MessageData ('Successfully uninstalled: {0}' -f $productName) -InformationAction 'Continue'
                        $removedCount++
                    }
                    else
                    {
                        Write-Warning -Message ('Failed to uninstall {0}. Exit code: {1}' -f $productName, $process.ExitCode)
                        $failedCount++
                    }
                }
                else
                {
                    Write-Warning -Message ('Uninstaller not found: {0}' -f $executable)
                    $failedCount++
                }
            }
            else
            {
                Write-Warning -Message ('Skipping {0}: Unable to determine uninstall method.' -f $productName)
                $skippedCount++
            }
        }
        catch
        {
            Write-Warning -Message ('Error uninstalling {0}: {1}' -f $productName, $_.Exception.Message)
            $failedCount++
        }
    }

    Write-Information -MessageData '' -InformationAction 'Continue'
    Write-Information -MessageData 'SQL Server component removal summary:' -InformationAction 'Continue'
    Write-Information -MessageData ('  - Successfully removed: {0}' -f $removedCount) -InformationAction 'Continue'
    Write-Information -MessageData ('  - Failed to remove: {0}' -f $failedCount) -InformationAction 'Continue'
    Write-Information -MessageData ('  - Skipped: {0}' -f $skippedCount) -InformationAction 'Continue'

    if ($failedCount -gt 0)
    {
        Write-Warning -Message 'Some SQL Server components could not be removed. This may cause issues with PrepareImage operations.'
    }
    elseif ($removedCount -gt 0)
    {
        Write-Information -MessageData 'All SQL Server components were successfully removed.' -InformationAction 'Continue'
        Write-Information -MessageData 'A system restart may be required for changes to take full effect.' -InformationAction 'Continue'
    }
}

<#
    .SYNOPSIS
        Runs one isolated SQL Server servicing suite in Windows CI.

    .DESCRIPTION
        Provisions a fresh SQL Server 2022 RTM instance and runs each selected
        Pester file in sequence. Stops before the next file if the current file
        fails, the expected build cannot be verified or Windows requires a reboot.

    .PARAMETER Suite
        Selects a command, LCM or DSC v3 suite and its servicing branch.

    .PARAMETER ListTests
        Lists the selected integration test files without executing them.

    .EXAMPLE
        Invoke-CISqlServerServicing -Suite CommandsCu

    .EXAMPLE
        Invoke-CISqlServerServicing -Suite LcmGdr -ListTests

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Test file paths when ListTests is supplied.
#>
function Invoke-CISqlServerServicing
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('CommandsCu', 'CommandsGdr', 'LcmGdr', 'DscV3Gdr')]
        [System.String]
        $Suite,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $ListTests
    )

    $ErrorActionPreference = 'Stop'

    $rtm = @{
        ExpectedVersion = [System.Version] '16.0.1000.6'
        ExpectedBranch  = 'Rtm'
    }

    $cu1 = @{
        ExpectedVersion = [System.Version] '16.0.4003.1'
        ExpectedKB      = 'KB5022375'
        ExpectedBranch  = 'CumulativeUpdate'
    }

    $cu14Security = @{
        ExpectedVersion = [System.Version] '16.0.4140.3'
        ExpectedKB      = 'KB5042578'
        ExpectedBranch  = 'CumulativeUpdate'
    }

    $gdr = @{
        ExpectedVersion = [System.Version] '16.0.1125.1'
        ExpectedKB      = 'KB5042211'
        ExpectedBranch  = 'Gdr'
    }

    $tests = @(switch ($Suite)
        {
            'CommandsCu'
            {
                # Inspect and stage media before changing the instance.
                'Commands/Get-SqlDscDatabaseEngineBuild'
                'Commands/Assert-SqlDscDatabaseEngineBuild'
                'Commands/Save-SqlDscServerUpdatePackage'
                'Commands/Find-SqlDscServerUpdatePackage'
                'Commands/Get-SqlDscServerUpdatePackage'
                'Commands/Test-SqlDscServerUpdatePackage'
                'Commands/Remove-SqlDscServerUpdatePackageFile'
                'Commands/Install-SqlDscServerUpdatePackage'
                'Commands/Test-SqlDscServerUpdate'
                'Commands/Update-SqlDscServerPatchLevel'
            }

            'CommandsGdr'
            {
                'Commands/Get-SqlDscDatabaseEngineBuild'
                'Commands/Assert-SqlDscDatabaseEngineBuild'
                'Commands/Update-SqlDscServerPatchLevel'
            }

            'LcmGdr'
            {
                'Resources/DSC_SqlServerUpdatePackageFile'
                'Resources/DSC_SqlServerUpdate'
            }

            'DscV3Gdr'
            {
                'Resources/DSCv3_SqlServerUpdatePackageFile'
                'Resources/DSCv3_SqlServerUpdate'
            }
        })

    if ($ListTests)
    {
        return $tests | ForEach-Object -Process { "tests/Integration/$_.Integration.Tests.ps1" }
    }

    if ($env:TF_BUILD -ne 'True' -or ($PSVersionTable.PSEdition -ne 'Desktop' -and -not $IsWindows))
    {
        $message = 'Run servicing integration tests only on an isolated Windows Azure Pipelines agent.'
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'IsolatedWindowsAgentRequired',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $Suite
        ))
    }

    $env:TEST_CONFIGURATION = 'Integration_SQL2022'
    $env:SQLSERVICING_SUITE = $Suite
    $env:SQLSERVICING_SCENARIO = if ($Suite -eq 'CommandsCu')
    {
        'Cu'
    }
    else
    {
        'Gdr'
    }

    $env:SQLSERVICING_INSTANCE = 'DSCSQLTEST'
    $jobDirectory = Join-Path -Path $env:AGENT_TEMPDIRECTORY -ChildPath ('SqlServicing_{0}' -f [System.Guid]::NewGuid().ToString('N'))
    $env:SQLSERVICING_FIXTURE_PATH = Join-Path -Path $jobDirectory -ChildPath 'Fixtures'
    $env:SQLSERVICING_APPROVED_PATH = Join-Path -Path $jobDirectory -ChildPath 'Approved'
    $null = New-Item -Path $env:SQLSERVICING_FIXTURE_PATH, $env:SQLSERVICING_APPROVED_PATH -ItemType 'Directory' -Force

    ./build.ps1 -Tasks noop
    Import-Module -Name "$PSScriptRoot/IntegrationMediaReadiness.psm1" -ErrorAction 'Stop'
    Remove-PowerShellModuleFromCI -Name @('SqlServer', 'SQLPS')
    Install-SqlServerModuleForCI -Version '22.2.0' -ErrorAction 'Stop'
    Import-Module -Name 'SqlServerDsc' -Global -ErrorAction 'Stop'
    Import-SqlDscPreferredModule -ErrorAction 'Stop'
    Import-Module -Name 'Pester' -Global -MinimumVersion '6.2.0' -ErrorAction 'Stop'

    $sqlServerDsc = Get-Module -Name 'SqlServerDsc'

    if (& $sqlServerDsc { Test-PendingRestart -ErrorAction 'Stop' })
    {
        $message = "Windows requires a reboot before RTM Setup. All $Suite scenarios remain unverified."
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($message), 'RestartBeforeSetup',
            [System.Management.Automation.ErrorCategory]::InvalidOperation, $Suite
        ))
    }

    $isoUrl = 'https://download.microsoft.com/download/3/8/d/38de7036-2433-4207-8eae-06e247e17b25/SQLServer2022-x64-ENU-Dev.iso'
    $media = Save-SqlDscSqlServerMediaFile -Url $isoUrl -DestinationPath $jobDirectory -Force -Quiet -ErrorAction 'Stop'
    $mountedImage = Mount-DiskImage -ImagePath $media.FullName -ErrorAction 'Stop'

    try
    {
        $volume = Wait-SqlIntegrationMediaVolume -DiskImage $mountedImage
        $currentIdentity = [System.Security.Principal.WindowsIdentity]::GetCurrent()

        try
        {
            $agentAccount = $currentIdentity.Name
        }
        finally
        {
            $currentIdentity.Dispose()
        }

        # LCM uses Local System. Command and DSC v3 tests use the agent identity.
        $installParameters = @{
            Install              = $true
            AcceptLicensingTerms = $true
            InstanceName         = $env:SQLSERVICING_INSTANCE
            Features             = @('SQLENGINE')
            SqlSysAdminAccounts  = @($agentAccount, 'NT AUTHORITY\SYSTEM')
            UpdateEnabled        = $false
            MediaPath            = $volume.DrivePath
            Force                = $true
            ErrorAction          = 'Stop'
        }

        $null = Install-SqlDscServer @installParameters
    }
    finally
    {
        $null = Dismount-DiskImage -ImagePath $media.FullName -ErrorAction 'Stop'
        Remove-Item -LiteralPath $media.FullName -Force -ErrorAction 'Stop'
    }

    # Exclude the initial RTM installation from the update diagnostics.
    Write-Information -MessageData ("##vso[task.setvariable variable=ServicingStartTicks]{0}" -f [System.DateTime]::UtcNow.Ticks) -InformationAction 'Continue'

    $currentState = $rtm
    $endStateByTest = @{
        'Commands/Install-SqlDscServerUpdatePackage' = $cu1
        'Commands/Update-SqlDscServerPatchLevel'     = if ($Suite -eq 'CommandsCu')
        {
            $cu14Security
        }
        else
        {
            $gdr
        }
        'Resources/DSC_SqlServerUpdate'             = $gdr
        'Resources/DSCv3_SqlServerUpdate'           = $gdr
    }

    $resultDirectory = New-Item -Path 'output/testResults' -ItemType 'Directory' -Force

    for ($index = 0; $index -lt $tests.Count; $index++)
    {
        $test = $tests[$index]
        $outstanding = $tests[$index..($tests.Count - 1)] -join ', '
        Assert-MockSqlServerUpdate @currentState -RemainingCoverage $outstanding -ErrorAction 'Stop'

        $testPath = "tests/Integration/$test.Integration.Tests.ps1"
        $testName = Split-Path -Path $test -Leaf
        $testResultPath = Join-Path -Path $resultDirectory.FullName -ChildPath "NUnit_$testName.xml"
        $configuration = New-PesterConfiguration -Hashtable @{
            Run = @{
                Path     = @($testPath)
                PassThru = $true
            }
            Filter = @{
                Tag = @($env:TEST_CONFIGURATION)
            }
            Output = @{
                Verbosity = 'Detailed'
            }
            Should = @{
                DisableV5 = $true
            }
            TestResult = @{
                Enabled      = $true
                OutputFormat = 'NUnitXml'
                OutputPath   = $testResultPath
            }
        }

        $testRun = Invoke-Pester -Configuration $configuration

        if ($testRun.Result -ne 'Passed' -or $testRun.PassedCount -eq 0)
        {
            $message = "The selected tests in '$testPath' did not complete successfully. This job could not verify $outstanding."
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new($message), 'ServicingTestsFailed',
                [System.Management.Automation.ErrorCategory]::InvalidOperation, $testPath
            ))
        }

        if ($endStateByTest.ContainsKey($test))
        {
            $currentState = $endStateByTest[$test]
        }

        Assert-MockSqlServerUpdate @currentState -RemainingCoverage $outstanding -ErrorAction 'Stop'
    }
}

<#
    .SYNOPSIS
        Saves the SQL Server Setup logs for a failed servicing job.

    .DESCRIPTION
        Copies summary and detail logs written since the RTM installation.
        Preserves the Setup directory structure and masks lines that contain
        password or product key settings.

    .PARAMETER LogRoot
        Specifies the SQL Server Setup bootstrap log directory.

    .PARAMETER Destination
        Specifies the staging directory for the pipeline artifact.

    .PARAMETER Since
        Specifies the start of the update tests.

    .EXAMPLE
        Save-CISqlServerSetupLog -LogRoot $logRoot -Destination $stagingDirectory -Since $startTime

    .INPUTS
        None.

    .OUTPUTS
        `System.Boolean`

        Returns true if the function saved at least one log.
#>
function Save-CISqlServerSetupLog
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $LogRoot,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Destination,

        [Parameter(Mandatory = $true)]
        [System.DateTime]
        $Since
    )

    if (-not (Test-Path -LiteralPath $LogRoot -PathType 'Container'))
    {
        return $false
    }

    $rootPath = (Get-Item -LiteralPath $LogRoot -ErrorAction 'Stop').FullName.TrimEnd([System.IO.Path]::DirectorySeparatorChar)
    $hasLogs = $false
    $logs = Get-ChildItem -LiteralPath $rootPath -File -Recurse -ErrorAction 'Continue' |
        Where-Object -FilterScript {
            $_.LastWriteTimeUtc -ge $Since.ToUniversalTime() -and
            ($_.Name -in 'Summary.txt', 'Detail.txt' -or $_.Name -like 'Summary_*.txt')
        }

    foreach ($log in $logs)
    {
        $relativePath = $log.FullName.Substring($rootPath.Length + 1)
        $target = Join-Path -Path $Destination -ChildPath $relativePath
        try
        {
            $content = Get-Content -LiteralPath $log.FullName -Raw -ErrorAction 'Stop'
            $null = New-Item -Path (Split-Path -Path $target -Parent) -ItemType 'Directory' -Force -ErrorAction 'Stop'
            $content -replace '(?im)^.*\b(?:\w*PASSWORD|\w*PWD|PID|PRODUCT\s*KEY)\s*[:=].*$', '[redacted]' |
                Set-Content -LiteralPath $target -Encoding 'utf8' -ErrorAction 'Stop'
            $hasLogs = $true
        }
        catch
        {
            Write-Warning -Message "Could not collect SQL Server Setup log '$relativePath'."
        }
    }

    return $hasLogs
}
