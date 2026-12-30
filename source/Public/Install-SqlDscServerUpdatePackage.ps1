<#
    .SYNOPSIS
        Installs one SQL Server update on a local instance.

    .DESCRIPTION
        Stages and verifies a Microsoft update executable before using
        SQL Server Setup to patch a running standalone instance. An
        existing Windows reboot requirement prevents installation.
        The command waits for Setup to finish before it releases the staged
        package. If cleanup fails, a warning identifies the temporary directory
        and the command still returns the completed Setup result.

    .PARAMETER FilePath
        Specifies the path to one SQL Server update executable.

    .PARAMETER InstanceName
        Specifies the name of the local instance. Defaults to MSSQLSERVER.

    .PARAMETER AcceptLicensingTerms
        Accepts the license terms and notices for the SQL Server update.

    .PARAMETER SourceCredential
        Specifies the account that can read the package and workbook on network shares.
        Setup runs as the current user.

    .PARAMETER AllowCumulativeUpdate
        Permits a move from RTM or GDR servicing to CU servicing when the
        package is a cumulative update.

    .PARAMETER ExpectedVersion
        Specifies the selected four-part version to require from the file.

    .PARAMETER BuildReferencePath
        Specifies an offline copy of the Microsoft builds workbook.

    .PARAMETER Force
        Suppresses the confirmation prompt unless Confirm is true.

    .EXAMPLE
        Install-SqlDscServerUpdatePackage -FilePath 'C:\Updates\SQLServer2022-KB5042211-x64.exe' -AcceptLicensingTerms

        Applies a GDR package to the local default instance.

    .EXAMPLE
        Install-SqlDscServerUpdatePackage -FilePath '\\server\updates\SQLServer2022-KB5038325-x64.exe' -InstanceName 'Sales' -AcceptLicensingTerms -AllowCumulativeUpdate

        Applies a cumulative update to the Sales instance and permits a
        move to CU servicing.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns the observed builds, installer result, reboot requirement,
        and log path when available.

    .NOTES
        Setup can update shared features on the server and restart SQL
        Server services. The command does not restart Windows.

    .LINK
        https://learn.microsoft.com/en-us/sql/database-engine/install-windows/installing-updates-from-the-command-prompt
