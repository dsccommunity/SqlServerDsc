<#
    .SYNOPSIS
        The localized resource strings in English (en-US) for the
        class SqlResourceBase.
#>

ConvertFrom-StringData @'
    SqlResourceBase_ConnectionFailed = The '{0}' resource could not connect to the SQL Server instance '{2}' on server '{1}'. (SRB0001) {3}
    SqlResourceBase_ExportInstanceRequired = Specify InstanceName to export from a remote server or a specific port. (SRB0002)
    SqlResourceBase_DiscoveryFailed = Could not list the local Database Engine instances. (SRB0003)
    SqlResourceBase_ExportFailed = Could not export '{0}' from the SQL Server instance '{2}' on '{1}'. Check connectivity and read access. (SRB0004)
    SqlResourceBase_InvalidExportProperty = Cannot export property '{0}' of resource '{1}'. Specify a DSC property that does not hold credentials or secure strings. (SRB0005)
    SqlResourceBase_SensitiveExportValue = Cannot export a credential or secure string in property '{0}' of resource '{1}'. (SRB0006)
    SqlResourceBase_MissingExportProperty = Specify a value for required property '{0}' to export resource '{1}'. (SRB0007)
    SqlResourceBase_BlankExportFilter = Supply a nonblank value for '{0}' or omit it from the export filter. (SRB0008)
    SqlResourceBase_UnsupportedExportFilter = Cannot filter '{1}' by '{0}'. Supply only resource keys and SQL Server connection settings. (SRB0009)
'@
