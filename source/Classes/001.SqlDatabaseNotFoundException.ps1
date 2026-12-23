<#
    .SYNOPSIS
        Reports a database that does not exist.

    .DESCRIPTION
        Lets callers distinguish a missing database from a failed lookup.

    .PARAMETER Message
        The localized message that identifies the missing database.

    .EXAMPLE
        [SqlDatabaseNotFoundException]::new($message)
#>
class SqlDatabaseNotFoundException : System.Exception
{
    SqlDatabaseNotFoundException([System.String] $message) : base ($message)
    {
    }
}