#>
function Install-SqlDscServerUpdatePackage
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $FilePath,

        [Parameter()]
        [ValidatePattern('^[\p{L}_][\p{L}\p{Nd}_$#@]{0,15}$')]
        [System.String]
        $InstanceName = 'MSSQLSERVER',

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.SwitchParameter]
        $AcceptLicensingTerms,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $SourceCredential,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $AllowCumulativeUpdate,

        [Parameter()]
        [ValidateNotNull()]
        [System.Version]
        $ExpectedVersion,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $BuildReferencePath,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    if (-not $AcceptLicensingTerms)
    {
        $errorParameters = @{
            Exception     = New-Exception -Message $script:localizedData.Install_SqlDscServerUpdatePackage_LicenseRequired
            ErrorId       = 'ISDSUP0001'
            ErrorCategory = 'InvalidArgument'
            TargetObject  = $InstanceName
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    $packageParameters = @{}

    if ($PSBoundParameters.ContainsKey('BuildReferencePath'))
    {
        $packageParameters.BuildReferencePath = $BuildReferencePath
    }

    if ($SourceCredential)
    {
        $packageParameters.SourceCredential = $SourceCredential
    }

    try
    {
        $engine = Get-SqlDscDatabaseEngineBuild -InstanceName $InstanceName -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($engine.Status -ne 'Running')
    {
        $message = $script:localizedData.Install_SqlDscServerUpdatePackage_InstanceUnavailable -f $InstanceName, $engine.Status
        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = 'ISDSUP0002'
            ErrorCategory = 'ObjectNotFound'
            TargetObject  = $InstanceName
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    try
    {
        $package = Get-SqlDscServerUpdatePackage @packageParameters -FilePath $FilePath -ErrorAction 'Stop'
        $applicable = $package -and (Test-SqlServerUpdateApplicability -EngineBuild $engine -Package $package -AllowCumulativeUpdate:$AllowCumulativeUpdate -ErrorAction 'Stop')
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if (-not $applicable)
    {
        $message = $script:localizedData.Install_SqlDscServerUpdatePackage_NotApplicable -f $FilePath, $InstanceName, $engine.Version, $engine.ServicingBranch
        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = 'ISDSUP0003'
            ErrorCategory = 'InvalidArgument'
            TargetObject  = $FilePath
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    if ($ExpectedVersion -and $package.Version -ne $ExpectedVersion)
    {
        $message = $script:localizedData.Install_SqlDscServerUpdatePackage_VersionChanged -f $FilePath, $package.Version, $ExpectedVersion
        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = 'ISDSUP0004'
            ErrorCategory = 'InvalidData'
            TargetObject  = $FilePath
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    if ($package.Version -lt $engine.Version)
    {
        $message = $script:localizedData.Install_SqlDscServerUpdatePackage_Downgrade -f $FilePath, $package.Version, $engine.Version, $InstanceName
        $errorParameters = @{
            Exception     = New-Exception -Message $message
            ErrorId       = 'ISDSUP0005'
            ErrorCategory = 'InvalidArgument'
            TargetObject  = $FilePath
        }

        $PSCmdlet.ThrowTerminatingError((New-ErrorRecord @errorParameters))
    }

    $result = [PSCustomObject] @{
        InstanceName     = $engine.InstanceName
        PreviousVersion  = $engine.Version
        TargetVersion    = $package.Version
        InstalledVersion = $engine.Version
        Status           = 'AlreadyInstalled'
        ExitCode         = $null
        RebootRequired   = $false
        LogPath          = $null
    }

    if ($package.Version -eq $engine.Version)
    {
        return $result
    }

    $description = $script:localizedData.Install_SqlDscServerUpdatePackage_ShouldProcessDescription -f $InstanceName, $package.Version
    $confirmation = $script:localizedData.Install_SqlDscServerUpdatePackage_ShouldProcessConfirmation -f $InstanceName, $package.Version
    $caption = $script:localizedData.Install_SqlDscServerUpdatePackage_ShouldProcessCaption

    if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
    {
        return
    }

    try
    {
        $pendingRestart = Test-PendingRestart -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($pendingRestart)
    {
        Write-Warning -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_PendingReboot -f $InstanceName)
        $result.Status = 'SkippedPendingReboot'
        $result.RebootRequired = $true

        return $result
    }

    # Stage even local sources. The source can change while Setup reads it.
    $stageDirectory = $null
    $stagedFile = $null
    $operationError = $null

    try
    {
        $stageDirectory = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), [System.Guid]::NewGuid().ToString('N'))
        $null = [System.IO.Directory]::CreateDirectory($stageDirectory)
        $stageParameters = @{
            Path      = $FilePath
            Force     = $true
            Operation = {
                param
                (
                    [Parameter(Mandatory = $true)]
                    [System.String]
                    $NativePath
                )

                $destination = [System.IO.Path]::Combine($stageDirectory, [System.IO.Path]::GetFileName($NativePath))
                [System.IO.File]::Copy($NativePath, $destination)
                return $destination
            }
        }
        if ($SourceCredential)
        {
            $stageParameters.SourceCredential = $SourceCredential
        }

        $stagedPath = Use-SqlServerUpdateFilePath @stageParameters -ErrorAction 'Stop'
        $stagedFile = [System.IO.File]::Open($stagedPath, 'Open', 'Read', 'Read')
        $stagedPackage = Get-SqlDscServerUpdatePackage @packageParameters -FilePath $stagedPath -ErrorAction 'Stop'
        $currentBuild = Get-SqlDscDatabaseEngineBuild -InstanceName $InstanceName -ErrorAction 'Stop'

        if ($currentBuild.Version -ne $engine.Version -or
            $currentBuild.ServicingBranch -ne $engine.ServicingBranch -or
            $currentBuild.InstanceId -ne $engine.InstanceId -or
            -not (Test-SqlServerUpdateApplicability -EngineBuild $currentBuild -Package $stagedPackage -AllowCumulativeUpdate:$AllowCumulativeUpdate -ErrorAction 'Stop'))
        {
            $message = $script:localizedData.Install_SqlDscServerUpdatePackage_TargetChanged -f $InstanceName
            $errorParameters = @{
                Exception     = New-Exception -Message $message
                ErrorId       = 'ISDSUP0011'
                ErrorCategory = 'InvalidOperation'
                TargetObject  = $InstanceName
            }

            $operationError = New-ErrorRecord @errorParameters
            return
        }

        $pendingRestart = Test-PendingRestart -ErrorAction 'Stop'

        if ($pendingRestart)
        {
            Write-Warning -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_PendingReboot -f $InstanceName)
            $result.Status = 'SkippedPendingReboot'
            $result.RebootRequired = $true
        }
        else
        {
            $validationParameters = @{} + $packageParameters
            $validationParameters.FilePath = $stagedPath
            $validationParameters.Version = $package.Version
            $validationParameters.KB = $package.KB

            if ($stagedPackage.UpdateType -ne $package.UpdateType -or
                -not (Test-SqlDscServerUpdatePackage @validationParameters -ErrorAction 'Stop'))
            {
                $message = $script:localizedData.Install_SqlDscServerUpdatePackage_InvalidPackage -f $FilePath
                $errorParameters = @{
                    Exception     = New-Exception -Message $message
                    ErrorId       = 'ISDSUP0010'
                    ErrorCategory = 'InvalidData'
                    TargetObject  = $FilePath
                }

                $operationError = New-ErrorRecord @errorParameters
                return
            }

            $startTime = [System.DateTime]::UtcNow
            $setupParameters = @{
                FilePath     = $stagedPath
                ArgumentList = '/Quiet /IAcceptSQLServerLicenseTerms /Action=Patch /InstanceName="{0}"' -f $InstanceName
                WaitForExit  = $true
            }
            $result.ExitCode = Start-SqlSetupProcess @setupParameters -ErrorAction 'Stop'
            $result.InstalledVersion = $null

            $diagnosticPath = 'Setup Bootstrap\Log\Summary.txt'
            if ($env:ProgramFiles)
            {
                $diagnosticPath = [System.IO.Path]::Combine(
                    $env:ProgramFiles,
                    ('Microsoft SQL Server\{0}0\Setup Bootstrap\Log\Summary.txt' -f $engine.Version.Major)
                )

                try
                {
                    $logFile = Get-Item -LiteralPath $diagnosticPath -ErrorAction 'Stop'
                    if ($logFile.LastWriteTimeUtc -ge $startTime)
                    {
                        $result.LogPath = $logFile.FullName
                    }
                }
                catch [System.Management.Automation.ItemNotFoundException]
                {
                    # Setup can finish before a diagnostic file is available.
                    Write-Debug -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_SetupLogUnavailable -f $_.CategoryInfo.Category)
                }
                catch
                {
                    $errorCategory = $_.CategoryInfo.Category
                    if ($_.Exception -is [System.UnauthorizedAccessException])
                    {
                        $errorCategory = [System.Management.Automation.ErrorCategory]::PermissionDenied
                    }

                    Write-Warning -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_SetupLogUnavailable -f $errorCategory)
                }
            }

            switch ($result.ExitCode)
            {
                0
                {
                    $expectedBranch = if ($package.UpdateType -eq 'Gdr')
                    {
                        'Gdr'
                    }
                    else
                    {
                        'CumulativeUpdate'
                    }

                    $verificationError = $null

                    try
                    {
                        $observedBuild = Get-SqlDscDatabaseEngineBuild -InstanceName $InstanceName -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $verificationError = $_
                    }

                    if ($null -ne $verificationError -or $observedBuild.Version -ne $package.Version -or $observedBuild.ServicingBranch -ne $expectedBranch)
                    {
                        $message = $script:localizedData.Install_SqlDscServerUpdatePackage_UnverifiedBuild -f $package.Version, $expectedBranch, $InstanceName, $diagnosticPath
                        $exception = if ($null -ne $verificationError)
                        {
                            New-Exception -Message $message -ErrorRecord $verificationError
                        }
                        else
                        {
                            New-Exception -Message $message
                        }

                        $operationError = New-ErrorRecord -Exception $exception -ErrorId 'ISDSUP0009' -ErrorCategory 'InvalidResult' -TargetObject $InstanceName
                        break
                    }

                    $result.Status = 'Installed'
                    $result.InstalledVersion = $observedBuild.Version
                    $result.RebootRequired = Test-PendingRestart -ErrorAction 'Stop'
                    break
                }

                { $_ -in @(3010, 1641) }
                {
                    $result.Status = if ($_ -eq 3010)
                    {
                        'RebootRequired'
                    }
                    else
                    {
                        'RebootInitiated'
                    }

                    $result.RebootRequired = $true
                    Write-Warning -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_RequiresReboot -f $InstanceName, $_)
                    break
                }

                default
                {
                    $message = $script:localizedData.Install_SqlDscServerUpdatePackage_Failed -f $InstanceName, $result.ExitCode, $diagnosticPath
                    $exception = New-Exception -Message $message
                    $operationError = New-ErrorRecord -Exception $exception -ErrorId 'ISDSUP0008' -ErrorCategory 'InvalidResult' -TargetObject $InstanceName
                }
            }
        }
    }
    catch
    {
        $operationError = $_
    }
    finally
    {
        $cleanupErrors = @()
        if ($stagedFile)
        {
            try
            {
                $stagedFile.Dispose()
            }
            catch
            {
                $cleanupErrors += $_
            }
        }

        if ($stageDirectory)
        {
            try
            {
                Remove-Item -LiteralPath $stageDirectory -Recurse -Force -Confirm:$false -ErrorAction 'Stop'
            }
            catch [System.Management.Automation.ItemNotFoundException]
            {
                # The staging directory was not created.
                Write-Debug -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_StageAlreadyRemoved -f $stageDirectory)
            }
            catch
            {
                $cleanupErrors += $_
            }
        }

        foreach ($cleanupError in $cleanupErrors)
        {
            if ($null -eq $operationError)
            {
                # DSC still needs the completed Setup result to request a reboot.
                Write-Warning -Message ($script:localizedData.Install_SqlDscServerUpdatePackage_StagingLeft -f $stageDirectory, $cleanupError)
                continue
            }

            $message = $script:localizedData.Install_SqlDscServerUpdatePackage_StageCleanupFailed -f $operationError, $cleanupError
            $recommendedAction = if ($operationError.ErrorDetails)
            {
                $operationError.ErrorDetails.RecommendedAction
            }

            $operationError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
            $operationError.ErrorDetails.RecommendedAction = $recommendedAction
        }

        # Report failures here so early validation returns include cleanup errors.
        if ($null -ne $operationError)
        {
            $PSCmdlet.ThrowTerminatingError($operationError)
        }
    }

    return $result
}
