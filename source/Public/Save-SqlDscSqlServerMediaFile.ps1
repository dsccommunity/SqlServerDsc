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
        The file name of the downloaded media file. Defaults to media.iso if not
        provided.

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
        When specified, and the URL points to an executable (.exe), the function will
        download the executable file without executing it. The file will be saved using
        the provided FileName parameter.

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
        [ValidateScript({ Test-Path -Path $_ -PathType 'Container' -ErrorAction 'Stop' })]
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

    try
    {
        $destinationFilePath = Join-Path -Path $DestinationPath -ChildPath $FileName -ErrorAction 'Stop'
        $destinationExists = Test-Path -Path $destinationFilePath -ErrorAction 'Stop'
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
        $descriptionMessage = $script:localizedData.SqlServerMediaFile_Save_DownloadingInformation -f $Url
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
            Remove-Item -Path $destinationFilePath -Force -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }

    $isExecutable = $false

    if ($Url -match '\.exe$')
    {
        $isExecutable = $true

        # Change the file extension of the destination file path to .exe
        $destinationExecutableFilePath = [System.IO.Path]::ChangeExtension($destinationFilePath, 'exe')

        $downloadedFilePath = $destinationExecutableFilePath
    }
    else
    {
        $downloadedFilePath = $destinationFilePath
    }

    if ($Quiet.IsPresent)
    {
        $ProgressPreference = 'SilentlyContinue'
    }

    Write-Verbose -Message ($script:localizedData.SqlServerMediaFile_Save_DownloadingInformation -f $Url)

    $previousProtocol = [System.Net.ServicePointManager]::SecurityProtocol
    try
    {
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
        $null = Invoke-WebRequest -Uri $Url -OutFile $downloadedFilePath -UseBasicParsing -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
    finally
    {
        [System.Net.ServicePointManager]::SecurityProtocol = $previousProtocol
    }

    if ($isExecutable -and -not $SkipExecution)
    {
        Write-Verbose -Message $script:localizedData.SqlServerMediaFile_Save_IsExecutable

        $executableArguments = @(
            '/Quiet'
        )

        if ($VerbosePreference -eq 'SilentlyContinue')
        {
            $executableArguments += @(
                '/HideProgressBar'
            )
        }
        else
        {
            $executableArguments += @(
                '/Verbose'
            )
        }

        $executableArguments += @(
            '/Action=Download',
            "/Language=$Language",
            '/MediaType=ISO',
            "/MediaPath=$destinationPath"
        )

        $startProcessArgumentList = $executableArguments -join ' '

        # Download ISO media using the downloaded executable.
        try
        {
            $downloadProcess = Start-Process -FilePath $destinationExecutableFilePath -ArgumentList $startProcessArgumentList -Wait -PassThru -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($null -eq $downloadProcess -or $downloadProcess.ExitCode -ne 0)
        {
            $message = $script:localizedData.SetupAction_SetupExitMessage -f $downloadProcess.ExitCode
            $exception = New-Exception -Message $message
            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSM0003' -ErrorCategory 'InvalidResult' -TargetObject $destinationExecutableFilePath
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        Write-Verbose -Message $script:localizedData.SqlServerMediaFile_Save_RemovingExecutable

        # Remove the downloaded executable.
        try
        {
            Remove-Item -Path $destinationExecutableFilePath -Force -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        # Get all the iso files in the destination path and if there are more than one throw an error.
        try
        {
            $isoFile = Get-Item -Path "$DestinationPath/*.iso" -Force -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if (-not $isoFile)
        {
            $exception = [System.IO.FileNotFoundException]::new($null, "$DestinationPath/*.iso")
            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'SSDSSM0004' -ErrorCategory 'ObjectNotFound' -TargetObject $DestinationPath
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        if ($isoFile.Count -gt 1)
        {
            $writeErrorParameters = @{
                Message      = $script:localizedData.SqlServerMediaFile_Save_MultipleFilesFoundAfterDownload
                Category     = 'InvalidOperation'
                ErrorId      = 'SSDSSM0002' # CSpell: disable-line
                TargetObject = $DestinationPath
            }

            Write-Error @writeErrorParameters
            return
        }

        Write-Verbose -Message ($script:localizedData.SqlServerMediaFile_Save_RenamingFile -f $isoFile.Name, $FileName)

        # Rename the iso file in the destination path.
        try
        {
            Rename-Item -LiteralPath $isoFile.FullName -NewName $FileName -Force -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        $downloadedFilePath = $destinationFilePath
    }

    try
    {
        return (Get-Item -LiteralPath $downloadedFilePath -ErrorAction 'Stop')
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
