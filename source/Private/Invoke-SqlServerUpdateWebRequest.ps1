<#
    .SYNOPSIS
        Makes an explicit request for SQL Server servicing data.

    .DESCRIPTION
        Uses the PowerShell web cmdlet with HTTPS and basic parsing. It
        enables the required TLS version in Windows PowerShell for the request.

    .PARAMETER Uri
        Specifies the HTTPS endpoint.

    .PARAMETER Body
        Specifies the form data for an optional POST request.

    .PARAMETER OutFile
        Specifies a file path for the response body.

    .PARAMETER Force
        Suppresses confirmation before writing the response to a file.

    .EXAMPLE
        Invoke-SqlServerUpdateWebRequest -Uri 'https://aka.ms/sqlserverbuilds'

    .INPUTS
        None.

    .OUTPUTS
        `Microsoft.PowerShell.Commands.WebResponseObject`

        Returns the response unless the caller specifies an output file.
#>
function Invoke-SqlServerUpdateWebRequest
{
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
    [OutputType([Microsoft.PowerShell.Commands.WebResponseObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Uri]
        $Uri,

        [Parameter()]
        [System.Collections.IDictionary]
        $Body,

        [Parameter()]
        [System.String]
        $OutFile,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    $webParameters = @{
        Uri = $Uri
        UseBasicParsing = $true
        ErrorAction = 'Stop'
        TimeoutSec = 600
        Verbose = $false
        Debug = $false
    }

    if ($null -ne $Body)
    {
        $webParameters['Method'] = 'Post'
        $webParameters['Body'] = $Body
    }

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    if ($OutFile)
    {
        $description = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadDescription -f $Uri.Host, $OutFile
        $confirmation = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadConfirmation -f $OutFile
        $caption = $script:localizedData.Save_SqlDscServerUpdatePackage_DownloadCaption

        if (-not $PSCmdlet.ShouldProcess($description, $confirmation, $caption))
        {
            return
        }

        $webParameters['OutFile'] = $OutFile
    }

    $ProgressPreference = 'SilentlyContinue'
    $previousProtocol = [System.Net.ServicePointManager]::SecurityProtocol
    try
    {
        if ($PSVersionTable.PSEdition -eq 'Desktop')
        {
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
        }

        Invoke-WebRequest @webParameters
    }
    catch
    {
        # Web errors can include the complete URL (including a signed query)
        # or response content. Report only the HTTPS hostname.
        $message = $script:localizedData.Invoke_SqlServerUpdateWebRequest_Failed -f $Uri.Host
        $exception = New-Exception -Message $message
        $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'ISSUWR0001' -ErrorCategory 'ConnectionError' -TargetObject $Uri.Host
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }
    finally
    {
        if ($PSVersionTable.PSEdition -eq 'Desktop')
        {
            [System.Net.ServicePointManager]::SecurityProtocol = $previousProtocol
        }
    }
}
