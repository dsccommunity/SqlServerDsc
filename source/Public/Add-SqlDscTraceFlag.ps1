<#
    .SYNOPSIS
        Add trace flags to a Database Engine instance.

    .DESCRIPTION
        Add trace flags on a Database Engine instance, keeping any trace flags
        currently set.

    .PARAMETER ServiceObject
        Specifies the Service object on which to add the trace flags.

    .PARAMETER ServerName
        Specifies the server name where the instance exist.

    .PARAMETER InstanceName
       Specifies the instance name on which to add the trace flags.

    .PARAMETER TraceFlag
        Specifies the trace flags to add.

    .PARAMETER Force
        Specifies that the trace flag should be added without any confirmation.

    .EXAMPLE
        Add-SqlDscTraceFlag -TraceFlag 4199

        Adds the trace flag 4199 on the Database Engine default instance
        on the server where the command in run.

    .EXAMPLE
        $serviceObject = Get-SqlDscManagedComputerService -ServiceType 'DatabaseEngine'
        Add-SqlDscTraceFlag -ServiceObject $serviceObject -TraceFlag 4199

        Adds the trace flag 4199 on the Database Engine default instance
        on the server where the command in run.

    .EXAMPLE
        Add-SqlDscTraceFlag -InstanceName 'SQL2022' -TraceFlag 4199,3226

        Adds the trace flags 4199 and 3226 on the Database Engine instance
        'SQL2022' on the server where the command in run.

    .EXAMPLE
        $serviceObject = Get-SqlDscManagedComputerService -ServiceType 'DatabaseEngine' -InstanceName 'SQL2022'
        Add-SqlDscTraceFlag -ServiceObject $serviceObject -TraceFlag 4199,3226

        Adds the trace flags 4199 and 3226 on the Database Engine instance
        'SQL2022' on the server where the command in run.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.Service`

        Accepts a SQL Server managed service object via the pipeline.

    .OUTPUTS
        None.
#>
function Add-SqlDscTraceFlag
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('UseSyntacticallyCorrectExamples', '', Justification = 'Because the rule does not yet support parsing the code when a parameter type is not available. The ScriptAnalyzer rule UseSyntacticallyCorrectExamples will always error in the editor due to https://github.com/indented-automation/Indented.ScriptAnalyzerRules/issues/8.')]
    [OutputType()]
    [CmdletBinding(DefaultParameterSetName = 'ByServerName', SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param
    (
        [Parameter(ParameterSetName = 'ByServiceObject', Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Wmi.Service]
        $ServiceObject,

        [Parameter(ParameterSetName = 'ByServerName')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ServerName = (Get-ComputerName -ErrorAction 'Stop'),

        [Parameter(ParameterSetName = 'ByServerName')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $InstanceName = 'MSSQLSERVER',

        [Parameter(Mandatory = $true)]
        [ValidateRange(1, [System.UInt32]::MaxValue)]
        [System.UInt32[]]
        $TraceFlag,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    begin
    {
        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }
    }

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'ByServiceObject')
        {
            $InstanceName = $ServiceObject.Name -replace '^MSSQL\$'
        }

        # Copy $PSBoundParameters to keep it intact.
        try
        {
            $getSqlDscTraceFlagParameters = Remove-CommonParameter -Hashtable $PSBoundParameters -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        # Remove parameters that Get-SqlDscTraceFlag does not have/support.
        @('Force', 'TraceFlag') |
            ForEach-Object -Process {
                $getSqlDscTraceFlagParameters.Remove($_)
            }

        try
        {
            $currentTraceFlags = Get-SqlDscTraceFlag @getSqlDscTraceFlagParameters -ErrorAction 'Stop'
        }
        catch
        {
            if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            $PSCmdlet.WriteError($_)
            return
        }

        # Normalize current trace flags: sort uniquely.
        # Get-SqlDscTraceFlag already filters out nulls and zeros, and returns [UInt32[]].
        $normalizedCurrentTraceFlags = $currentTraceFlags | Sort-Object -Unique

        # Ensure $normalizedCurrentTraceFlags is an empty array if no trace flags exist.
        if ($null -eq $normalizedCurrentTraceFlags)
        {
            $normalizedCurrentTraceFlags = [System.UInt32[]] @()
        }

        # Normalize input trace flags: sort uniquely.
        # Parameter type [System.UInt32[]] with ValidateRange already ensures non-null values and valid range.
        $normalizedInputTraceFlags = $TraceFlag | Sort-Object -Unique

        # Combine normalized current and input trace flags to get the desired state
        $desiredTraceFlags = [System.UInt32[]] @(
            $normalizedCurrentTraceFlags
            $normalizedInputTraceFlags
        ) |
            Sort-Object -Unique

        # Compare normalized current and desired trace flags to determine if there's an effective change
        try
        {
            $compareResult = Compare-Object -ReferenceObject $normalizedCurrentTraceFlags -DifferenceObject $desiredTraceFlags -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($compareResult)
        {
            $descriptionMessage = $script:localizedData.TraceFlag_Add_ShouldProcessVerboseDescription -f $InstanceName, ($desiredTraceFlags -join ', ')
            $confirmationMessage = $script:localizedData.TraceFlag_Add_ShouldProcessVerboseWarning -f $InstanceName
            $captionMessage = $script:localizedData.TraceFlag_Add_ShouldProcessCaption

            if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
            {
                # Copy $PSBoundParameters to keep it intact.
                try
                {
                    $setSqlDscTraceFlagParameters = Remove-CommonParameter -Hashtable $PSBoundParameters -ErrorAction 'Stop'
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

                $setSqlDscTraceFlagParameters.TraceFlag = $desiredTraceFlags

                try
                {
                    Set-SqlDscTraceFlag @setSqlDscTraceFlagParameters -ErrorAction 'Stop'
                }
                catch
                {
                    if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
                    {
                        $PSCmdlet.ThrowTerminatingError($_)
                    }

                    $PSCmdlet.WriteError($_)
                    return
                }
            }
        }
    }
}
