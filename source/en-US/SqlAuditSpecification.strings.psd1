ConvertFrom-StringData @'
    ConflictingLists = Omit ActionGroups when you use ActionGroupsInclude or ActionGroupsExclude. (SAS0001)
    Overlap = Remove '{0}' from either ActionGroupsInclude or ActionGroupsExclude. (SAS0002)
    ReadFailed = Could not read server audit specification '{0}' or its audit. (SAS0003)
    AuditMissing = Create server audit '{0}' before you apply the specification. (SAS0004)
    CreationRequirements = To create a specification, supply AuditName and at least one group in ActionGroups or ActionGroupsInclude. (SAS0005)
    ChangeFailed = Could not change server audit specification '{0}'. (SAS0006)
    InvalidGroup = '{0}' is not an audit action group in the installed SQL module. (SAS0007)
'@
