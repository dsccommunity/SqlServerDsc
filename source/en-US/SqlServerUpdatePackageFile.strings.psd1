ConvertFrom-StringData @'
    InvalidDestination = Specify the full path of one executable in DestinationPath. (SSUPF0001)
    InvalidSource = To publish a package, specify either KB or an HTTPS URL. For a URL, use the original SQL Server file name in the URL or DestinationPath. (SSUPF0002)
    ReadFailed = Cannot inspect the package file at '{0}'. Check permissions for the folder and file. (SSUPF0003)
    ChangeFailed = Cannot update the package file at '{0}'. (SSUPF0004)
    SpecifyPath = Specify Path to export SQL Server packages from a directory. (SSUPF0005)
    InvalidFilter = Use only a nonblank Path and optional SourceCredential to export package files. (SSUPF0006)
    ExportFailed = Cannot export SQL Server update packages from '{0}'. (SSUPF0007)
    PackageVerificationFailed = The file at '{0}' did not pass SQL Server update package verification. (SSUPF0008)
    MissingDirectory = Create the destination directory for '{0}' before you publish the package. (SSUPF0009)
'@
