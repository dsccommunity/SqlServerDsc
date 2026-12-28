<#
    .SYNOPSIS
        Saves a verified SQL Server update executable.

    .DESCRIPTION
        Downloads a specific KB from the Microsoft Update Catalog or an HTTPS
        URL. It verifies the staged file before it publishes the package. The
        command locks the destination during publication. If another operation
        holds the lock, try again after it finishes. The command does not
        start the executable.

    .PARAMETER DestinationPath
        Specifies the full destination path of the executable. The parent
        directory must exist. A failed download or verification leaves an
        existing destination file intact.

    .PARAMETER KB
        Specifies the exact KB number. The KB prefix is optional.

    .PARAMETER Url
        Specifies the HTTPS download URL of a signed SQL Server update.
        The command uses only the Microsoft checksum for this exact URL.
        If no checksum is available, the command warns and still requires
        a valid Microsoft signature.

    .PARAMETER SourceCredential
        Specifies the account that can access the destination share.

    .PARAMETER Force
        Suppresses confirmation except when the caller uses Confirm explicitly.

    .EXAMPLE
        Save-SqlDscServerUpdatePackage -KB 'KB5022375' -DestinationPath 'C:\Updates\SQLServer2022-KB5022375-x64.exe'

        Resolves a specific release and saves the verified package.

    .EXAMPLE
        Save-SqlDscServerUpdatePackage -Url 'https://downloads.example.com/SQLServer2022-KB5022375-x64.exe' -DestinationPath 'C:\Updates\CU1.exe' -Force

        Downloads the executable from the specified mirror and verifies it.

    .INPUTS
        None.

    .OUTPUTS
        `System.IO.FileInfo`

        The saved executable file.
