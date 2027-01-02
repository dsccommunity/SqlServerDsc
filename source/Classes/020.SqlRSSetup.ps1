<#
    .SYNOPSIS
        The `SqlRSSetup` DSC resource is used to install, repair, or uninstall
        SQL Server Reporting Services (SSRS) or Power BI Report Server (PBIRS).

    .DESCRIPTION
        The `SqlRSSetup` DSC resource is used to install, repair, or uninstall
        SQL Server Reporting Services (SSRS) or Power BI Report Server (PBIRS).

        The built-in parameter **PSDscRunAsCredential** can be used to run the resource
        as another user. The resource will then install as that user, otherwise
        install as SYSTEM.

        >[!TIP]
        >To install Microsoft SQL Server Reporting Services 2016 (or older),
        >please use the resource SqlSetup instead.

        > [!IMPORTANT]
        > When using the action 'Uninstall' and the target node to begin with
        > requires a restart, on the first run the Microsoft SQL Server Reporting
        > Services instance will not be uninstalled, but instead exits with code
        > 3010 and the node will be, by default, restarted. On the second run after
        > restart, the Microsoft SQL Server Reporting Services instance will be
        > uninstalled. If the parameter SuppressRestart is used, then the node must
        > be restarted manually before the Microsoft SQL Server Reporting Services
        > instance will be successfully uninstalled.
        >
        > The Microsoft SQL Server Reporting Services log will indicate that a
        > restart is required by outputting; "*No action was taken as a system
        > reboot is required (0x8007015E)*". The log is default located in the
        > SSRS folder in `%TEMP%`, e.g. `C:\Users\<user>\AppData\Local\Temp\SSRS`.

        ## Requirements

        - The target node must run _Windows Server_ 2012 or later.
        - For setup, the SYSTEM account or the account in **PsDscRunAsCredential**
          must have access to the installer on the target node or a network share.
        - For installation or repair, set **AcceptLicensingTerms** to `$true`.
        - For export, the account that runs DSC must be able to read the local
          installation registry keys. Access to the report server WMI provider
          lets DSC identify the edition.

        ## Export local installations

        Use `dsc resource export` to prepare an installation configuration for
        each local `SSRS` and `PBIRS` installation. Export reads the instance name
        and installation folder. It does not run setup or check the media path.
        Omit **InstanceName** to export both products. If you supply only
        **MediaPath**, export copies that path to each result.

        This PowerShell example selects _SQL Server Reporting Services_.

        ```powershell
        $filter = @{ instanceName = 'SSRS'; mediaPath = 'D:\SQLServerReportingServices.exe' }
        $filter | ConvertTo-Json | dsc resource export --resource SqlServerDsc/SqlRSSetup --file -
        ```

        Before you apply the configuration, check each result.

        - Review the license terms. Export sets **Action** to `Install` and
          **AcceptLicensingTerms** to `true`. Apply the configuration only if
          you accept the terms.
        - Set **MediaPath** to the correct installer for each product. If you
          omitted the path, replace `{change to correct path}`.
        - Check **Edition**. Export uses `Developer`, `Evaluation` or
          `ExpressAdvanced` if it can identify a supported edition. Otherwise,
          it sets **Edition** to `None` and supplies a **ProductKey** placeholder.
          Verify whether setup used a product key or a free edition. Export
          never reads an installed product key. If you use a product key,
          replace the placeholder and keep **Edition** set to `None`.
          For a free edition, remove **ProductKey** and set **Edition** to
          the edition name.

        ## Known issues

        - The _PowerShell_ adapter in _DSC_ `3.4.0-preview.5` writes unused
          properties as `null`. Remove these properties before you apply the
          configuration. The resource uses the default **Timeout** of
          `7200` seconds for each exported installation.

        * When using action 'Uninstall', the same version of the executable as the
          version of the installed product must be used. If not, sometimes the uninstall
          is successful (because the executable returns exit code 0) but the instance
          was not actually removed.

        All issues are not listed here, see [all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlRSSetup).

    .PARAMETER InstanceName
        Specify `SSRS` for _SQL Server Reporting Services_ or `PBIRS` for
        _Power BI Report Server_. Setup requires this name. Omit it during
        export to include all local installations of these products.

    .PARAMETER Action
        Specifies the action to take for the Reporting Services instance.
        This can be 'Install', 'Repair', or 'Uninstall'.

    .PARAMETER AcceptLicensingTerms
        Required parameter for Install and Repair actions to be able to run unattended.
        By specifying this parameter you acknowledge the acceptance of all license terms
        and notices for the specified features, the terms and notices that the setup
        executable normally asks for.

    .PARAMETER MediaPath
        Specify the path to the setup executable for the selected product.
        Setup requires this file. Export copies the path without checking it.
        If you omit the path during export, replace the placeholder before setup.

    .PARAMETER ProductKey
        Supply the product key for installation or repair. If you supply a
        product key, omit **Edition** or set it to `None`. If you omit the
        product key for installation, select a free **Edition**.

    .PARAMETER EditionUpgrade
        Upgrades the edition of the installed product. Requires that either the
        ProductKey or the Edition parameter is also assigned. By default no edition
        upgrade is performed.

    .PARAMETER Edition
        Select `Developer`, `Evaluation` or `ExpressAdvanced` for installation
        or repair without a **ProductKey**. The default, `None`, leaves the
        edition unspecified. Installation then requires a **ProductKey**.
        An exported value of `None` means that DSC could not identify a
        supported edition. Verify which edition or product key to use.

    .PARAMETER LogPath
        Specifies the file path where to write the log files, e.g. 'C:\Logs\Install.log'.
        By default log files are created under %TEMP%.

    .PARAMETER InstallFolder
        Specifies the folder where to install the product, e.g. 'C:\Program Files\SSRS'.
        By default the product is installed under the default installation folder.

        Reporting Services: %ProgramFiles%\Microsoft SQL Server Reporting Services
        Power BI Report Server: %ProgramFiles%\Microsoft Power BI Report Server

    .PARAMETER SuppressRestart
        Suppresses the restart of the computer after the installation, repair, or
        uninstallation is finished. By default the computer is restarted after the
        operation is finished.

    .PARAMETER ForceRestart
        Forces a restart of the computer after the installation, repair, or
        uninstallation is finished, regardless of the operation's outcome. This
        parameter overrides SuppressRestart.

    .PARAMETER VersionUpgrade
        Specifies whether to upgrade the version of the installed product. By default,
        no version upgrade is performed.

        If this parameter is specified the installed product version will be compared
        against the product version of the setup executable. If the installed product
        version is lower than the product version of the setup executable, the setup
        will perform an upgrade. If the installed product version is equal to or higher
        than the product version of the setup executable, no upgrade will be performed.

    .PARAMETER Timeout
        Specifies how long to wait for the setup process to finish. Default value
        is `7200` seconds (2 hours). If the setup process does not finish before
        this time, an exception will be thrown.

    .NOTES
        The property InstanceName is the key property for this resource. It does
        not use a ValidateSet or Enum due to a limitation. A ValidateSet() or Enum
        would not allow a `$null` value to be set for the property. Setting
        a `$null` value is needed to be able to determine if the instance is
        installed or not. Due to this limitation the property is evaluated in
        the AssertProperties() method to have one of the valid values.

        Known issues:
        - Using `VersionUpgrade` with Microsoft SQL Server 2017 Reporting Services
          does not work because that version does not set a product version in the
          registry. So there is nothing to compare against the setup executable
          product version. It does set a current version, but that does not correlate
          to the product version. This apparently by design with Microsoft SQL Server
          2017 Reporting Services.

    .EXAMPLE
        Configuration Example
        {
            Import-DscResource -ModuleName SqlServerDsc

            Node localhost
            {
                SqlRSSetup 'InstallSSRS'
                {
                    InstanceName        = 'SSRS'
                    Action              = 'Install'
                    AcceptLicensingTerms = $true
                    MediaPath           = 'E:\SQLServerReportingServices.exe'
                    InstallFolder       = 'C:\Program Files\Microsoft SQL Server Reporting Services'
                    SuppressRestart     = $true
                }
            }
        }

        This example shows how to install SQL Server Reporting Services.
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlRSSetup : ResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $InstanceName

    [DscProperty(Mandatory)]
    [InstallAction]
    $Action

    [DscProperty(Mandatory)]
    [System.Boolean]
    $AcceptLicensingTerms

    [DscProperty(Mandatory)]
    [System.String]
    $MediaPath

    [DscProperty()]
    [System.String]
    $ProductKey

    [DscProperty()]
    [Nullable[System.Boolean]]
    $EditionUpgrade

    [DscProperty()]
    [ReportServerEdition]
    $Edition

    [DscProperty()]
    [System.String]
    $LogPath

    [DscProperty()]
    [System.String]
    $InstallFolder

    [DscProperty()]
    [Nullable[System.Boolean]]
    $SuppressRestart

    [DscProperty()]
    [Nullable[System.Boolean]]
    $ForceRestart

    [DscProperty()]
    [Nullable[System.Boolean]]
    $VersionUpgrade

    [DscProperty()]
    [ValidateRange(0, 2147483647)]
    [Nullable[System.UInt32]]
    $Timeout = 7200

    hidden [System.Boolean] $RegistrationOnly

    SqlRSSetup () : base ($PSScriptRoot)
    {
        # These properties will not be enforced.
        $this.ExcludeDscProperties = @(
            'Action'
            'AcceptLicensingTerms'
            'MediaPath'
            'ProductKey'
            'EditionUpgrade'
            'Edition'
            'LogPath'
            'InstallFolder'
            'SuppressRestart'
            'Timeout'
            'ForceRestart'
            'VersionUpgrade'
        )
    }

    static [SqlRSSetup[]] Export()
    {
        return [SqlRSSetup]::new().ExportInstances($null)
    }

    static [SqlRSSetup[]] Export([SqlRSSetup] $filteringInstance)
    {
        return [SqlRSSetup]::new().ExportInstances($filteringInstance)
    }

    hidden [ResourceBase[]] ExportInstances([ResourceBase] $filteringInstance)
    {
        $instanceNames = @('SSRS', 'PBIRS')
        $installer = '{change to correct path}'

        if ($null -ne $filteringInstance)
        {
            # Compare with the new resource so constructor defaults do not count as filters.
            foreach ($property in $this.GetType().GetProperties())
            {
                $propertyName = $property.Name

                if ($propertyName -notin @('InstanceName', 'MediaPath') -and
                    $property.IsDefined([DscProperty], $false) -and
                    $filteringInstance.$propertyName -ne $this.$propertyName)
                {
                    $message = $this.localizedData.UnsupportedExportFilter -f $propertyName
                    New-ArgumentException -ArgumentName $propertyName -Message $message
                }
            }

            if ($null -ne $filteringInstance.InstanceName)
            {
                if ($filteringInstance.InstanceName -notin $instanceNames)
                {
                    $message = $this.localizedData.InstanceName_Invalid -f $filteringInstance.InstanceName
                    New-ArgumentException -ArgumentName 'InstanceName' -Message $message
                }

                $instanceNames = @($filteringInstance.InstanceName)
            }

            if ($null -ne $filteringInstance.MediaPath)
            {
                $installer = $filteringInstance.MediaPath
            }
        }

        $results = @()

        try
        {
            $results = foreach ($instanceNameToExport in $instanceNames)
            {
                $lookup = @{
                    InstanceName = $instanceNameToExport
                    Property     = @('InstanceName', 'InstallFolder')
                    ErrorAction  = 'Stop'
                }
                $installation = Get-SqlDscRSSetupConfiguration @lookup

                if ($null -eq $installation)
                {
                    continue
                }

                $properties = @{
                    InstanceName         = $installation.InstanceName
                    InstallFolder        = $installation.InstallFolder
                    Action               = 'Install'
                    AcceptLicensingTerms = $true
                    MediaPath            = $installer
                    Edition              = $this.GetExportEdition($installation.InstanceName)
                }

                if ($properties.Edition -eq [ReportServerEdition]::None)
                {
                    $properties.ProductKey = '{change to correct product key, or remove parameter and set edition instead}'
                }

                $this.NewExportInstance($properties)
            }
        }
        catch
        {
            # The helper includes the original exception text, which can contain sensitive data.
            New-InvalidOperationException -Message $this.localizedData.ExportFailed
        }

        return @($results)
    }

    hidden [ReportServerEdition] GetExportEdition([System.String] $installedName)
    {
        $details = $null
        $mapping = $null

        # The registry already confirmed the installation. Only edition metadata is optional.
        try
        {
            $details = Get-SqlDscRSSetupConfiguration -InstanceName $installedName -Property 'EditionID' -ErrorAction 'Stop'
        }
        catch
        {
            # The report server provider can be unavailable.
            return [ReportServerEdition]::None
        }

        if ([System.String]::IsNullOrWhiteSpace($details.EditionID))
        {
            return [ReportServerEdition]::None
        }

        try
        {
            $mapping = ConvertTo-SqlDscEditionName -Id $details.EditionID -ErrorAction 'Stop'
        }
        catch
        {
            # An unreadable edition ID also requires the product key placeholder.
            return [ReportServerEdition]::None
        }

        if ($mapping.Edition -in [System.Enum]::GetNames([ReportServerEdition]))
        {
            return $mapping.Edition
        }

        return [ReportServerEdition]::None
    }

    [SqlRSSetup] Get()
    {
        # Call the base method to return the properties.
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        # The base Test() calls Get(). Only Get() called for discovery needs the installation folder.
        $previousRegistrationOnly = $this.RegistrationOnly
        $this.RegistrationOnly = $true
        $baseTestResult = $null

        try
        {
            $baseTestResult = ([ResourceBase] $this).Test()
        }
        finally
        {
            $this.RegistrationOnly = $previousRegistrationOnly
        }

        # The base comparison checks whether the instance exists.
        $inDesiredState = $baseTestResult

        if ($this.Action -in @('Uninstall', 'Repair'))
        {
            # Only installed instances can be removed or repaired.
            $inDesiredState = -not $baseTestResult
        }

        if ($this.Action -eq 'Install' -and $baseTestResult -and ($this.EditionUpgrade -or $this.VersionUpgrade))
        {
            $setupProperties = @()

            if ($this.EditionUpgrade)
            {
                $setupProperties += 'EditionID'
            }

            $fileVersion = $null

            if ($this.VersionUpgrade)
            {
                try
                {
                    $fileVersion = Get-FileProductVersion -Path $this.MediaPath -ErrorAction 'Stop'
                }
                catch
                {
                    $message = $this.localizedData.CannotDetermineProductVersion -f $this.InstanceName
                    New-InvalidOperationException -Message $message -ErrorRecord $_
                }

                if ($null -eq $fileVersion)
                {
                    New-InvalidResultException -Message (
                        $this.localizedData.CannotDetermineMediaVersion -f $this.MediaPath
                    )
                }

                $setupProperties += 'ProductVersion'
            }

            $currentState = $null

            try
            {
                $currentState = Get-SqlDscRSSetupConfiguration -InstanceName $this.InstanceName -Property $setupProperties -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.Getting_Information_Instance -f $this.InstanceName
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }

            if ($this.EditionUpgrade)
            {
                if ($null -eq $currentState -or [System.String]::IsNullOrWhiteSpace($currentState.EditionId))
                {
                    New-InvalidResultException -Message (
                        $this.localizedData.CannotDetermineEdition -f $this.InstanceName
                    )
                }

                $currentEdition = $null

                try
                {
                    $currentEdition = ConvertTo-SqlDscEditionName -Id $currentState.EditionId -ErrorAction 'Stop'
                }
                catch
                {
                    $message = $this.localizedData.CannotDetermineEdition -f $this.InstanceName
                    New-InvalidOperationException -Message $message -ErrorRecord $_
                }

                if ($currentEdition.Edition -ne $this.Edition)
                {
                    $inDesiredState = $false

                    Write-Verbose -Message (
                        $this.localizedData.NotDesiredEdition -f @(
                            $currentEdition.Edition,
                            $this.InstanceName,
                            $this.Edition
                        )
                    )
                }
            }

            if ($this.VersionUpgrade)
            {
                $installedVersion = $null

                if ($null -eq $currentState -or -not [System.Version]::TryParse($currentState.ProductVersion, [ref] $installedVersion))
                {
                    New-InvalidResultException -Message (
                        $this.localizedData.CannotDetermineProductVersion -f $this.InstanceName
                    )
                }

                if ($installedVersion -lt $fileVersion)
                {
                    $inDesiredState = $false

                    Write-Verbose -Message (
                        $this.localizedData.NotDesiredProductVersion -f @(
                            $fileVersion.ToString(),
                            $this.InstanceName,
                            $installedVersion.ToString()
                        )
                    )
                }
            }
        }

        # ResourceBase.Set() needs a change to pass to Modify() even when
        # the instance already exists and only the setup action is pending.
        if ($baseTestResult -and -not $inDesiredState)
        {
            $this.PropertiesNotInDesiredState = @(
                @{
                    Property      = 'Action'
                    ExpectedValue = $this.Action
                }
            )
        }

        return $inDesiredState
    }

    [void] Set()
    {
        # Call the base method to enforce the properties.
        ([ResourceBase] $this).Set()
    }

    <#
        Base method Get() call this method to get the current state as a hashtable.
        The parameter properties will contain the key properties.
    #>
    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        Write-Verbose -Message (
            $this.localizedData.Getting_Information_Instance -f @(
                $properties.InstanceName
            )
        )

        $currentState = @{
            # This must be set to the correct valid value for base method Get() to work.
            InstanceName  = $null
            InstallFolder = $null
        }

        $rsConfiguration = $null
        $lookupParameters = @{
            InstanceName = $properties.InstanceName
            ErrorAction  = 'Stop'
        }

        try
        {
            if ($this.RegistrationOnly)
            {
                $rsConfiguration = Get-SqlDscInstalledInstance @lookupParameters -ServiceType 'ReportingServices'
            }
            else
            {
                $rsConfiguration = Get-SqlDscRSSetupConfiguration @lookupParameters -Property 'InstanceName', 'InstallFolder'
            }
        }
        catch
        {
            $message = $this.localizedData.Getting_Information_Instance -f $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        if ($rsConfiguration)
        {
            # Instance is installed
            Write-Verbose -Message (
                $this.localizedData.Instance_Installed -f $properties.InstanceName
            )

            $currentState.InstanceName = $rsConfiguration.InstanceName

            if (-not $this.RegistrationOnly)
            {
                $currentState.InstallFolder = $rsConfiguration.InstallFolder
            }
        }
        else
        {
            # Instance is not installed
            Write-Verbose -Message (
                $this.localizedData.Instance_NotInstalled -f $properties.InstanceName
            )
        }

        return $currentState
    }

    <#
        Base method Set() call this method with the properties that are not in
        desired state and should be enforced. It is not called if all properties
        are in desired state. The variable $properties contains only the properties
        that are not in desired state.
    #>
    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        $getDscPropertyParameters = @{
            HasValue             = $true
            IgnoreZeroEnumValue  = $true
            Attribute            = @(
                'Optional'
                'Mandatory'
            )
            ExcludeName = @(
                # Remove mandatory property that is not a command parameter.
                'Action'

                # Remove optional property that is not a command parameter.
                'VersionUpgrade'
            )
        }

        # The command parameters are the same for all actions.
        if ($this.Action -eq 'Uninstall')
        {
            # Only retrieve properties that are needed for Uninstall
            $getDscPropertyParameters.Name = @(
                'MediaPath'
                'LogPath'
                'SuppressRestart'
                'Timeout'
            )
        }

        $commandParameters = $null

        try
        {
            $commandParameters = $this |
                Get-DscProperty @getDscPropertyParameters -ErrorAction 'Stop'
        }
        catch
        {
            $message = $this.localizedData.Getting_Information_Instance -f $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        $exitCode = $null
        $actionMessage = $null

        try
        {
            if ($this.InstanceName -eq 'SSRS')
            {
                switch ($this.Action)
                {
                    'Install'
                    {
                        $actionMessage = $this.localizedData.Installing_ReportingServices
                        Write-Verbose -Message $actionMessage
                        $exitCode = Install-SqlDscReportingService @commandParameters -PassThru -Force -ErrorAction 'Stop'

                        break
                    }

                    'Repair'
                    {
                        $actionMessage = $this.localizedData.Repairing_ReportingServices
                        Write-Verbose -Message $actionMessage
                        $exitCode = Repair-SqlDscReportingService @commandParameters -PassThru -Force -ErrorAction 'Stop'

                        break
                    }

                    'Uninstall'
                    {
                        $actionMessage = $this.localizedData.Uninstalling_ReportingServices
                        Write-Verbose -Message $actionMessage
                        $exitCode = Uninstall-SqlDscReportingService @commandParameters -PassThru -Force -ErrorAction 'Stop'

                        break
                    }
                }
            }
            elseif ($this.InstanceName -eq 'PBIRS')
            {
                switch ($this.Action)
                {
                    'Install'
                    {
                        $actionMessage = $this.localizedData.Installing_PowerBIReportServer
                        Write-Verbose -Message $actionMessage
                        $exitCode = Install-SqlDscPowerBIReportServer @commandParameters -PassThru -Force -ErrorAction 'Stop'

                        break
                    }

                    'Repair'
                    {
                        $actionMessage = $this.localizedData.Repairing_PowerBIReportServer
                        Write-Verbose -Message $actionMessage
                        $exitCode = Repair-SqlDscPowerBIReportServer @commandParameters -PassThru -Force -ErrorAction 'Stop'

                        break
                    }

                    'Uninstall'
                    {
                        $actionMessage = $this.localizedData.Uninstalling_PowerBIReportServer
                        Write-Verbose -Message $actionMessage
                        $exitCode = Uninstall-SqlDscPowerBIReportServer @commandParameters -PassThru -Force -ErrorAction 'Stop'

                        break
                    }
                }
            }
        }
        catch
        {
            New-InvalidOperationException -Message $actionMessage -ErrorRecord $_
        }

        if ($exitCode -notin @(0, 3010))
        {
            $message = $script:localizedData.SetupAction_SetupExitMessage -f $exitCode
            New-InvalidResultException -Message $message
        }

        <#
            If ForceRestart is set it will always restart, and override SuppressRestart.
            If the exit code is 3010, then a restart is required.
        #>
        if ($this.ForceRestart -or ($exitCode -eq 3010 -and -not $this.SuppressRestart))
        {
            try
            {
                Set-DscMachineRebootRequired -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.Getting_Information_Instance -f $this.InstanceName
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }
        }
    }

    <#
        Base method Assert() call this method with the properties that was assigned
        a value.
    #>
    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        # TODO: Most or all of these checks are done in the Install, Uninstall or Repair-commands. We should remove them here if possible.

        # Verify that the instance name is valid.
        if ($properties.InstanceName -notin @('SSRS', 'PBIRS'))
        {
            New-ArgumentException -ArgumentName 'InstanceName' -Message ($this.localizedData.InstanceName_Invalid -f $properties.InstanceName)
        }

        # Verify that AcceptLicensingTerms is specified for Install and Repair actions.
        if ($properties.Action -in @('Install', 'Repair') -and -not $properties.AcceptLicensingTerms)
        {
            New-ArgumentException -ArgumentName 'AcceptLicensingTerms' -Message $this.localizedData.AcceptLicensingTerms_Required
        }

        # ProductKey and Edition are mutually exclusive.
        $assertBoundParameterParameters = @{
            BoundParameterList     = $properties
            MutuallyExclusiveList1 = @('ProductKey')
            MutuallyExclusiveList2 = @('Edition')
        }

        try
        {
            Assert-BoundParameter @assertBoundParameterParameters -ErrorAction 'Stop'
        }
        catch
        {
            throw
        }

        $mediaExists = $false
        $mediaFile = $null

        try
        {
            $mediaExists = Test-Path -Path $properties.MediaPath -ErrorAction 'Stop'
            if ($mediaExists)
            {
                $mediaFile = Get-Item -Path $properties.MediaPath -ErrorAction 'Stop'
            }
        }
        catch
        {
            $message = $this.localizedData.MediaPath_Invalid -f $properties.MediaPath
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        if (-not $mediaExists)
        {
            $message = $this.localizedData.MediaPath_Invalid -f $properties.MediaPath
            New-ArgumentException -ArgumentName 'MediaPath' -Message $message
        }

        if ($mediaFile.Extension -ne '.exe')
        {
            $message = $this.localizedData.MediaPath_DoesNotHaveRequiredExtension -f $properties.MediaPath
            New-ArgumentException -ArgumentName 'MediaPath' -Message $message
        }

        # Must have specified either ProductKey or Edition.
        if ($properties.Action -eq 'Install' -and $properties.Keys -notcontains 'Edition' -and $properties.Keys -notcontains 'ProductKey')
        {
            New-ArgumentException -ArgumentName 'Edition, ProductKey' -Message $this.localizedData.EditionOrProductKeyMissing
        }

        # EditionUpgrade requires either ProductKey or Edition for Install and Repair actions.
        if ($properties.Action -in @('Repair') -and $properties.EditionUpgrade -and -not ($properties.ProductKey -or $properties.Edition))
        {
            New-ArgumentException -ArgumentName 'EditionUpgrade' -Message $this.localizedData.EditionUpgrade_RequiresKeyOrEdition
        }

        # LogPath validation if specified.
        if ($properties.Keys -contains 'LogPath')
        {
            # Verify that the log path parent directory exists.
            $logDirectory = $null
            $parentExists = $false

            try
            {
                $logDirectory = Split-Path -Path $properties.LogPath -Parent -ErrorAction 'Stop'
                $parentExists = Test-Path -Path $logDirectory -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.LogPath_ParentMissing -f $properties.LogPath
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }

            if (-not $parentExists)
            {
                $message = $this.localizedData.LogPath_ParentMissing -f $logDirectory
                New-ArgumentException -ArgumentName 'LogPath' -Message $message
            }
        }

        # InstallFolder validation if specified for Install action.
        if ($properties.Action -eq 'Install' -and $properties.Keys -contains 'InstallFolder')
        {
            # Verify that the install folder parent directory exists.
            $installDirectory = $null
            $parentExists = $false

            try
            {
                $installDirectory = Split-Path -Path $properties.InstallFolder -Parent -ErrorAction 'Stop'
                $parentExists = Test-Path -Path $installDirectory -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.InstallFolder_ParentMissing -f $properties.InstallFolder
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }

            if (-not $parentExists)
            {
                $message = $this.localizedData.InstallFolder_ParentMissing -f $installDirectory
                New-ArgumentException -ArgumentName 'InstallFolder' -Message $message
            }
        }
    }

    <#
        Base method Normalize() call this method with the properties that was assigned
        a value.
    #>
    hidden [void] NormalizeProperties([System.Collections.Hashtable] $properties)
    {
        $this.InstanceName = $properties.InstanceName.ToUpper()

        # Use array intersection for more efficient filtering
        $pathProperties = @(
            'MediaPath'
            'InstallFolder'
            'LogPath'
        ) |
            Where-Object -FilterScript {
                $properties.ContainsKey($_)
            }

        foreach ($property in $pathProperties)
        {
            $formatPathParameters = @{
                Path                         = $properties.$property
                EnsureDriveLetterRoot        = $true
                NoTrailingDirectorySeparator = $true
                ErrorAction                  = 'Stop'
            }

            # Normalize the property to lower case.
            try
            {
                $this.$property = Format-Path @formatPathParameters
            }
            catch
            {
                throw
            }
        }
    }
}
