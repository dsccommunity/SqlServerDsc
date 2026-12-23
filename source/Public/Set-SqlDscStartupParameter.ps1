<#
    .SYNOPSIS
        Sets startup parameters on a Database Engine instance.

    .DESCRIPTION
        Sets the trace flags on a Database Engine instance. SqlServerDsc
        uses SQL Server Management Objects (SMO) to apply the changes.

        Do not change startup parameters from another process during this update.
        Wait until this command finishes before you use another tool or script
        to change startup parameters for the same instance.

        See NOTES for a known issue with the log file path and how the
        command corrects it.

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
        The command checks the path to the master database log file (-l) in
        the Windows registry. An invisible character (a null terminator) marks
        the end of the path. Without it, SQL Server tools can show extra
        characters after the file name.

        In the integration tests, SqlServerDsc passed the correct path to SMO,
        but the null terminator sometimes disappeared during Service.Alter().
        The likely cause is how the SQL Server WMI provider saves the startup
        parameters, although tests have not confirmed this.

        If only the null terminator is lost during the update, the command
        repairs the registry value automatically. It checks that the path
        has not changed, writes the original path with the null terminator,
        and verifies the result.

        The time between the check and the write varies. If another tool
        changes the path during that time, the command can overwrite the new
        path without warning.

        For remote instances, the registry check requires Remote Registry
        access with the current credentials. If the command cannot open the
        registry or the SMO connection uses separate credentials, the command
        shows a warning. It updates the trace flags without checking or
        repairing the registry value. Run the command on the target to enable
        the check.

    .LINK
        https://github.com/dsccommunity/SqlServerDsc/issues/2531

    .LINK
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
        $ServerName = (Get-ComputerName -ErrorAction 'Stop'),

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
        try
        {
            Assert-ElevatedUser -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($Force.IsPresent -and -not $Confirm)
        {
            $ConfirmPreference = 'None'
        }
    }

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'ByServiceObject')
        {
            try
            {
                $ServiceObject | Assert-ManagedServiceType -ServiceType 'DatabaseEngine' -ErrorAction 'Stop'
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            $InstanceName = $ServiceObject.Name -replace '^MSSQL\$'
        }

        if ($PSCmdlet.ParameterSetName -eq 'ByServerName')
        {
            $getSqlDscManagedComputerServiceParameters = @{
                ServerName   = $ServerName
                InstanceName = $InstanceName
                ServiceType  = 'DatabaseEngine'
                ErrorAction  = 'Stop'
            }

            try
            {
                $ServiceObject = Get-SqlDscManagedComputerService @getSqlDscManagedComputerServiceParameters
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            if (-not $ServiceObject)
            {
                $writeErrorParameters = @{
                    Message      = $script:localizedData.StartupParameter_Set_FailedToFindServiceObject
                    Category     = 'InvalidOperation'
                    ErrorId      = 'SSDSP0002' # CSpell: disable-line
                    TargetObject = $InstanceName
                }

                Write-Error @writeErrorParameters
                return
            }
        }

        if ($ServiceObject)
        {
            $descriptionMessage = $script:localizedData.StartupParameter_Set_ShouldProcessVerboseDescription -f $InstanceName
            $confirmationMessage = $script:localizedData.StartupParameter_Set_ShouldProcessVerboseWarning -f $InstanceName
            $captionMessage = $script:localizedData.StartupParameter_Set_ShouldProcessCaption

            if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
            {
                try
                {
                    $registry = Get-StartupLogRegistry -ServiceObject $ServiceObject -ErrorAction 'Stop'
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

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
                                (New-ErrorRecord -Exception $exception -ErrorId 'SSDSP0003' -ErrorCategory 'InvalidData' -TargetObject $ServiceObject)
                            )
                        }
                    }

                    $startupParameters = [StartupParameters]::Parse($ServiceObject.StartupParameters)
                    if ($registry -and ($startupParameters.LogFilePath.Count -ne 1 -or
                        -not [System.String]::Equals($before.Value, ('-l' + $startupParameters.LogFilePath[0]), 'Ordinal')))
                    {
                        $exception = New-Exception -Message $script:localizedData.StartupParameter_Set_InvalidLog
                        $PSCmdlet.ThrowTerminatingError(
                            (New-ErrorRecord -Exception $exception -ErrorId 'SSDSP0003' -ErrorCategory 'InvalidData' -TargetObject $ServiceObject)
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
                                (New-ErrorRecord -Exception $verificationError -ErrorId 'SSDSP0004' -ErrorCategory 'InvalidData' -TargetObject $ServiceObject)
                            )
                        }
                    }
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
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
