<#
    .SYNOPSIS
        Sets startup parameters on a Database Engine instance.

    .DESCRIPTION
        Sets the trace flags on a Database Engine instance. The command checks
        that the startup log file argument retains its null terminator.

        Do not change startup parameters from another process during this update.
        A repair can overwrite a change made between the last check and the write.

        For remote instances, the check requires Remote Registry access with
        the current credentials. If the registry cannot be opened or the SMO
        connection uses separate credentials, the command warns and continues
        with the SMO update. Run the command on the target to enable the check.

    .PARAMETER ServiceObject
        Specifies the Service object on which to set the startup parameters.

    .PARAMETER ServerName
        Specifies the server name where the instance exist.

    .PARAMETER InstanceName
       Specifies the instance name on which to set the startup parameters.

    .PARAMETER TraceFlag
        Specifies the trace flags to set.

    .PARAMETER InternalTraceFlag
        Specifies the internal trace flags to set.

        From the [Database Engine Service Startup Options](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/database-engine-service-startup-options)
        documentation: "...this sets other internal trace flags that are required
        only by SQL Server support engineers."

    .PARAMETER Force
        Specifies that the startup parameters should be set without any confirmation.

    .EXAMPLE
        Set-SqlDscStartupParameter -TraceFlag 4199

        Replaces the trace flags with 4199 on the Database Engine default instance
        on the server where the command in run.

    .EXAMPLE
        $serviceObject = Get-SqlDscManagedComputerService -ServiceType 'DatabaseEngine'
        Set-SqlDscStartupParameter -ServiceObject $serviceObject -TraceFlag 4199

        Replaces the trace flags with 4199 on the Database Engine default instance
        on the server where the command in run.

    .EXAMPLE
        Set-SqlDscStartupParameter -InstanceName 'SQL2022' -TraceFlag @()

        Removes all the trace flags from the Database Engine instance 'SQL2022'
        on the server where the command in run.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Wmi.Service`

        Accepts input via the pipeline.

    .OUTPUTS
        None.

        This command does not generate any output.

    .NOTES
        This command should support setting the values according to this documentation:
        https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/database-engine-service-startup-options
#>
function Set-SqlDscStartupParameter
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
        $ServerName = (Get-ComputerName),

        [Parameter(ParameterSetName = 'ByServerName')]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $InstanceName = 'MSSQLSERVER',

        [Parameter()]
        [AllowEmptyCollection()]
        [System.UInt32[]]
        $TraceFlag,

        [Parameter()]
        [AllowEmptyCollection()]
        [System.UInt32[]]
        $InternalTraceFlag,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    begin
    {
        $originalErrorActionPreference = $ErrorActionPreference

        $ErrorActionPreference = 'Stop'

        Assert-ElevatedUser -ErrorAction 'Stop'

        $ErrorActionPreference = $originalErrorActionPreference

        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }
    }

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'ByServiceObject')
        {
            $ServiceObject | Assert-ManagedServiceType -ServiceType 'DatabaseEngine'

            $InstanceName = $ServiceObject.Name -replace '^MSSQL\$'
        }

        if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
        {
            $getSqlDscManagedComputerServiceParameters = @{
                ServerName   = $ServerName
                InstanceName = $InstanceName
                ServiceType  = 'DatabaseEngine'
                ErrorAction  = 'SilentlyContinue'
            }

            $ServiceObject = Get-SqlDscManagedComputerService @getSqlDscManagedComputerServiceParameters

            if (-not $ServiceObject)
            {
                $writeErrorParameters = @{
                    Message      = $script:localizedData.StartupParameter_Set_FailedToFindServiceObject
                    Category     = 'InvalidOperation'
                    ErrorId      = 'SSDSP0002' # CSpell: disable-line
                    TargetObject = $ServiceObject
                }

                Write-Error @writeErrorParameters
            }
        }

        if ($ServiceObject)
        {
            $verboseDescriptionMessage = $script:localizedData.StartupParameter_Set_ShouldProcessVerboseDescription -f $InstanceName
            $verboseWarningMessage = $script:localizedData.StartupParameter_Set_ShouldProcessVerboseWarning -f $InstanceName
            $captionMessage = $script:localizedData.StartupParameter_Set_ShouldProcessCaption

            if ($PSCmdlet.ShouldProcess($verboseDescriptionMessage, $verboseWarningMessage, $captionMessage))
            {
                $ErrorActionPreference = 'Stop'
                $registry = Get-StartupLogRegistry -ServiceObject $ServiceObject -ErrorAction 'Stop'
                $ErrorActionPreference = $originalErrorActionPreference

                try
                {
                    # Check the stored value before SMO reads a potentially unterminated string (#2531).
                    if ($registry)
                    {
                        $before = $registry.Read()
                        if (-not $before.Terminated)
                        {
                            $exception = New-Exception -Message $script:localizedData.StartupParameter_Set_InvalidLog
                            $PSCmdlet.ThrowTerminatingError(
                                (New-ErrorRecord -Exception $exception -ErrorId 'SSDSP0003' -ErrorCategory 'InvalidData')
                            )
                        }
                    }

                    $startupParameters = [StartupParameters]::Parse($ServiceObject.StartupParameters)
                    if ($registry -and ($startupParameters.LogFilePath.Count -ne 1 -or
                        -not [System.String]::Equals($before.Value, ('-l' + $startupParameters.LogFilePath[0]), 'Ordinal')))
                    {
                        $exception = New-Exception -Message $script:localizedData.StartupParameter_Set_InvalidLog
                        $PSCmdlet.ThrowTerminatingError(
                            (New-ErrorRecord -Exception $exception -ErrorId 'SSDSP0003' -ErrorCategory 'InvalidData')
                        )
                    }

                    if ($PSBoundParameters.ContainsKey('TraceFlag'))
                    {
                        $startupParameters.TraceFlag = $TraceFlag
                    }

                    if ($PSBoundParameters.ContainsKey('InternalTraceFlag'))
                    {
                        $startupParameters.InternalTraceFlag = $InternalTraceFlag
                    }

                    $ServiceObject.StartupParameters = $startupParameters.ToString()
                    $ServiceObject.Alter()

                    # Alter() can drop the final UTF-16 NUL. Only restore an otherwise identical -l value (#2531).
                    if ($registry)
                    {
                        $verificationError = $null
                        try
                        {
                            $after = $registry.Read()
                            if (-not $after.Terminated -and [System.String]::Equals($before.Value, $after.Value, 'Ordinal'))
                            {
                                $registry.RestoreTerminator($before.Value)
                                $after = $registry.Read()
                            }

                            if (-not $after.Terminated -or -not [System.String]::Equals($before.Value, $after.Value, 'Ordinal'))
                            {
                                $verificationError = New-Exception -Message $script:localizedData.StartupParameter_Set_LogVerificationFailed
                            }
                        }
                        catch
                        {
                            $message = $script:localizedData.StartupParameter_Set_LogVerificationFailed
                            $verificationError = New-Exception -Message $message -ErrorRecord $_
                        }

                        if ($verificationError)
                        {
                            $PSCmdlet.ThrowTerminatingError(
                                (New-ErrorRecord -Exception $verificationError -ErrorId 'SSDSP0004' -ErrorCategory 'InvalidData')
                            )
                        }
                    }
                }
                finally
                {
                    if ($registry)
                    {
                        $registry.Dispose()
                    }
                }
            }
        }
    }
}
