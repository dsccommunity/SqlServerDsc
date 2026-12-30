<#
    .SYNOPSIS
        Downloads SQL Server media from a provided URL and saves the downloaded
        media file to the specified file path

    .DESCRIPTION
        The Save-SqlDscSqlServerMediaFile function downloads SQL Server media from a
        provided URL and saves the downloaded media file to the specified file path.

        If the URL ends with ".exe", it is treated as an executable that downloads
        an ISO. If it doesn't, it is treated as a direct link to an ISO.

    .PARAMETER Url
        The URL of the SQL Server media to download.

    .PARAMETER DestinationPath
        The file path where the downloaded media file should be saved.

    .PARAMETER FileName
        The file name of the downloaded media file. The default is media.iso.
        For an executable URL with SkipExecution, the default is media.exe.

    .PARAMETER Language
        The language parameter specifies the language of the downloaded iso. This
        parameter is only used when the provided URL is an executable file. Defaults
        to 'en-US' if not provided.

    .PARAMETER Quiet
        Disables verbose progress output during the download process.

    .PARAMETER Force
        Forces the download of the media file even if the file already exists at the
        specified destination path.

    .PARAMETER SkipExecution
        Downloads the executable file without starting it when the URL ends
        in .exe. The command sets the extension of FileName to .exe.

    .EXAMPLE
        Save-SqlDscSqlServerMediaFile -Url 'https://download.microsoft.com/download/c/c/9/cc9c6797-383c-4b24-8920-dc057c1de9d3/SQL2022-SSEI-Dev.exe' -DestinationPath 'C:\path\to\destination'

        This downloads the SQL Server 2022 media and saves it to the specified destination path.

    .EXAMPLE
        Save-SqlDscSqlServerMediaFile -Url 'https://download.microsoft.com/download/c/c/9/cc9c6797-383c-4b24-8920-dc057c1de9d3/SQL2022-SSEI-Dev.exe' -DestinationPath 'C:\path\to\destination' -SkipExecution

        This downloads the SQL Server 2022 installer executable but does not execute it to extract the ISO.

    .EXAMPLE
        Save-SqlDscSqlServerMediaFile -Url 'https://download.microsoft.com/download/d/a/2/da259851-b941-459d-989c-54a18a5d44dd/SQL2019-SSEI-Dev.exe' -DestinationPath 'C:\path\to\destination'

        This downloads the SQL Server 2019 media and saves it to the specified destination path.

    .EXAMPLE
        Save-SqlDscSqlServerMediaFile -Url 'https://download.microsoft.com/download/E/F/2/EF23C21D-7860-4F05-88CE-39AA114B014B/SQLServer2017-x64-ENU.iso' -DestinationPath 'C:\path\to\destination'

        This downloads the SQL Server 2017 media and saves it to the specified destination path.

    .EXAMPLE
        Save-SqlDscSqlServerMediaFile -Url 'https://download.microsoft.com/download/9/0/7/907AD35F-9F9C-43A5-9789-52470555DB90/ENU/SQLServer2016SP1-FullSlipstream-x64-ENU.iso' -DestinationPath 'C:\path\to\destination'

        This downloads the SQL Server 2016 media and saves it to the specified destination path.

    .INPUTS
        None.

    .OUTPUTS
        `System.IO.FileInfo`

        Returns a FileInfo object representing the downloaded media file.
