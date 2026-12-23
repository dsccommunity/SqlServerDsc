<#
    .SYNOPSIS
        Get SQL Server setup bootstrap log.

    .DESCRIPTION
        This command retrieves the SQL Server setup bootstrap log (Summary.txt)
        from the most recent setup operation. The log is typically located in
        the Setup Bootstrap\Log directory under the SQL Server installation path.

        This command is useful for diagnosing SQL Server setup failures or
        understanding what occurred during the installation, upgrade, or rebuild
        operations.

    .PARAMETER Path
        Specifies the root SQL Server installation path to search for the setup log
        file. Defaults to 'C:\Program Files\Microsoft SQL Server'.

    .EXAMPLE
        Get-SqlDscSetupLog

        Retrieves the most recent SQL Server setup log from the default location.

    .EXAMPLE
        Get-SqlDscSetupLog -Path 'D:\SQLServer'

        Retrieves the most recent SQL Server setup log from a custom installation path.

    .EXAMPLE
        Get-SqlDscSetupLog -Verbose | Select-String -Pattern 'Error'

        Retrieves the setup log and filters for lines containing 'Error'.

    .INPUTS
        None. This command does not accept pipeline input.

    .OUTPUTS
        `System.String[]`

        Returns the content of the setup log file. Emits no output if the search
        completes without finding a setup log file.
#>
function Get-SqlDscSetupLog
{
    [CmdletBinding()]
    [OutputType([System.String[]])]
    param
    (
        [Parameter()]
        [System.String]
        $Path = 'C:\Program Files\Microsoft SQL Server'
    )

    $setupLogFileName = 'Summary.txt'

    Write-Verbose -Message ($script:localizedData.Get_SqlDscSetupLog_SearchingForFile -f $setupLogFileName, $Path)

    # Check if the path exists before attempting to search for files
    try
    {
        if (-not (Test-Path -Path $Path -PathType 'Container' -ErrorAction 'Stop'))
        {
            $writeErrorParameters = @{
                Message      = $script:localizedData.Get_SqlDscSetupLog_PathNotFound -f $Path
                Category     = 'ObjectNotFound'
                ErrorId      = 'GSDSL0006'
                TargetObject = $Path
            }

            Write-Error @writeErrorParameters

            return
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    <#
        Find the most recent Summary.txt file from Setup Bootstrap\Log directories.
        Summary.txt is the standard SQL Server setup diagnostic log that records the outcome
        of installation, upgrade, or rebuild operations. Both the 'Summary.txt' filename and
        'Setup Bootstrap\Log' directory pattern are hardcoded as they are fixed SQL Server
        structures and should not be user-configurable. The -Path parameter allows users to
        specify the root search path for cases where SQL Server is installed in non-standard locations.
    #>
    try
    {
        $summaryFile = Get-ChildItem -Path $Path -Filter $setupLogFileName -Recurse -ErrorAction 'Stop' |
            Where-Object -FilterScript { $_.FullName -match '\\Setup Bootstrap\\Log\\' } |
            Sort-Object -Property 'LastWriteTime' -Descending |
            Select-Object -First 1
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    $output = @()

    if ($summaryFile)
    {
        Write-Verbose -Message ($script:localizedData.Get_SqlDscSetupLog_FileFound -f $summaryFile.FullName)

        $output += $script:localizedData.Get_SqlDscSetupLog_Header -f $setupLogFileName, $summaryFile.FullName
        try
        {
            $output += Get-Content -Path $summaryFile.FullName -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        $output += $script:localizedData.Get_SqlDscSetupLog_Footer -f $setupLogFileName

        return $output
    }
    else
    {
        Write-Verbose -Message ($script:localizedData.Get_SqlDscSetupLog_FileNotFound -f $setupLogFileName)

        return
    }
}
