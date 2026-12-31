<#
    .SYNOPSIS
        Identifies an export failure with a localized message safe to report.

    .DESCRIPTION
        Use this exception for export validation errors that contain no
        principal names, connection inputs, or original SQL Server errors.
#>
class SqlResourceExportException : System.InvalidOperationException
{
    SqlResourceExportException([System.String] $message) : base ($message)
    {
    }
}
