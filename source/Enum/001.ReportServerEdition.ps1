<#
    .SYNOPSIS
        Specifies the setup edition for SQL Server Reporting Services or Power BI
        Report Server. None means that no edition was selected.
#>
enum ReportServerEdition
{
    None = 0
    Developer = 1
    Evaluation
    ExpressAdvanced
}