#>
function Save-SqlDscSqlServerMediaFile
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([System.IO.FileInfo])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Url,

        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo]
        [ValidateScript({ Test-Path -LiteralPath $_ -PathType 'Container' -ErrorAction 'Stop' })]
        $DestinationPath,

        [Parameter()]
        [System.String]
        $FileName = 'media.iso',

        [Parameter()]
        # Supported by SQL Server version 2019 and 2022.
        [ValidateSet('zh-CN', 'zh-TW', 'en-US', 'fr-FR', 'de-DE', 'it-IT', 'ja-JP', 'ko-KR', 'pt-BR', 'ru-RU', 'es-ES')]
        [System.String]
        $Language = 'en-US',

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Quiet,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $SkipExecution
    )

    if ($Force.IsPresent -and -not $Confirm)
    {
        $ConfirmPreference = 'None'
    }

    $isExecutable = $Url -match '\.exe$'
    $extractMedia = $isExecutable -and -not $SkipExecution

    try
    {
        $destinationFilePath = Join-Path -Path $DestinationPath -ChildPath $FileName -ErrorAction 'Stop'

        if ($isExecutable -and $SkipExecution)
        {
            $destinationFilePath = [System.IO.Path]::ChangeExtension($destinationFilePath, 'exe')
        }

        $destinationExists = Test-Path -LiteralPath $destinationFilePath -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($destinationExists)
    {
        $descriptionMessage = $script:localizedData.SqlServerMediaFile_Save_ShouldProcessVerboseDescription -f $destinationFilePath
        $confirmationMessage = $script:localizedData.SqlServerMediaFile_Save_ShouldProcessVerboseWarning -f $destinationFilePath
        $captionMessage = $script:localizedData.SqlServerMediaFile_Save_ShouldProcessCaption
    }
    else
    {
        # Use PowerShell's localized confirmation prompt for a new download.
        $descriptionMessage = $script:localizedData.SqlServerMediaFile_Save_DownloadingInformation -f $destinationFilePath
        $confirmationMessage = [System.String]::Empty
        $captionMessage = [System.String]::Empty
    }

    if (-not $PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
    {
        return
    }

    if ($destinationExists)
    {
        try
        {
            Remove-Item -LiteralPath $destinationFilePath -Force -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }

    if ($Quiet.IsPresent)
    {
        $ProgressPreference = 'SilentlyContinue'
    }

    $stagingDirectory = $null
    $operationError = $null
    try
    {
        # Keep partial downloads and extracted files out of the destination file path.
        $stagingName = [System.Guid]::NewGuid().ToString()
        $stagingPath = Join-Path -Path $DestinationPath -ChildPath $stagingName -ErrorAction 'Stop'
        $stagingDirectory = New-Item -Path $stagingPath -ItemType 'Directory' -ErrorAction 'Stop'
        $downloadName = 'media.download'

        if ($extractMedia)
        {
            $downloadName = 'media.exe'
        }

        $downloadPath = Join-Path -Path $stagingDirectory.FullName -ChildPath $downloadName -ErrorAction 'Stop'
        Write-Verbose -Message ($script:localizedData.SqlServerMediaFile_Save_DownloadingInformation -f $destinationFilePath)

        $previousProtocol = [System.Net.ServicePointManager]::SecurityProtocol
        try
        {
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
            # The web cmdlet can include a signed URL in diagnostic output.
            $requestOptions = @{}
            if ($env:DSC_TRACE_LEVEL)
            {
                $requestOptions.Verbose = $false
                $requestOptions.Debug = $false
            }

            $null = Invoke-WebRequest -Uri $Url -OutFile $downloadPath -UseBasicParsing @requestOptions -ErrorAction 'Stop'
        }
        finally
        {
            [System.Net.ServicePointManager]::SecurityProtocol = $previousProtocol
        }

        $stagedMediaPath = $downloadPath

        if ($extractMedia)
        {
            Write-Verbose -Message $script:localizedData.SqlServerMediaFile_Save_IsExecutable

            $progressArgument = '/HideProgressBar'

            if ($VerbosePreference -ne 'SilentlyContinue')
            {
                $progressArgument = '/Verbose'
            }

            $executableArguments = @(
                '/Quiet'
                $progressArgument
                '/Action=Download'
                "/Language=$Language"
                '/MediaType=ISO'
                ('/MediaPath="{0}"' -f $stagingDirectory.FullName)
            )

            $processParameters = @{
                FilePath     = $downloadPath
                ArgumentList = $executableArguments -join ' '
                Wait         = $true
                PassThru     = $true
                ErrorAction  = 'Stop'
            }

            $downloadProcess = Start-Process @processParameters
            $exitCode = $null

            if ($null -ne $downloadProcess)
            {
                $exitCode = $downloadProcess.ExitCode
            }

            if ($null -eq $exitCode -or $exitCode -ne 0)
            {
                $message = $script:localizedData.Save_SqlDscSqlServerMediaFile_DownloaderExitFailed -f $exitCode
                $exception = New-Exception -Message $message
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSM0003' -ErrorCategory 'InvalidResult' -TargetObject $downloadPath
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }

            $isoFiles = @(
                Get-ChildItem -LiteralPath $stagingDirectory.FullName -File -Force -ErrorAction 'Stop' |
                    Where-Object -Property Extension -EQ '.iso'
            )

            if ($isoFiles.Count -eq 0)
            {
                $message = $script:localizedData.Save_SqlDscSqlServerMediaFile_NoIsoFoundAfterDownload -f
                    $stagingDirectory.FullName
                $exception = [System.IO.FileNotFoundException]::new($message, "$($stagingDirectory.FullName)/*.iso")
                $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSM0004' -ErrorCategory 'ObjectNotFound' -TargetObject $DestinationPath
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }

            if ($isoFiles.Count -gt 1)
            {
                $message = $script:localizedData.Save_SqlDscSqlServerMediaFile_MultipleFilesFoundAfterDownload
                $exception = [Microsoft.PowerShell.Commands.WriteErrorException]::new($message)
                $operationError = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSM0002' -ErrorCategory 'InvalidOperation' -TargetObject $DestinationPath
            }
            else
            {
                $isoFile = $isoFiles[0]
                Write-Verbose -Message ($script:localizedData.SqlServerMediaFile_Save_RenamingFile -f $isoFile.Name, $FileName)
                $stagedMediaPath = $isoFile.FullName
            }
        }

        if ($null -eq $operationError)
        {
            Move-Item -LiteralPath $stagedMediaPath -Destination $destinationFilePath -ErrorAction 'Stop'
            $downloadedFile = Get-Item -LiteralPath $destinationFilePath -ErrorAction 'Stop'
        }
    }
    catch
    {
        $operationError = $_
    }
    finally
    {
        if ($null -ne $stagingDirectory)
        {
            try
            {
                Remove-Item -LiteralPath $stagingDirectory.FullName -Recurse -Force -ErrorAction 'Stop'
            }
            catch
            {
                if ($null -eq $operationError)
                {
                    $operationError = $_
                }
                else
                {
                    $message = $script:localizedData.Save_SqlDscSqlServerMediaFile_CleanupFailed -f
                        $operationError, $stagingDirectory.FullName, $_
                    $details = [System.Management.Automation.ErrorDetails]::new($message)

                    if ($null -ne $operationError.ErrorDetails)
                    {
                        $details.RecommendedAction = $operationError.ErrorDetails.RecommendedAction
                    }

                    $operationError.ErrorDetails = $details
                }
            }
        }
    }

    if ($null -ne $operationError)
    {
        if ($operationError.FullyQualifiedErrorId -eq 'SSDSSM0002')
        {
            Write-Error -ErrorRecord $operationError
            return
        }

        $PSCmdlet.ThrowTerminatingError($operationError)
    }

    return $downloadedFile
}
