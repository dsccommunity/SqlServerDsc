<#
    .SYNOPSIS
        Read the Database Mail logging level.

    .DESCRIPTION
        Get the instance-wide logging level for Database Mail.

    .PARAMETER ServerObject
        Supply a connection from Connect-SqlDscDatabaseEngine.

    .INPUTS
        `Microsoft.SqlServer.Management.Smo.Server`

        Supply a connection from Connect-SqlDscDatabaseEngine.

    .OUTPUTS
        `System.String`

        Returns Normal, Extended or Verbose.

    .EXAMPLE
        $server = Connect-SqlDscDatabaseEngine -InstanceName 'Finance'
        Get-SqlDscMailConfiguration -ServerObject $server

        Read the current logging level.
#>
function Get-SqlDscMailConfiguration
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [Microsoft.SqlServer.Management.Smo.Server]
        $ServerObject
    )

    process
    {
        try
        {
            $values = $ServerObject.Mail.ConfigurationValues
            $values.Refresh()
            $setting = $values.get_Item('LoggingLevel')
            $setting.Refresh()
            $level = [System.Int32] $setting.Value
        }
        catch
        {
            $PSCmdlet.WriteError($_)
            return
        }

        if ($level -lt 1 -or $level -gt 3)
        {
            $errorParameters = @{
                Exception     = New-Exception -Message ($script:localizedData.Get_SqlDscMailConfiguration_InvalidLevel -f $level)
                ErrorId       = 'GSDMC0001'
                ErrorCategory = 'InvalidData'
                TargetObject  = $level
            }

            $PSCmdlet.WriteError((New-ErrorRecord @errorParameters))
            return
        }

        return @('Normal', 'Extended', 'Verbose')[$level - 1]
    }
}