#>
function Save-SqlDscServerUpdatePackage
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High', DefaultParameterSetName = 'KB')]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $DestinationPath,

        [Parameter(Mandatory = $true, ParameterSetName = 'KB')]
        [ValidatePattern('^(?:KB)?\d{6,8}$')]
        [System.String]
        $KB,

        [Parameter(Mandatory = $true, ParameterSetName = 'Url')]
        [System.Uri]
        $Url,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $SourceCredential,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    if ($Url -and (-not $Url.IsAbsoluteUri -or $Url.Scheme -ne 'https' -or $Url.UserInfo -or $Url.Fragment))
    {
        $exception = New-Exception -Message $script:localizedData.Save_SqlDscServerUpdatePackage_InvalidUrl
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSUP0004' -ErrorCategory 'InvalidArgument' -TargetObject 'Url'
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    $expectedKb = if ($KB)
    {
        'KB' + ($KB -replace '^KB', '')
    }
    else
    {
        try
        {
            Get-SqlServerUpdateKbFromUrl -Url $Url -DestinationPath $DestinationPath -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }
    $source = if ($null -ne $Url)
    {
        [System.IO.Path]::GetFileName($Url.AbsolutePath)
    }
    else
    {
        $expectedKb
    }
    $description = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadDescription -f $source, $DestinationPath
    $confirmation = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadConfirmation -f $DestinationPath
    $caption = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadCaption

    if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
    {
        return
    }

    try
    {
        return Use-SqlServerUpdateFilePath -Path $DestinationPath -SourceCredential $SourceCredential -Confirm:$false -Operation {
            param
            (
                [Parameter()]
                [System.String]
                $nativePath
            )

            $parentPath = [System.IO.Path]::GetDirectoryName($nativePath)
            if ([System.IO.Path]::GetExtension($nativePath) -ne '.exe' -or
                -not (Test-Path -LiteralPath $parentPath -PathType 'Container' -ErrorAction 'Stop'))
            {
                $message = $script:localizedData.Save_SqlDscServerUpdatePackage_InvalidDestination -f $nativePath
                $exception = New-Exception -Message $message
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSUP0001' -ErrorCategory 'InvalidArgument' -TargetObject $nativePath
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }

            $expectedVersion = $null
            $expectedChecksum = $null
            $downloadUrl = $Url
            if ($KB)
            {
                $release = @(Find-SqlDscServerUpdatePackage -Online -KB $expectedKb -ErrorAction 'Stop')
                if ($release.Count -ne 1)
                {
                    $message = $script:localizedData.Save_SqlDscServerUpdatePackage_UnknownRelease -f $expectedKb
                    $exception = New-Exception -Message $message
                    $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSUP0002' -ErrorCategory 'ObjectNotFound' -TargetObject $expectedKb
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                $expectedVersion = $release[0].Version
                $catalogFile = Get-SqlServerUpdateCatalogFile -KB $expectedKb -ErrorAction 'Stop'
                $downloadUrl = $catalogFile.Url
                $expectedChecksum = $catalogFile.Sha256
            }

            $stagingDirectory = Join-Path -Path $parentPath -ChildPath ([System.Guid]::NewGuid().ToString('N'))
            $stagingCreated = $false
            $operationError = $null
            $savedFile = $null

            try
            {
                $null = [System.IO.Directory]::CreateDirectory($stagingDirectory)
                $stagingCreated = $true
                $stagedFile = Join-Path -Path $stagingDirectory -ChildPath 'Update.exe' -ErrorAction 'Stop'
                $null = Invoke-SqlServerUpdateWebRequest -Uri $downloadUrl -OutFile $stagedFile -Confirm:$false -ErrorAction 'Stop'
                $package = Get-SqlDscServerUpdatePackage -FilePath $stagedFile -ErrorAction 'Stop'

                if (-not $KB)
                {
                    $catalogFile = Get-SqlServerUpdateCatalogFile -KB $package.KB -Url $downloadUrl -Optional -ErrorAction 'Stop'
                    if ($catalogFile)
                    {
                        $expectedChecksum = $catalogFile.Sha256
                    }
                }

                $identityMatches = (-not $expectedKb -or $package.KB -eq $expectedKb) -and
                    (-not $expectedVersion -or $package.Version -eq $expectedVersion)
                if (-not $identityMatches -or
                    -not (Test-SqlServerUpdatePublisher -FilePath $stagedFile -KB $package.KB -Sha256 $expectedChecksum -ErrorAction 'Stop'))
                {
                    $message = $script:localizedData.Save_SqlDscServerUpdatePackage_VerificationFailed -f $source
                    $exception = New-Exception -Message $message
                    $operationError = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSUP0003' -ErrorCategory 'InvalidData' -TargetObject $nativePath
                }
                else
                {
                    $savedFile = [System.IO.FileInfo]::new($nativePath)

                    # Stage beside the destination so both paths are on one
                    # volume and the verified file can replace it atomically.
                    Use-SqlServerUpdatePackageLock -FilePath $nativePath -Confirm:$false -ErrorAction 'Stop' -Operation {
                        if (Test-Path -LiteralPath $nativePath -PathType 'Leaf' -ErrorAction 'Stop')
                        {
                            [System.IO.File]::Replace($stagedFile, $nativePath, [NullString]::Value)
                        }
                        else
                        {
                            [System.IO.File]::Move($stagedFile, $nativePath)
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
                if ($stagingCreated)
                {
                    try
                    {
                        [System.IO.Directory]::Delete($stagingDirectory, $true)
                    }
                    catch
                    {
                        if ($null -eq $operationError)
                        {
                            # Atomic publication succeeded. Report the leftover
                            # directory independently of the verified file.
                            Write-Warning -Message ($script:localizedData.Save_SqlDscServerUpdatePackage_StagingLeft -f $stagingDirectory, $_)
                        }
                        else
                        {
                            $message = $script:localizedData.Save_SqlDscServerUpdatePackage_CleanupFailed -f $operationError, $stagingDirectory, $_
                            $recommendedAction = if ($null -ne $operationError.ErrorDetails)
                            {
                                $operationError.ErrorDetails.RecommendedAction
                            }
                            $operationError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                            $operationError.ErrorDetails.RecommendedAction = $recommendedAction
                        }
                    }
                }
            }

            if ($null -ne $operationError)
            {
                $PSCmdlet.ThrowTerminatingError($operationError)
            }

            return $savedFile
        } -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
