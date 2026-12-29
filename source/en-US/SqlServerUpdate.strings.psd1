ConvertFrom-StringData @'
    ReadFailed = Could not check the installed build and update policy on '{0}'. (SSU0001)
    LocalOnly = Use the local computer and the execution identity for SQL Server servicing. (SSU0002)
    MissingInstance = Install and start the Database Engine instance '{0}' before you apply an update. (SSU0003)
    MissingSource = Specify Path to update instance '{0}'. (SSU0004)
    ChangeFailed = Could not update instance '{0}'. (SSU0005)
    PendingRestart = Windows already requires a reboot. Restart Windows and retry the update on '{0}'. (SSU0006)
    Unsupported = Cannot export a supported servicing policy for this instance. (SSU0007)
    RebootFailed = Cannot request a Windows reboot after servicing '{0}'. (SSU0008)
    MissingPolicy = Specify Path to select approved updates or MinimumVersion to check a baseline. (SSU0009)
    DiscoveryFailed = Could not check whether the Database Engine instance '{0}' is installed on this computer. (SSU0010)
'@
