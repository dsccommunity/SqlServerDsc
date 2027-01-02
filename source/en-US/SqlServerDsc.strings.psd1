<#
    .SYNOPSIS
        The localized resource strings in English (en-US) for the
        resource SqlServerDsc module. This file should only contain
        localized strings for private functions, public command, and
        classes (that are not a DSC resource).
#>

ConvertFrom-StringData @'
    Read_SqlServerUpdateBuildReference_CleanupFailed = The read failed. {0} Releasing the read resource also failed. {1} (RSSUBR0002)
    Save_SqlDscServerUpdatePackage_StagingLeft = The package was saved. Remove the temporary directory '{0}'. {1} (SSDSSUP0005)
    Resolve_SqlServerUpdate_MissingPackage = The selected package '{0}' is missing. Supply it before you apply the update. (RSSU0007)
    Get_SqlDscDatabaseEngineBuild_DisconnectFailed = Could not read the Database Engine build. {0} Could not close the SQL Server connection. {1} (GSDDEB0001)
    Assert_SqlDscDatabaseEngineBuild_NotRunning = Cannot verify the build of instance '{0}'. Its status is '{1}'. Make sure the Database Engine is running. (ASDDEB0001)
    Assert_SqlDscDatabaseEngineBuild_VersionMismatch = Expected version '{1}' on instance '{0}'. The Database Engine reported version '{2}'. (ASDDEB0002)
    Assert_SqlDscDatabaseEngineBuild_KBMismatch = Expected update '{1}' on instance '{0}'. The Database Engine reported KB reference '{2}'. (ASDDEB0003)
    Assert_SqlDscDatabaseEngineBuild_BranchMismatch = Expected servicing branch '{1}' on instance '{0}'. The observed branch is '{2}'. (ASDDEB0004)
    Install_SqlDscServerUpdatePackage_LicenseRequired = Specify AcceptLicensingTerms before installing SQL Server updates. (ISDSUP0001)
    Install_SqlDscServerUpdatePackage_InstanceUnavailable = Cannot update SQL Server instance '{0}'. Its state is '{1}'. Install the instance and make sure its service is running. (ISDSUP0002)
    Install_SqlDscServerUpdatePackage_NotApplicable = Package '{0}' cannot update instance '{1}' from build '{2}' on branch '{3}'. Check the package version and servicing requirements. (ISDSUP0003)
    Install_SqlDscServerUpdatePackage_VersionChanged = Package '{0}' has build '{1}'. The selected build was '{2}'. (ISDSUP0004)
    Install_SqlDscServerUpdatePackage_Downgrade = Package '{0}' has build '{1}', which is older than the installed build '{2}' on '{3}'. (ISDSUP0005)
    Install_SqlDscServerUpdatePackage_PendingReboot = Windows requires a reboot. Restart Windows before you install the update on '{0}'. (ISDSUP0006)
    Install_SqlDscServerUpdatePackage_RequiresReboot = SQL Server Setup requires a Windows reboot after updating '{0}'. Exit code {1}. (ISDSUP0007)
    Install_SqlDscServerUpdatePackage_Failed = SQL Server Setup failed for '{0}' with exit code {1}. Review the Setup Bootstrap log at '{2}'. (ISDSUP0008)
    Install_SqlDscServerUpdatePackage_UnverifiedBuild = SQL Server Setup finished, but could not verify build '{0}' on branch '{1}' for '{2}'. Review the Setup Bootstrap log at '{3}'. (ISDSUP0009)
    Install_SqlDscServerUpdatePackage_InvalidPackage = Could not verify SQL Server update package '{0}'. (ISDSUP0010)
    Install_SqlDscServerUpdatePackage_TargetChanged = The SQL Server build or servicing branch on '{0}' changed while preparing the update. Check the installed state and try again. (ISDSUP0011)
    Install_SqlDscServerUpdatePackage_StageCleanupFailed = Installation failed. {0} Could not remove the temporary package. {1} (ISDSUP0012)
    Install_SqlDscServerUpdatePackage_SetupLogUnavailable = Could not determine the SQL Server Setup log file (error category {0}). (ISDSUP0013)
    Install_SqlDscServerUpdatePackage_ShouldProcessDescription = Update SQL Server instance '{0}' to build '{1}'.
    Install_SqlDscServerUpdatePackage_ShouldProcessConfirmation = Update SQL Server instance '{0}' to build '{1}'?
    Install_SqlDscServerUpdatePackage_ShouldProcessCaption = Install a SQL Server update
    Install_SqlDscServerUpdatePackage_StageAlreadyRemoved = The temporary directory '{0}' is already absent.
    Install_SqlDscServerUpdatePackage_StagingLeft = Could not clean up the staging directory '{0}'. Check the directory and remove any remaining files. {1} (ISDSUP0014)
    Use_SqlServerUpdateFilePath_InvalidProvider = The path '{0}' must use the FileSystem provider. (USSUFP0001)
    Use_SqlServerUpdateFilePath_ConnectDescription = Connect to the network share '{0}' with the supplied credentials.
    Use_SqlServerUpdateFilePath_ConnectConfirmation = Connect to the network share '{0}'?
    Use_SqlServerUpdateFilePath_ConnectCaption = Connect to network share
    Use_SqlServerUpdateFilePath_CleanupFailed = The file operation failed: {0}. Removing the temporary share connection also failed: {1}.
    Use_SqlServerUpdatePackageLock_Description = Lock the package path '{0}' for one change.
    Use_SqlServerUpdatePackageLock_Confirmation = Lock the package path '{0}'?
    Use_SqlServerUpdatePackageLock_Caption = Lock SQL Server update package
    Use_SqlServerUpdatePackageLock_CreateFailed = Could not create the lock file '{0}'. Check folder permissions and wait for other package operations to finish before you try again. {1} (USSUPL0001)
    Use_SqlServerUpdatePackageLock_CleanupFailed = The package operation failed. {0} Could not release the package lock. {1} (USSUPL0002)
    Get_SqlDscServerUpdatePackage_InvalidPackage = The file '{0}' does not contain supported SQL Server update package metadata. (GSDSSUP0001)
    Read_SqlServerUpdateBuildReference_InvalidWorkbook = The build reference is not a supported Microsoft SQL Server builds workbook. (RSSUBR0001)
    Find_SqlDscServerUpdatePackage_ReadingWorkbook = Read the SQL Server builds workbook from '{0}'.
    Test_SqlDscServerUpdatePackage_HashUnavailable = A Microsoft SHA-256 checksum is unavailable for {0}. The signature is the available trust check.
    Test_SqlDscServerUpdatePackage_HashMismatch = The file '{0}' does not match the SHA-256 checksum published by Microsoft.
    Test_SqlDscServerUpdatePackage_InvalidUrl = The URL '{0}' must identify a SQL Server update executable by KB number. (TSDSSUP0001)
    Test_SqlDscServerUpdatePackage_Untrusted = The file '{0}' does not have a valid Microsoft signature.
    Get_SqlServerUpdateCatalogFile_NoDownload = The Microsoft Update Catalog does not provide one unambiguous x64 SQL Server executable for {0}. Use an exact package URL. (GSSUCF0001)
    Save_SqlDscServerUpdatePackage_DownloadDescription = Download and verify '{0}', then publish the package to '{1}'.
    Save_SqlDscServerUpdatePackage_DownloadConfirmation = Save the verified update package to '{0}'?
    Save_SqlDscServerUpdatePackage_DownloadCaption = Save SQL Server update package
    Save_SqlDscServerUpdatePackage_InvalidDestination = The destination '{0}' must be an executable file path in an existing folder. (SSDSSUP0001)
    Save_SqlDscServerUpdatePackage_UnknownRelease = The Microsoft builds workbook does not identify one exact SQL Server build for {0}. (SSDSSUP0002)
    Save_SqlDscServerUpdatePackage_VerificationFailed = The downloaded file failed SQL Server update package verification for '{0}'. (SSDSSUP0003)
    Save_SqlDscServerUpdatePackage_CleanupFailed = Saving the package failed: {0}. Cleaning up the temporary directory '{1}' also failed: {2}.
    Save_SqlDscServerUpdatePackage_InvalidUrl = The update package URL must use HTTPS. (SSDSSUP0004)
    Remove_SqlDscServerUpdatePackageFile_InvalidPackage = The file '{0}' is not a verified SQL Server update package. (RSDSSUPF0001)
    Remove_SqlDscServerUpdatePackageFile_DeleteDescription = Remove the verified SQL Server update package '{0}'.
    Remove_SqlDscServerUpdatePackageFile_DeleteConfirmation = Remove the SQL Server update package '{0}'?
    Remove_SqlDscServerUpdatePackageFile_DeleteCaption = Remove SQL Server update package
    Invoke_SqlServerUpdateWebRequest_Failed = The HTTPS request to '{0}' failed. (ISSUWR0001)
    Resolve_SqlServerUpdate_InvalidPolicy = Specify Path or a four-part MinimumVersion. Supply a file name in Package only with Path and without limits. Check the order of the four-part version limits. (RSSU0001)
    Resolve_SqlServerUpdate_Unsupported = Cannot determine a supported standalone servicing path for instance '{0}' with branch '{1}' and policy '{2}'. (RSSU0002)
    Resolve_SqlServerUpdate_NotRunning = The instance '{0}' must be installed and running. Current status is '{1}'. (RSSU0003)
    Resolve_SqlServerUpdate_Ineligible = Package '{0}' does not apply to the selected instance and servicing policy. (RSSU0004)
    Resolve_SqlServerUpdate_AboveMaximum = The installed build {0} exceeds the maximum {1}. SQL Server will keep this build. (RSSU0005)
    Resolve_SqlServerUpdate_NoCandidate = No applicable package satisfies the policy. Installed build '{0}', required minimum '{1}', highest applicable build '{2}'. Check the approved source and limits. (RSSU0006)
    Resolve_SqlServerUpdate_None = unavailable
    Resolve_SqlServerUpdate_NeedsCu = Build '{1}' is on the '{0}' branch. Supply an applicable cumulative update within the approved version limits to move to CU servicing. (RSSU0008)
    Test_SqlDscServerUpdate_NewerBuild = The installed build is '{0}'. The approved package updates it to '{1}'. (TSDSU0001)
    Update_SqlDscServerPatchLevel_License = Specify AcceptLicensingTerms before installing an update. (USDSPL0001)
    Update_SqlDscServerPatchLevel_ShouldProcessDescription = Update instance '{0}' to build '{1}' with '{2}'.
    Update_SqlDscServerPatchLevel_ShouldProcessConfirmation = Install build '{1}' on instance '{0}'?
    Update_SqlDscServerPatchLevel_ShouldProcessCaption = Update SQL Server
    ## Get-SqlDscDatabasePermission, Set-SqlDscDatabasePermission
    DatabasePermission_MissingPrincipal = The database principal '{0}' is neither a user, database role (user-defined), or database application role in the database '{1}'.
    DatabasePermission_MissingDatabase = The database '{0}' cannot be found.

    ## Set-SqlDscDatabasePermission
    DatabasePermission_GrantPermission = Grant the permissions '{0}' for the principal '{1}'.
    DatabasePermission_DenyPermission = Deny the permissions '{0}' for the principal '{1}'.
    DatabasePermission_RevokePermission = Revoke the permissions '{0}' for the principal '{1}'.
    DatabasePermission_IgnoreWithGrantForStateDeny = The parameter WithGrant cannot be used together with the state Deny, the parameter WithGrant is ignored.
    DatabasePermission_ChangePermissionShouldProcessVerboseDescription = Changing the permission for the principal '{0}' in the database '{1}' on the instance '{2}'.
    DatabasePermission_ChangePermissionShouldProcessVerboseWarning = Are you sure you want to change the permission for the principal '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabasePermission_ChangePermissionShouldProcessCaption = Change permission on principal

    ## Test-SqlDscIsDatabasePrincipal
    IsDatabasePrincipal_DatabaseMissing = The database '{0}' cannot be found.
    Test_IsDatabasePrincipal_NoMatch = No user, database role, or application role named '{0}' matched the search in database '{1}'. (TSDIDP0001)

    ## Get-SqlDscServerPermission, Set-SqlDscServerPermission
    ServerPermission_MissingPrincipal = The principal '{0}' is not a login nor role on the instance '{1}'.

    ## Get-SqlDscServerPermission
    Get_ServerPermission_BlankServerInstance = Specify a server instance address to list permissions for all principals. (GSDSP0002)

    ## Set-SqlDscServerPermission
    ServerPermission_Set_ShouldProcessVerboseDescription = Setting exact server permissions for the principal '{0}' on the instance '{1}'.
    ServerPermission_Set_ShouldProcessVerboseWarning = Are you sure you want to set exact server permissions for the principal '{0}'? This will revoke any permissions not specified.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    ServerPermission_Set_ShouldProcessCaption = Set exact server permissions
    ServerPermission_GrantPermission = Grant the permissions '{0}' for the principal '{1}'.
    ServerPermission_DenyPermission = Deny the permissions '{0}' for the principal '{1}'.
    ServerPermission_RevokePermission = Revoke the permissions '{0}' for the principal '{1}'.

    ## Grant-SqlDscServerPermission
    ServerPermission_Grant_ShouldProcessVerboseDescription = Granting server permissions '{2}' for the principal '{0}' on the instance '{1}'.
    ServerPermission_Grant_ShouldProcessVerboseWarning = Are you sure you want to grant server permissions for the principal '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    ServerPermission_Grant_ShouldProcessCaption = Grant server permissions
    ServerPermission_Grant_FailedToGrantPermission = Failed to grant server permissions '{2}' for principal '{0}' on instance '{1}'.

    ## Deny-SqlDscServerPermission
    ServerPermission_Deny_ShouldProcessVerboseDescription = Denying server permissions '{2}' for the principal '{0}' on the instance '{1}'.
    ServerPermission_Deny_ShouldProcessVerboseWarning = Are you sure you want to deny server permissions for the principal '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    ServerPermission_Deny_ShouldProcessCaption = Deny server permissions
    ServerPermission_Deny_FailedToDenyPermission = Failed to deny server permissions '{2}' for principal '{0}' on instance '{1}'.

    ## Test-SqlDscServerPermission
    ServerPermission_TestingDesiredState = Testing desired state for server permissions for principal '{0}' on instance '{1}'.
    ServerPermission_Test_TestFailed = Failed to test server permissions for principal '{0}': {1}
    ServerPermission_Test_CurrentPermissions = Current server permissions for principal '{0}': {1}
    ServerPermission_Test_NoPermissionsFound = No server permissions found for principal '{0}'.

    ## Revoke-SqlDscServerPermission
    ServerPermission_Revoke_ShouldProcessVerboseDescription = Revoking server permissions '{2}' for the principal '{0}' on the instance '{1}'.
    ServerPermission_Revoke_ShouldProcessVerboseWarning = Are you sure you want to revoke server permissions for the principal '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    ServerPermission_Revoke_ShouldProcessCaption = Revoke server permissions
    ServerPermission_Revoke_FailedToRevokePermission = Failed to revoke server permissions '{2}' for principal '{0}' on instance '{1}'.

    ## Class DatabasePermission
    InvalidTypeForCompare = Invalid type in comparison. Expected type [{0}], but the type was [{1}]. (DP0001)

    ## Server audit specifications
    Enable_SqlDscAuditSpecification_ShouldProcessDescription = Enable server audit specification '{0}' on '{1}'. (ESDAS0001)
    Enable_SqlDscAuditSpecification_ShouldProcessConfirmation = Enable server audit specification '{0}'? (ESDAS0002)
    Enable_SqlDscAuditSpecification_ShouldProcessCaption = Enable server audit specification (ESDAS0003)
    Enable_SqlDscAuditSpecification_Missing = Server audit specification '{0}' does not exist. (ESDAS0004)
    Disable_SqlDscAuditSpecification_ShouldProcessDescription = Disable server audit specification '{0}' on '{1}'. (DSDAS0001)
    Disable_SqlDscAuditSpecification_ShouldProcessConfirmation = Disable server audit specification '{0}'? (DSDAS0002)
    Disable_SqlDscAuditSpecification_ShouldProcessCaption = Disable server audit specification (DSDAS0003)
    Disable_SqlDscAuditSpecification_Missing = Server audit specification '{0}' does not exist. (DSDAS0004)
    New_SqlDscAuditSpecification_ShouldProcessDescription = Create server audit specification '{0}' on '{1}'. (NSDAS0001)
    New_SqlDscAuditSpecification_ShouldProcessConfirmation = Create server audit specification '{0}'? (NSDAS0002)
    New_SqlDscAuditSpecification_ShouldProcessCaption = Create server audit specification (NSDAS0003)
    New_SqlDscAuditSpecification_Conflict = Specification '{0}' already exists or audit '{1}' already has a server audit specification. (NSDAS0004)
    New_SqlDscAuditSpecification_EnableFailed = Created server audit specification '{0}' for audit '{1}' with action groups {2}. Could not enable the specification. {3} (NSDAS0005)
    Set_SqlDscAuditSpecification_ShouldProcessDescription = Update server audit specification '{0}' on '{1}'. (SSDAS0001)
    Set_SqlDscAuditSpecification_ShouldProcessConfirmation = Update server audit specification '{0}'? (SSDAS0002)
    Set_SqlDscAuditSpecification_ShouldProcessCaption = Update server audit specification (SSDAS0003)
    Remove_SqlDscAuditSpecification_ShouldProcessDescription = Remove server audit specification '{0}' on '{1}'. (RSDAS0001)
    Remove_SqlDscAuditSpecification_ShouldProcessConfirmation = Remove server audit specification '{0}'? (RSDAS0002)
    Remove_SqlDscAuditSpecification_ShouldProcessCaption = Remove server audit specification (RSDAS0003)
    Set_SqlDscAuditSpecification_Missing = Server audit specification '{0}' does not exist. (SSDAS0004)
    Set_SqlDscAuditSpecification_InUse = Audit '{0}' already has a server audit specification. (SSDAS0005)
    Set_SqlDscAuditSpecification_Overlap = Specify each group in either ActionGroupsInclude or ActionGroupsExclude. (SSDAS0006)
    Set_SqlDscAuditSpecification_RestoreFailed = Could not read the specification during recovery. {0} (SSDAS0007)
    Set_SqlDscAuditSpecification_Target = Server audit specification '{0}'. (SSDAS0008)
    Set_SqlDscAuditSpecification_DisableFailed = Could not disable the specification. (SSDAS0009)
    Set_SqlDscAuditSpecification_Disabled = Disabled the specification. (SSDAS0010)
    Set_SqlDscAuditSpecification_AuditFailed = Could not change the audit to '{0}'. (SSDAS0011)
    Set_SqlDscAuditSpecification_ChangedAudit = Changed the audit from '{0}' to '{1}'. (SSDAS0012)
    Set_SqlDscAuditSpecification_AddFailed = Could not add action group '{0}'. (SSDAS0013)
    Set_SqlDscAuditSpecification_Added = Added action group '{0}'. (SSDAS0014)
    Set_SqlDscAuditSpecification_RemoveFailed = Could not remove action group '{0}'. (SSDAS0015)
    Set_SqlDscAuditSpecification_Removed = Removed action group '{0}'. (SSDAS0016)
    Set_SqlDscAuditSpecification_Recovery = Attempted to restore the previous settings. (SSDAS0017)
    Set_SqlDscAuditSpecification_CheckState = Recovery failed. Check the audit, action groups and enabled state before you resume collection. (SSDAS0018)
    Set_SqlDscAuditSpecification_EnableFailed = Could not enable the specification. Check the enabled state before you retry. {0} (SSDAS0019)
    Set_SqlDscAuditSpecification_Restored = Restored the previous settings and enabled state. (SSDAS0020)
    Set_SqlDscAuditSpecification_UnexpectedAudit = Another session changed the audit to '{0}'. Left that audit in place. (SSDAS0021)
    Set_SqlDscAuditSpecification_Interrupted = The update to server audit specification '{0}' was interrupted and recovery failed. (SSDAS0022)
    Remove_SqlDscAuditSpecification_RestoreFailed = Could not complete removal of server audit specification '{1}'. {0} Could not restore the enabled state. {2} (RSDAS0004)
    Remove_SqlDscAuditSpecification_Interrupted = Removal of server audit specification '{0}' was interrupted. Could not restore the enabled state. {1} (RSDAS0005)

    ## New-SqlDscAudit, Set-SqlDscAudit
    Audit_PathParameterValueInvalid = The path '{0}' does not exist. Audit file can only be created in a path that already exist and where the SQL Server instance has permission to write.

    ## New-SqlDscAudit
    Audit_Add_ShouldProcessVerboseDescription = Adding the audit '{0}' on the instance '{1}'.
    Audit_Add_ShouldProcessVerboseWarning = Are you sure you want to add the audit '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Audit_Add_ShouldProcessCaption = Add audit on instance
    Audit_AlreadyPresent = There is already an audit with the name '{0}'.

    ## Set-SqlDscAudit
    Audit_Update_ShouldProcessVerboseDescription = Updating the audit '{0}' on the instance '{1}'.
    Audit_Update_ShouldProcessVerboseWarning = Are you sure you want to update the audit '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Audit_Update_ShouldProcessCaption = Update audit on instance
    Audit_MaximumFileSizeParameterValueInvalid = The maximum file size must be set to a value of 0 or a value between 2 and 2147483647.
    Audit_QueueDelayParameterValueInvalid = The queue delay must be set to a value of 0 or a value between 1000 and 2147483647.
    Audit_AuditGuidChangeRequiresAllowParameter = Cannot modify the AuditGuid property of the audit '{0}'. SQL Server does not allow direct modification of the audit GUID. Use the parameter AllowAuditGuidChange to permit dropping and recreating the audit with the new GUID.
    Audit_RecreatingAuditForGuidChange = Recreating the audit '{0}' on instance '{1}' to change the audit GUID to '{2}'.

    ## Get-SqlDscAudit
    Audit_Missing = There is no audit with the name '{0}'.

    ## Get-SqlDscLogin
    Login_Get_Missing = There is no login with the name '{0}'.
    Login_Get_RefreshingLogins = Refreshing logins on server '{0}'.
    Login_Get_RetrievingByName = Retrieving login by name '{0}' from server '{1}'.
    Login_Get_ReturningAllLogins = Returning all logins from server '{0}'.

    ## Remove-SqlDscLogin
    Login_Remove_ShouldProcessVerboseDescription = Removing the login '{0}' on the instance '{1}'.
    Login_Remove_ShouldProcessVerboseWarning = Are you sure you want to remove the login '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Login_Remove_ShouldProcessCaption = Remove login on instance
    Login_Remove_Failed = Removal of the login '{0}' failed. (RSDL0001)
    Login_Remove_KillingActiveSessions = Killing active sessions for login '{0}'. (RSDL0002)
    Login_Remove_KillingProcess = Killing process with SPID '{0}' for login '{1}'. (RSDL0003)
    Login_Remove_KillProcessFailed = Failed to kill process with SPID '{0}'. It may have already terminated. Error: {1} (RSDL0004)

    ## Enable-SqlDscLogin
    Login_Enable_ShouldProcessVerboseDescription = Enabling the login '{0}' on the instance '{1}'.
    Login_Enable_ShouldProcessVerboseWarning = Are you sure you want to enable the login '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Login_Enable_ShouldProcessCaption = Enable login on instance

    ## Disable-SqlDscLogin
    Login_Disable_ShouldProcessVerboseDescription = Disabling the login '{0}' on the instance '{1}'.
    Login_Disable_ShouldProcessVerboseWarning = Are you sure you want to disable the login '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Login_Disable_ShouldProcessCaption = Disable login on instance

    ## Remove-SqlDscAudit
    Audit_Remove_ShouldProcessVerboseDescription = Removing the audit '{0}' on the instance '{1}'.
    Audit_Remove_ShouldProcessVerboseWarning = Are you sure you want to remove the audit '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Audit_Remove_ShouldProcessCaption = Remove audit on instance

    ## Enable-SqlDscAudit
    Audit_Enable_ShouldProcessVerboseDescription = Enabling the audit '{0}' on the instance '{1}'.
    Audit_Enable_ShouldProcessVerboseWarning = Are you sure you want to enable the audit '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Audit_Enable_ShouldProcessCaption = Enable audit on instance

    ## Disable-SqlDscAudit
    Audit_Disable_ShouldProcessVerboseDescription = Disabling the audit '{0}' on the instance '{1}'.
    Audit_Disable_ShouldProcessVerboseWarning = Are you sure you want to disable the audit '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Audit_Disable_ShouldProcessCaption = Disable audit on instance

    ## Invoke-SetupAction, Invoke-ReportServerSetupAction
    SetupAction_SetupExitMessage = Setup exited with code '{0}'.
    SetupAction_SetupSuccessful = Setup finished successfully.
    SetupAction_SetupSuccessfulRebootRequired = Setup finished successfully, but a reboot is required.

    ## Invoke-SetupAction
    Invoke_SetupAction_ShouldProcessVerboseDescription = Invoking the Microsoft SQL Server setup action '{0}'.
    Invoke_SetupAction_ShouldProcessVerboseWarning = Are you sure you want to invoke the setup action '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Invoke_SetupAction_ShouldProcessCaption = Invoke a Microsoft SQL Server setup action
    Invoke_SetupAction_ConfigurationFileNotFound = The specified configuration file was not found.
    Invoke_SetupAction_MediaPathNotFound = The specified media path does not exist or does not contain 'setup.exe'.
    Invoke_SetupAction_SetupArguments = Specified setup executable arguments: {0}
    Invoke_SetupAction_SetupFailed = Please see the 'Summary.txt' log file in the 'Setup Bootstrap\\Log' folder.

    ## Invoke-ReportServerSetupAction
    ReportServerSetupAction_ReportServerExecutableNotFound = The specified executable does not exist.
    ReportServerSetupAction_InstallFolderNotFound = The parent of the specified install folder does not exist.
    ReportServerSetupAction_SetupArguments = Specified executable arguments: {0}
    ReportServerSetupAction_ShouldProcessVerboseDescription = Invoking the setup action '{0}'.
    ReportServerSetupAction_ShouldProcessVerboseWarning = Are you sure you want to invoke the setup action '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    ReportServerSetupAction_ShouldProcessCaption = Invoke a setup action

    ## Assert-SetupActionProperties
    InstallSqlServerProperties_ASServerModeInvalidValue = The value for ASServerMode is not valid for the setup action {0}.
    InstallSqlServerProperties_RsInstallModeInvalidValue = The only valid value for RsInstallMode is 'FilesOnlyMode' when using setup action {0}.
    InstallSqlServerProperties_AllowDqRemovalInvalidVersion = The parameter AllowDqRemoval is only allowed for SQL Server 2025 (17.x) and later versions. The media version is {0}.x. (ASAP0004)

    ## Get-SqlDscManagedComputer
    ManagedComputer_GetState = Returning the managed computer object for server {0}.

    ## Get-SqlDscManagedComputerService
    ManagedComputerService_GetState = Returning the managed computer service object(s) for server {0}.

    ## Get-SqlDscManagedComputerInstance
    ManagedComputerInstance_GetFromServer = Getting managed computer instance information from server '{0}'.
    ManagedComputerInstance_GetFromObject = Getting managed computer instance information from managed computer object.
    ManagedComputerInstance_GetSpecificInstance = Getting specific server instance '{0}'.
    ManagedComputerInstance_GetAllInstances = Getting all server instances.
    ManagedComputerInstance_InstanceNotFound = Could not find SQL Server instance '{0}' on server '{1}'.
    Get_SqlDscManagedComputerInstance_InstancesUnavailable = Could not get the server instance collection from the managed computer. (GSDMCI0001)

    ## StartupLogRegistry
    StartupLogRegistry_InstanceMissing = Cannot resolve the Database Engine instance ID in the registry. (SLR0001)
    StartupLogRegistry_InvalidArgument = Expected one valid startup log argument in the registry. (SLR0002)
    StartupLogRegistry_ReadFailed = Cannot read registry value '{0}'. Windows returned error {1}. (SLR0003)
    StartupLogRegistry_ParametersUnavailable = Cannot open the startup Parameters registry key for reading. (SLR0004)

    ## StartupParameters
    StartupParameters_DebugFoundTraceFlags = {0}: Found the trace flags: {1}
    StartupParameters_DebugParsingStartupParameters = {0}: Parsing the startup parameters: {1}

    ## ConvertFrom-ManagedServiceType
    ManagedServiceType_ConvertFrom_UnknownServiceType = The service type '{0}' is unknown and cannot me converted to its normalized service account equivalent

    ## Assert-ManagedServiceType
    ManagedServiceType_Assert_WrongServiceType = The provided ServiceObject is of the wrong type. Expected {0}, but was {1}.

    ## Get-SqlDscStartupParameter
    StartupParameter_Get_ReturnStartupParameters = Returning the startup parameters for instance {0} on server {1}.
    StartupParameter_Get_FailedToFindServiceObject = Failed to find the service object.
    StartupParameter_Get_FailedToFindStartupParameters = {0}: Failed to find the instance's startup parameters.

    ## Set-SqlDscStartupParameter
    StartupParameter_Set_ShouldProcessVerboseDescription = Setting startup parameters on the instance '{0}'.
    StartupParameter_Set_ShouldProcessVerboseWarning = Are you sure you want to set the startup parameters on the instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    StartupParameter_Set_ShouldProcessCaption = Set startup parameter on instance
    StartupParameter_Set_FailedToFindServiceObject = Failed to find the service object.
    StartupParameter_RegistryUnavailable = Cannot check the startup log argument on '{0}' with the current credentials. The SMO update will continue without registry verification. Run the command on the target to enable verification. (GSLR0002)
    StartupParameter_RegistryOpenFailed = Cannot open the startup parameter registry key for instance '{0}' on '{1}'. (GSLR0001)
    StartupParameter_Set_InvalidLog = The startup log argument lacks a null terminator or differs from the SMO value. Check the startup parameters before you retry. (SSDSP0003)
    StartupParameter_Set_LogVerificationFailed = Could not verify the startup log argument after the update. Check the startup parameters before you restart SQL Server. (SSDSP0004)

    ## Get-SqlDscTraceFlag
    TraceFlag_Get_ReturnTraceFlags = Returning the trace flags for instance {0} on server {1}.
    TraceFlag_Get_DebugReturningTraceFlags = {0}: Returning the trace flag values: {1}

    ## Set-SqlDscTraceFlag
    TraceFlag_Set_ShouldProcessVerboseDescription = Replacing the trace flags on the instance '{0}' with the trace flags '{1}'.
    TraceFlag_Set_ShouldProcessVerboseWarning = Are you sure you want to replace the trace flags on the instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    TraceFlag_Set_ShouldProcessCaption = Replace trace flag on instance

    ## Add-SqlDscTraceFlag
    TraceFlag_Add_ShouldProcessVerboseDescription = Adding trace flags '{1}' to the instance '{0}'.
    TraceFlag_Add_ShouldProcessVerboseWarning = Are you sure you want to add trace flags to the instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    TraceFlag_Add_ShouldProcessCaption = Add trace flag on instance

    ## Remove-SqlDscTraceFlag
    TraceFlag_Remove_ShouldProcessVerboseDescription = Removing trace flags '{1}' from the instance '{0}'.
    TraceFlag_Remove_ShouldProcessVerboseWarning = Are you sure you want to remove the trace flags from the instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    TraceFlag_Remove_ShouldProcessCaption = Remove trace flag from instance
    TraceFlag_Remove_NoCurrentTraceFlags = There are no current trace flags on instance. Nothing to remove.
    TraceFlag_Remove_NoChange = The specified trace flags are not currently set on the instance. No changes needed.

    ## Get-SqlDscPreferredModule
    PreferredModule_ModuleVersionFound = Preferred module '{0}' with version '{1}' found.
    PreferredModule_ModuleNotFound =  No preferred PowerShell module was found.
    PreferredModule_ModuleVersionNotFound = No preferred Powershell module with version '{0}' was found.

    ## Import-SqlDscPreferredModule
    PreferredModule_ImportedModule = Imported PowerShell module '{0}' with version '{1}' from path '{2}'.
    PreferredModule_AlreadyImported = Found PowerShell module {0} already imported in the session.
    PreferredModule_ForceRemoval = Forcibly removed the SQL PowerShell module from the session to import it fresh again.
    PreferredModule_PushingLocation = SQLPS module changes CWD to SQLServer:\ when loading, pushing location to pop it when module is loaded.
    PreferredModule_PoppingLocation = Popping location back to what it was before importing SQLPS module.
    PreferredModule_FailedFinding = Failed to find a dependent module. Unable to run SQL Server commands or use SQL Server types. Please install one of the preferred SMO modules or the SQLPS module, then try to import SqlServerDsc again.

    ## Invoke-SqlDscQuery
    Query_Invoke_ShouldProcessVerboseDescription = Executing a Transact-SQL query on the instance '{0}'.
    Query_Invoke_ShouldProcessVerboseWarning = Are you sure you want to execute the Transact-SQL script on the instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Query_Invoke_ShouldProcessCaption = Execute Transact-SQL script on instance
    Query_Invoke_ExecuteQueryWithResults = Returning the results of the query `{0}`.
    Query_Invoke_ExecuteNonQuery = Executing the query `{0}`.

    ## Disconnect-SqlDscDatabaseEngine
    DatabaseEngine_Disconnect_ShouldProcessVerboseDescription = Disconnecting from the instance '{0}'.
    DatabaseEngine_Disconnect_ShouldProcessVerboseWarning = Are you sure you want to disconnect from the instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseEngine_Disconnect_ShouldProcessCaption = Disconnect from instance

    ## Assert-Feature
    Feature_Assert_NotSupportedFeature = The feature '{0}' is not supported for Microsoft SQL Server product version {1}. See the Microsoft SQL Server documentation https://learn.microsoft.com/en-us/sql/database-engine/install-windows/install-sql-server-from-the-command-prompt#Feature for more information.

    ## Get-SqlDscConfigurationOption
    ConfigurationOption_Get_Missing = There is no configuration option with the name '{0}'.

    ## Set-SqlDscConfigurationOption
    ConfigurationOption_Set_Missing = There is no configuration option with the name '{0}'.
    ConfigurationOption_Set_InvalidValue = The value '{1}' for configuration option '{0}' is outside the valid range of {2} to {3}.
    ConfigurationOption_Set_ShouldProcessDescription = Set configuration option '{0}' to '{1}' on server '{2}'.
    ConfigurationOption_Set_ShouldProcessConfirmation = Are you sure you want to set configuration option '{0}' to '{1}'?
    ConfigurationOption_Set_ShouldProcessCaption = Set configuration option
    ConfigurationOption_Set_Success = Successfully set configuration option '{0}' to '{1}' on server '{2}'.
    ConfigurationOption_Set_Failed = Failed to set configuration option '{0}' to '{1}'. {2}

    ## Test-SqlDscConfigurationOption
    ConfigurationOption_Test_Missing = There is no configuration option with the name '{0}'.
    ConfigurationOption_Test_Result = Testing configuration option '{0}': Current value is '{1}', expected value is '{2}', match result is '{3}' on server '{4}'.

    ## Save-SqlDscSqlServerMediaFile
    SqlServerMediaFile_Save_ShouldProcessVerboseDescription = The existing destination file '{0}' already exists and will be replaced.
    SqlServerMediaFile_Save_ShouldProcessVerboseWarning = Are you sure you want to replace existing file '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    SqlServerMediaFile_Save_ShouldProcessCaption = Replace existing file
    Save_SqlDscSqlServerMediaFile_DownloaderExitFailed = The SQL Server media downloader did not complete successfully. Exit code: '{0}'. (SSDSSM0003)
    Save_SqlDscSqlServerMediaFile_NoIsoFoundAfterDownload = The downloader did not create an ISO file in '{0}'. (SSDSSM0004)
    Save_SqlDscSqlServerMediaFile_MultipleFilesFoundAfterDownload = The download created multiple ISO files. The command cannot determine which file to use. (SSDSSM0002)
    SqlServerMediaFile_Save_DownloadingInformation = Downloading the SQL Server media to '{0}'.
    SqlServerMediaFile_Save_IsExecutable = Downloaded an executable file. Using the executable to download the media file.
    Save_SqlDscSqlServerMediaFile_CleanupFailed = {0} Cleanup of the temporary directory '{1}' also failed. {2} (SSDSSM0005)
    SqlServerMediaFile_Save_RenamingFile = Renaming the downloaded file from '{0}' to '{1}'.

    ## Get-SqlDscInstalledInstance
    Get_SqlDscInstalledInstance_InvalidRegistration = The registry entry for instance '{0}' has an invalid instance name or ID. (GSDII0001)

    ## Get-SqlDscRSSetupConfiguration
    Get_SqlDscRSSetupConfiguration_GetAllInstances = Getting all SQL Server Reporting Services instances.
    Get_SqlDscRSSetupConfiguration_GetSpecificInstance = Getting SQL Server Reporting Services instance '{0}'.
    Get_SqlDscRSSetupConfiguration_FoundInstance = Found a Microsoft SQL Server Reporting Services instance with the name '{0}'.
    Get_SqlDscRSSetupConfiguration_ProcessingInstance = Processing configuration for instance '{0}'.
    Get_SqlDscRSSetupConfiguration_InstanceNotFound = Could not find a Microsoft SQL Server Reporting Services instance with the name '{0}'.
    Get_SqlDscRSSetupConfiguration_NoInstancesFound = No SQL Server Reporting Services instances were found.

    ## Get-SqlDscRSUrl
    Get_SqlDscRSUrl_GettingUrls = Getting Report Server URLs for Reporting Services instance '{0}'.
    Get_SqlDscRSUrl_FoundUrl = Found URL for application '{0}': {1}
    Get_SqlDscRSUrl_VersionNotFound = Could not determine the version for Reporting Services instance '{0}'. The CurrentVersion property is empty. (GSRSU0001)
    Get_SqlDscRSUrl_FailedToGetInstance = Failed to get the MSReportServer_Instance CIM instance for Reporting Services instance '{0}'. (GSRSU0002)
    Get_SqlDscRSUrl_InstanceNotFound = Could not find the MSReportServer_Instance CIM instance for Reporting Services instance '{0}'. (GSRSU0003)
    Get_SqlDscRSUrl_FailedToGetUrls = Failed to get Report Server URLs for Reporting Services instance '{0}'. (GSRSU0004)

    ## Get-SqlDscRSConfiguration
    Get_SqlDscRSConfiguration_DetectingVersion = Detecting version for Reporting Services instance '{0}'.
    Get_SqlDscRSConfiguration_GettingConfiguration = Getting configuration CIM instance for Reporting Services instance '{0}' version '{1}'.
    Get_SqlDscRSConfiguration_InstanceNotFound = Could not find a Reporting Services instance with the name '{0}'. (GSRSCD0001)
    Get_SqlDscRSConfiguration_VersionNotFound = Could not determine the version for Reporting Services instance '{0}'. (GSRSCD0002)
    Get_SqlDscRSConfiguration_FailedToGetConfiguration = Failed to get the configuration CIM instance for Reporting Services instance '{0}'. (GSRSCD0003)
    Get_SqlDscRSConfiguration_ConfigurationNotFound = Could not find the configuration CIM instance for Reporting Services instance '{0}'. (GSRSCD0004)
    Get_SqlDscRSConfiguration_RetryingAfterDelay = Configuration CIM instance not found for Reporting Services instance '{0}'. Attempt {1} of {2} failed. Retrying in {3} seconds. (GSRSCD0005)

    ## Get-SqlDscRSLogPath
    Get_SqlDscRSLogPath_GettingPath = Getting log file path for Reporting Services instance '{0}'.
    Get_SqlDscRSLogPath_FoundPath = Found log file path: '{0}'.
    Get_SqlDscRSLogPath_InstanceNotFound = Could not find a Reporting Services instance with the name '{0}'. (GSRSLP0001)
    Get_SqlDscRSLogPath_LogPathNotFound = Could not determine the log file path for Reporting Services instance '{0}'. The ErrorDumpDirectory registry value is empty. (GSRSLP0002)

    ## Get-SqlDscRSConfigFile
    Get_SqlDscRSConfigFile_GettingConfigFile = Getting configuration file for Reporting Services instance '{0}'.
    Get_SqlDscRSConfigFile_ReadingFromPath = Reading configuration file from path '{0}'.
    Get_SqlDscRSConfigFile_FoundConfigFile = Found configuration file at path: '{0}'.
    Get_SqlDscRSConfigFile_InstanceNotFound = Could not find a Reporting Services instance with the name '{0}'. (GSRSCF0001)
    Get_SqlDscRSConfigFile_ConfigFilePathNotFound = Could not determine the configuration file path for Reporting Services instance '{0}'. The ConfigFilePath registry value is empty. (GSRSCF0002)
    Get_SqlDscRSConfigFile_FailedToReadConfigFile = Failed to read the configuration file '{0}'. (GSRSCF0003)
    Get_SqlDscRSConfigFile_FileNotFound = Could not find the configuration file at path '{0}'. (GSRSCF0004)

    ## Get-SqlDscRSExecutionLog
    Get_SqlDscRSExecutionLog_GettingConfiguration = Getting Reporting Services configuration for instance '{0}'.
    Get_SqlDscRSExecutionLog_DatabaseInfo = Report server database '{0}' on server '{1}'.
    Get_SqlDscRSExecutionLog_ExecutingQuery = Executing query against database '{0}'.
    Get_SqlDscRSExecutionLog_ShouldProcessDescription = Querying execution log from database '{0}' on server '{1}'.
    Get_SqlDscRSExecutionLog_ShouldProcessConfirmation = Are you sure you want to query the execution log from database '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Get_SqlDscRSExecutionLog_ShouldProcessCaption = Query Reporting Services execution log
    Get_SqlDscRSExecutionLog_QueryFailed = Failed to query execution log for Reporting Services instance '{0}'. (GSRSEL0001)
    Get_SqlDscRSExecutionLog_DatabaseInfoMissing = The configuration for Reporting Services instance '{0}' must contain a database server name and database name. (GSRSEL0002)

    ## Get-SqlDscRSWebPortalApplicationName
    Get_SqlDscRSWebPortalApplicationName_GettingApplicationName = Getting web portal application name.

    Get_SqlDscRSWebPortalApplicationName_ApplicationName = Web portal application name is '{0}'.

    ## Get-SqlDscRSVersion
    Get_SqlDscRSVersion_VersionNotFound = Could not determine the version. (GSRSV0001)

    ## Enable-SqlDscRsSecureConnection
    Enable_SqlDscRsSecureConnection_Enabling = Enabling secure connection for Reporting Services instance '{0}'.
    Enable_SqlDscRsSecureConnection_ShouldProcessDescription = Enabling secure connection (secure connection level 1) for the Reporting Services instance '{0}'.
    Enable_SqlDscRsSecureConnection_ShouldProcessConfirmation = Are you sure you want to enable secure connection for the Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Enable_SqlDscRsSecureConnection_ShouldProcessCaption = Enable secure connection for Reporting Services instance
    Enable_SqlDscRsSecureConnection_FailedToEnable = Failed to enable secure connection for Reporting Services instance '{0}'. {1} (ESRSSC0001)

    ## Disable-SqlDscRsSecureConnection
    Disable_SqlDscRsSecureConnection_Disabling = Disabling secure connection for Reporting Services instance '{0}'.
    Disable_SqlDscRsSecureConnection_ShouldProcessDescription = Disabling secure connection (secure connection level 0) for the Reporting Services instance '{0}'.
    Disable_SqlDscRsSecureConnection_ShouldProcessConfirmation = Are you sure you want to disable secure connection for the Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Disable_SqlDscRsSecureConnection_ShouldProcessCaption = Disable secure connection for Reporting Services instance
    Disable_SqlDscRsSecureConnection_FailedToDisable = Failed to disable secure connection for Reporting Services instance '{0}'. {1} (DSRSSC0001)

    ## Get-RSServiceState
    Get_RSServiceState_CurrentState = Current service state: IsWindowsServiceEnabled = {0}, IsWebServiceEnabled = {1}. (GRSSS0001)
    Get_RSServiceState_NewState = New service state: EnableWindowsService = {0}, EnableWebService = {1}. (GRSSS0002)

    ## Start-SqlDscRSWindowsService
    Start_SqlDscRSWindowsService_Starting = Starting Windows service for Reporting Services instance '{0}'.
    Start_SqlDscRSWindowsService_ShouldProcessDescription = Starting Windows service for the Reporting Services instance '{0}'.
    Start_SqlDscRSWindowsService_ShouldProcessConfirmation = Are you sure you want to start the Windows service for the Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Start_SqlDscRSWindowsService_ShouldProcessCaption = Start Windows service for Reporting Services instance
    Start_SqlDscRSWindowsService_FailedToStart = Failed to start Windows service for Reporting Services instance '{0}'. (SSRSWS0001)

    ## Stop-SqlDscRSWindowsService
    Stop_SqlDscRSWindowsService_Stopping = Stopping Windows service for Reporting Services instance '{0}'.
    Stop_SqlDscRSWindowsService_ShouldProcessDescription = Stopping Windows service for the Reporting Services instance '{0}'.
    Stop_SqlDscRSWindowsService_ShouldProcessConfirmation = Are you sure you want to stop the Windows service for the Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Stop_SqlDscRSWindowsService_ShouldProcessCaption = Stop Windows service for Reporting Services instance
    Stop_SqlDscRSWindowsService_FailedToStop = Failed to stop Windows service for Reporting Services instance '{0}'. (SRSWS0001)

    ## Start-SqlDscRSWebService
    Start_SqlDscRSWebService_Starting = Starting web service for Reporting Services instance '{0}'.
    Start_SqlDscRSWebService_ShouldProcessDescription = Starting web service for the Reporting Services instance '{0}'.
    Start_SqlDscRSWebService_ShouldProcessConfirmation = Are you sure you want to start the web service for the Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Start_SqlDscRSWebService_ShouldProcessCaption = Start web service for Reporting Services instance
    Start_SqlDscRSWebService_FailedToStart = Failed to start web service for Reporting Services instance '{0}'. (SSRSWBS0001)

    ## Stop-SqlDscRSWebService
    Stop_SqlDscRSWebService_Stopping = Stopping web service for Reporting Services instance '{0}'.
    Stop_SqlDscRSWebService_ShouldProcessDescription = Stopping web service for the Reporting Services instance '{0}'.
    Stop_SqlDscRSWebService_ShouldProcessConfirmation = Are you sure you want to stop the web service for the Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Stop_SqlDscRSWebService_ShouldProcessCaption = Stop web service for Reporting Services instance
    Stop_SqlDscRSWebService_FailedToStop = Failed to stop web service for Reporting Services instance '{0}'. (SRSWBS0001)

    ## Invoke-RsCimMethod
    Invoke_RsCimMethod_FailedToInvokeMethod = Method {0}() failed after all attempts. Errors: {1} (IRCM0001)
    Invoke_RsCimMethod_NoErrorDetails = No error details were returned by the method. See HRESULT code for more information. (IRCM0002)
    Invoke_RsCimMethod_HResultError = HRESULT: {0}, Error: {1} (IRCM0003)
    Invoke_RsCimMethod_AttemptError = Attempt {0}: {1} (IRCM0004)
    Invoke_RsCimMethod_AttemptFailed = Attempt {0} failed with HRESULT {1}. (IRCM0005)
    Invoke_RsCimMethod_WaitingBeforeRetry = Waiting {0} seconds before retry attempt {1}. (IRCM0006)
    Invoke_RsCimMethod_AttemptFailedWithoutHResult = Attempt {0} failed. (IRCM0007)

    ## Test-SqlDscRSInstalled
    Test_SqlDscRSInstalled_Checking = Checking if Reporting Services instance '{0}' is installed.
    Test_SqlDscRSInstalled_Found = Reporting Services instance '{0}' was found.
    Test_SqlDscRSInstalled_NotFound = Reporting Services instance '{0}' was not found.

    ## ConvertTo-SqlDscEditionName
    ConvertTo_EditionName_ConvertingEditionId = Converting EditionId '{0}' to Edition name.
    ConvertTo_EditionName_UnknownEditionId = The EditionId '{0}' is unknown and could not be converted.

    ## Get-SqlDscServerProtocol
    ServerProtocol_GetState = Getting server protocol '{0}' information for instance '{1}' on server '{2}'.
    ServerProtocol_GetAllProtocols = Getting all server protocols for instance '{0}' on server '{1}'.
    ServerProtocol_ProtocolNotFound = Could not find server protocol '{0}' for instance '{1}' on server '{2}'.
    Get_SqlDscServerProtocol_ProtocolsUnavailable = Could not get the server protocol collection from the SQL Server instance. (GSDSP0001)

    ## Get-SqlDscServerProtocolTcpIp
    ServerProtocolTcpIp_GetIpAddressGroup = Getting TCP/IP address group '{0}' for instance '{1}' on server '{2}'.
    ServerProtocolTcpIp_GetAllIpAddressGroups = Getting all TCP/IP address groups for instance '{0}' on server '{1}'.
    ServerProtocolTcpIp_GetIpAddressGroupFromProtocol = Getting TCP/IP address group '{0}' from protocol object.
    ServerProtocolTcpIp_GetAllIpAddressGroupsFromProtocol = Getting all TCP/IP address groups from protocol object.
    ServerProtocolTcpIp_InvalidProtocol = The server protocol object is not the TCP/IP protocol. The protocol name is '{0}'.
    ServerProtocolTcpIp_IpAddressGroupNotFound = Could not find TCP/IP address group '{0}'.
    Get_SqlDscServerProtocolTcpIp_IpAddressesUnavailable = Could not get the IP address collection from the TCP/IP protocol. (GSDSPTI0001)

    ## Get-SqlDscServerProtocolName
    ServerProtocolName_GetProtocolMappings = Getting SQL Server protocol name mappings.

    ## Assert-SqlDscLogin
    Assert_Login_CheckingLogin = Checking if the principal '{0}' exists as a login on the instance '{1}'.
    Assert_Login_LoginMissing = The principal '{0}' does not exist as a login on the instance '{1}'.
    Assert_Login_LoginExists = The principal '{0}' exists as a login.

    ## Get-SqlDscRole
    Role_Get = Getting server roles from instance '{0}'.
    Role_GetAll = Getting all server roles.
    Role_Found = Found server role '{0}'.
    Get_SqlDscRole_NotFound = Server role '{0}' was not found. (GSDR0001)

    ## New-SqlDscRole
    Role_CreateFailed = Failed to create server role '{0}' on instance '{1}'.
    Role_AlreadyExists = Server role '{0}' already exists on instance '{1}'.
    Role_Create_ShouldProcessDescription = Creating the server role '{0}' on the instance '{1}'.
    Role_Create_ShouldProcessConfirmation = Are you sure you want to create the server role '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Role_Create_ShouldProcessCaption = Create server role on instance

    ## Remove-SqlDscRole
    Role_Remove = Removing server role '{0}' from instance '{1}'.
    Remove_SqlDscRole_NotFound = Server role '{0}' was not found. (RSDR0001)
    Role_RemoveFailed = Failed to remove server role '{0}' from instance '{1}'. (RSDR0003)
    Role_CannotRemoveBuiltIn = Cannot remove built-in server role '{0}'. (RSDR0002)
    Role_Remove_ShouldProcessDescription = Removing the server role '{0}' from the instance '{1}'.
    Role_Remove_ShouldProcessConfirmation = Are you sure you want to remove the server role '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Role_Remove_ShouldProcessCaption = Remove server role from instance

    ## New-SqlDscLogin
    Login_Add_ShouldProcessVerboseDescription = Creating the login '{0}' of type '{1}' on the instance '{2}'.
    Login_Add_ShouldProcessVerboseWarning = Are you sure you want to create the login '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Login_Add_ShouldProcessCaption = Create login on instance
    Login_Add_LoginCreated = Successfully created login '{0}' on the instance '{1}'.
    Login_Add_LoginAlreadyExists = The login '{0}' already exists on the instance '{1}'.

    ## Get-SqlDscDatabase
    Database_Get = Getting databases from instance '{0}'.
    Database_GetAll = Getting all databases.
    Database_Found = Found database '{0}'.
    Database_NotFound = Database '{0}' was not found.
    Database_FullTextCatalogRefreshFailed = Could not refresh full-text catalogs for database '{0}'. The catalog properties can be out of date. {1} (GSDD0003)

    ## New-SqlDscDatabase
    Database_Create = Creating database '{0}' on instance '{1}'.
    Database_Creating = Creating database '{0}'.
    Database_Created = Database '{0}' was created successfully.
    Database_CreateFailed = Failed to create database '{0}' on instance '{1}'.
    Database_AlreadyExists = Database '{0}' already exists on instance '{1}'.
    Database_InvalidCompatibilityLevel = The specified compatibility level '{0}' is not a valid compatibility level for the instance '{1}'.
    Database_InvalidCollation = The specified collation '{0}' is not a valid collation for the instance '{1}'.
    Database_CatalogCollationNotSupported = The parameter CatalogCollation is not supported on SQL Server instance '{0}' with version '{1}'. This parameter requires SQL Server 2019 (version 15) or later.
    Database_IsLedgerNotSupported = The parameter IsLedger is not supported on SQL Server instance '{0}' with version '{1}'. This parameter requires SQL Server 2022 (version 16) or later.
    Database_SnapshotSourceDatabaseNotFound = The source database '{0}' for the database snapshot does not exist on instance '{1}'.
    Database_CreatingSnapshot = Creating database snapshot '{0}' from source database '{1}'.
    Database_Create_ShouldProcessVerboseDescription = Creating the database '{0}' on the instance '{1}'.
    Database_Create_ShouldProcessVerboseWarning = Are you sure you want to create the database '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Database_Create_ShouldProcessCaption = Create database on instance

    ## Resume-SqlDscDatabase
    Database_Resume_ShouldProcessVerboseDescription = Bringing the database '{0}' online on the instance '{1}'.
    Database_Resume_ShouldProcessVerboseWarning = Are you sure you want to bring the database '{0}' online?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Database_Resume_ShouldProcessCaption = Bring database online
    Database_AlreadyOnline = Database '{0}' is already online (Status: {1}).
    Database_BringingOnline = Bringing database '{0}' online.
    Database_BroughtOnline = Database '{0}' was brought online successfully.
    Database_ResumeFailed = Failed to bring database '{0}' online.

    ## Suspend-SqlDscDatabase
    Database_Suspend_ShouldProcessVerboseDescription = Taking the database '{0}' offline on the instance '{1}'.
    Database_Suspend_ShouldProcessVerboseWarning = Are you sure you want to take the database '{0}' offline?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Database_Suspend_ShouldProcessCaption = Take database offline
    Database_AlreadyOffline = Database '{0}' is already offline (Status: {1}).
    Database_TakingOffline = Taking database '{0}' offline.
    Database_TakingOfflineWithForce = Taking database '{0}' offline with force (disconnecting active users).
    Database_KillingProcesses = Killing all processes for database '{0}'.
    Database_TakenOffline = Database '{0}' was taken offline successfully.
    Database_SuspendFailed = Failed to take database '{0}' offline.
    Database_KillProcessesFailed = Failed to kill processes for database '{0}'.

    ## New-SqlDscDatabaseSnapshot
    DatabaseSnapshot_Create = Creating database snapshot '{0}' from source database '{1}' on instance '{2}'. (NSDS0002)
    DatabaseSnapshot_EditionNotSupported = Database snapshots are not supported on SQL Server instance '{0}' with edition '{1}'. Snapshots are only supported in Enterprise, Developer, and Evaluation editions. (NSDS0001)
    New_SqlDscDatabaseSnapshot_SourceFileGroupsMissing = No file groups were returned for source database '{0}'. (NSDS0003)
    New_SqlDscDatabaseSnapshot_SourceFilesMissing = No file collection was returned for file group '{1}' in source database '{0}'. (NSDS0004)
    New_SqlDscDatabaseSnapshot_SourceFileNameMissing = The physical file name for data file '{1}' in source database '{0}' is missing. (NSDS0005)

    ## New-SqlDscFileGroup
    FileGroup_Create_ShouldProcessDescription = Creating the filegroup '{0}' for database '{1}' on instance '{2}'. (NSDFG0001)
    FileGroup_Create_ShouldProcessConfirmation = Are you sure you want to create the filegroup '{0}'? (NSDFG0002)
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    FileGroup_Create_ShouldProcessCaption = Create filegroup for database
    FileGroup_DatabaseMissingServerObject = The Database object must have a Server object attached to the Parent property. (NSDFG0003)

    ## Add-SqlDscFileGroup
    AddSqlDscFileGroup_Add_ShouldProcessDescription = Adding the filegroup '{0}' to database '{1}'. (ASDFG0001)
    AddSqlDscFileGroup_Add_ShouldProcessConfirmation = Are you sure you want to add the filegroup '{0}'? (ASDFG0002)
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    AddSqlDscFileGroup_Add_ShouldProcessCaption = Add filegroup to database

    ## New-SqlDscDataFile
    DataFile_Create_ShouldProcessDescription = Creating the data file '{0}' for filegroup '{1}'. (NSDDF0001)
    DataFile_Create_ShouldProcessConfirmation = Are you sure you want to create the data file '{0}'? (NSDDF0002)
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DataFile_Create_ShouldProcessCaption = Create data file for filegroup
    DataFile_PrimaryFileMustBeInPrimaryFileGroup = The primary file must reside in the PRIMARY filegroup. (NSDDF0003)

    ## Set-SqlDscDatabaseProperty
    Database_Set = Setting properties of database '{0}' on instance '{1}'. (SSDDP0001)
    Database_Updating = Updating database '{0}'. (SSDDP0002)
    Database_Updated = Database '{0}' was updated successfully. (SSDDP0003)
    Database_SetFailed = Failed to set properties of database '{0}' on instance '{1}'. (SSDDP0004)
    Database_UpdatingProperty = Setting property '{0}' to '{1}'. (SSDDP0005)
    Database_PropertyAlreadySet = Property '{0}' is already set to '{1}'. (SSDDP0006)
    Database_NoPropertiesChanged = No properties were changed for database '{0}'. (SSDDP0007)
    Database_Set_ShouldProcessVerboseDescription = Setting properties of the database '{0}' on the instance '{1}'.
    Database_Set_ShouldProcessVerboseWarning = Are you sure you want to modify the database '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Database_Set_ShouldProcessCaption = Set database properties on instance
    Set_SqlDscDatabaseProperty_InvalidCompatibilityLevel = The specified compatibility level '{0}' is not a valid compatibility level for the instance '{1}'. (SSDDP0008)
    Set_SqlDscDatabaseProperty_InvalidCollation = The specified collation '{0}' is not a valid collation for the instance '{1}'. (SSDDP0009)
    Set_SqlDscDatabaseProperty_PropertyNotFound = The property '{0}' does not exist on database '{1}'. This might be due to the property not being supported on this SQL Server version. (SSDDP0010)

    ## Get-SqlDscCompatibilityLevel
    GetCompatibilityLevel_GettingForInstance = Getting supported compatibility levels for instance '{0}' (version {1}).
    GetCompatibilityLevel_GettingForVersion = Getting supported compatibility levels for SQL Server version '{0}' (major version {1}).
    GetCompatibilityLevel_Found = Found {0} supported compatibility level(s) for SQL Server major version {1}.
    GetCompatibilityLevel_SmoTooOld = The loaded SMO library does not support SQL Server major version {0}. Returning compatibility levels up to {1} (expected maximum {2}). Consider updating the SqlServer PowerShell module to support newer SQL Server versions.

    ## Set-SqlDscDatabaseOwner
    DatabaseOwner_Updating = Setting owner of database '{0}' to '{1}'. (SSDDO0001)
    DatabaseOwner_Updated = Owner of database '{0}' was set to '{1}'. (SSDDO0002)
    DatabaseOwner_OwnerAlreadyCorrect = Owner of database '{0}' is already set to '{1}'. (SSDDO0003)
    DatabaseOwner_SetFailed = Failed to set owner of database '{0}' to '{1}'. (SSDDO0004)
    DatabaseOwner_Set_ShouldProcessVerboseDescription = Setting the owner of the database '{0}' to '{1}' on the instance '{2}'.
    DatabaseOwner_Set_ShouldProcessVerboseWarning = Are you sure you want to change the owner of the database '{0}' to '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseOwner_Set_ShouldProcessCaption = Set database owner on instance

    ## Set-SqlDscDatabaseDefaultFileGroup
    DatabaseDefaultFileGroup_Updating_DefaultFileGroup = Setting default filegroup of database '{0}' to '{1}'. (SSDDFG0001)
    DatabaseDefaultFileGroup_Updated_DefaultFileGroup = Default filegroup of database '{0}' was set to '{1}'. (SSDDFG0002)
    DatabaseDefaultFileGroup_AlreadyCorrect_DefaultFileGroup = Default filegroup of database '{0}' is already set to '{1}'. (SSDDFG0003)
    DatabaseDefaultFileGroup_SetFailed_DefaultFileGroup = Failed to set default filegroup of database '{0}' to '{1}'. (SSDDFG0004)
    DatabaseDefaultFileGroup_Set_ShouldProcessVerboseDescription_DefaultFileGroup = Setting the default filegroup of the database '{0}' to '{1}' on the instance '{2}'.
    DatabaseDefaultFileGroup_Set_ShouldProcessVerboseWarning_DefaultFileGroup = Are you sure you want to change the default filegroup of the database '{0}' to '{1}'?
    DatabaseDefaultFileGroup_Updating_DefaultFileStreamFileGroup = Setting default FILESTREAM filegroup of database '{0}' to '{1}'. (SSDDFG0005)
    DatabaseDefaultFileGroup_Updated_DefaultFileStreamFileGroup = Default FILESTREAM filegroup of database '{0}' was set to '{1}'. (SSDDFG0006)
    DatabaseDefaultFileGroup_AlreadyCorrect_DefaultFileStreamFileGroup = Default FILESTREAM filegroup of database '{0}' is already set to '{1}'. (SSDDFG0007)
    DatabaseDefaultFileGroup_SetFailed_DefaultFileStreamFileGroup = Failed to set default FILESTREAM filegroup of database '{0}' to '{1}'. (SSDDFG0008)
    DatabaseDefaultFileGroup_Set_ShouldProcessVerboseDescription_DefaultFileStreamFileGroup = Setting the default FILESTREAM filegroup of the database '{0}' to '{1}' on the instance '{2}'.
    DatabaseDefaultFileGroup_Set_ShouldProcessVerboseWarning_DefaultFileStreamFileGroup = Are you sure you want to change the default FILESTREAM filegroup of the database '{0}' to '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseDefaultFileGroup_WrongType = Filegroup '{0}' in database '{1}' must be of type '{2}'. (SSDDFG0009)
    DatabaseDefaultFileGroup_NotFound = Filegroup '{0}' was not found in database '{1}'. (SSDDFG0010)
    DatabaseDefaultFileGroup_Set_ShouldProcessCaption = Set database default filegroup on instance

    ## Set-SqlDscDatabaseDefaultFullTextCatalog
    DatabaseDefaultFullTextCatalog_Updating = Setting default full-text catalog of database '{0}' to '{1}'. (SSDDF0001)
    DatabaseDefaultFullTextCatalog_Updated = Default full-text catalog of database '{0}' was set to '{1}'. (SSDDF0002)
    DatabaseDefaultFullTextCatalog_AlreadyCorrect = Default full-text catalog of database '{0}' is already set to '{1}'. (SSDDF0003)
    DatabaseDefaultFullTextCatalog_SetFailed = Failed to set default full-text catalog of database '{0}' to '{1}'. (SSDDF0004)
    DatabaseDefaultFullTextCatalog_NotFound = Full-text catalog '{0}' was not found in database '{1}'. (SSDDF0005)
    DatabaseDefaultFullTextCatalog_RefreshAfterSetFailed = SQL Server set '{1}' as the default full-text catalog for database '{0}'. The catalog refresh failed. Cached flags can be out of date. Use Get-SqlDscDatabase -Refresh to check the default. (SSDDF0006)
    DatabaseDefaultFullTextCatalog_Set_ShouldProcessVerboseDescription = Setting the default full-text catalog of the database '{0}' to '{1}' on the instance '{2}'.
    DatabaseDefaultFullTextCatalog_Set_ShouldProcessVerboseWarning = Are you sure you want to change the default full-text catalog of the database '{0}' to '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseDefaultFullTextCatalog_Set_ShouldProcessCaption = Set database default full-text catalog on instance

    ## Enable-SqlDscDatabaseSnapshotIsolation
    DatabaseSnapshotIsolation_Enabling = Enabling snapshot isolation for database '{0}'. (ESDSI0002)
    DatabaseSnapshotIsolation_Enabled = Snapshot isolation for database '{0}' was enabled. (ESDSI0003)
    DatabaseSnapshotIsolation_AlreadyEnabled = Snapshot isolation for database '{0}' is already enabled. (ESDSI0004)
    DatabaseSnapshotIsolation_EnableFailed = Failed to enable snapshot isolation for database '{0}'. (ESDSI0001)
    DatabaseSnapshotIsolation_Enable_ShouldProcessVerboseDescription = Enabling snapshot isolation for the database '{0}' on the instance '{1}'.
    DatabaseSnapshotIsolation_Enable_ShouldProcessVerboseWarning = Are you sure you want to enable snapshot isolation for the database '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseSnapshotIsolation_Enable_ShouldProcessCaption = Enable snapshot isolation on database

    ## Disable-SqlDscDatabaseSnapshotIsolation
    DatabaseSnapshotIsolation_Disabling = Disabling snapshot isolation for database '{0}'. (DSDSI0002)
    DatabaseSnapshotIsolation_Disabled = Snapshot isolation for database '{0}' was disabled. (DSDSI0003)
    DatabaseSnapshotIsolation_AlreadyDisabled = Snapshot isolation for database '{0}' is already disabled. (DSDSI0004)
    DatabaseSnapshotIsolation_DisableFailed = Failed to disable snapshot isolation for database '{0}'. (DSDSI0001)
    DatabaseSnapshotIsolation_Disable_ShouldProcessVerboseDescription = Disabling snapshot isolation for the database '{0}' on the instance '{1}'.
    DatabaseSnapshotIsolation_Disable_ShouldProcessVerboseWarning = Are you sure you want to disable snapshot isolation for the database '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseSnapshotIsolation_Disable_ShouldProcessCaption = Disable snapshot isolation on database

    ## Remove-SqlDscDatabase
    Database_RemoveFailed = Failed to remove database '{0}' from instance '{1}'.
    Database_CannotRemoveSystem = Cannot remove system database '{0}'.
    Database_DroppingConnections = Dropping all active connections to database '{0}'.
    Database_DropConnectionsFailed = Failed to drop active connections for database '{0}'.
    Database_Remove_ShouldProcessDescription = Removing the database '{0}' from the instance '{1}'.
    Database_Remove_ShouldProcessConfirmation = Are you sure you want to remove the database '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Database_Remove_ShouldProcessCaption = Remove database from instance
    Remove_SqlDscDatabase_NotFound = Database '{0}' was not found.

    ## Backup-SqlDscDatabase
    Backup_SqlDscDatabase_NotFound = Database '{0}' was not found. (BSDD0001)
    Database_Backup_BackingUp = Performing {0} backup of database '{1}' to '{2}'. (BSDD0005)
    Database_Backup_Success = Successfully completed {0} backup of database '{1}'. (BSDD0006)
    Database_Backup_Failed = Failed to perform {0} backup of database '{1}' on instance '{2}'. (BSDD0004)
    Database_Backup_LogBackupSimpleRecoveryModel = Cannot perform transaction log backup on database '{0}' because the database uses the Simple recovery model. Transaction log backups require the Full or Bulk-Logged recovery model. (BSDD0002)
    Database_Backup_DatabaseNotOnline = Cannot backup database '{0}' because it is not online. Current status: '{1}'. (BSDD0003)
    Database_Backup_ShouldProcessVerboseDescription = Performing {0} backup of database '{1}' to '{2}'.
    Database_Backup_ShouldProcessVerboseWarning = Are you sure you want to perform a {0} backup of database '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Database_Backup_ShouldProcessCaption = Backup database

    ## Restore-SqlDscDatabase
    Restore_SqlDscDatabase_DatabaseExists = Cannot restore to database '{0}' because it already exists. Use the ReplaceDatabase parameter to overwrite the existing database. (RSDD0001)
    Restore_SqlDscDatabase_Failed = Failed to perform {0} restore to database '{1}' on instance '{2}'. (RSDD0003)
    Restore_SqlDscDatabase_Restoring = Performing {0} restore to database '{1}' from '{2}'. (RSDD0004)
    Restore_SqlDscDatabase_Success = Successfully completed {0} restore to database '{1}'. (RSDD0005)
    Restore_SqlDscDatabase_ShouldProcessVerboseDescription = Performing {0} restore to database '{1}' from '{2}' on instance '{3}'.
    Restore_SqlDscDatabase_ShouldProcessVerboseWarning = Are you sure you want to perform a {0} restore to database '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Restore_SqlDscDatabase_ShouldProcessCaption = Restore database
    Restore_SqlDscDatabase_StandbyConflict = The Standby parameter cannot be used together with NoRecovery. Use either Standby or NoRecovery, but not both. (RSDD0006)
    Restore_SqlDscDatabase_RestoreType_Full = full
    Restore_SqlDscDatabase_RestoreType_Differential = differential
    Restore_SqlDscDatabase_RestoreType_Log = transaction log
    Restore_SqlDscDatabase_RestoreType_Files = file

    ## Test-SqlDscBackupFile
    Test_SqlDscBackupFile_Verifying = Verifying backup file '{0}'. (TSBF0001)
    Test_SqlDscBackupFile_VerifySuccess = Backup file '{0}' verification completed successfully. (TSBF0002)
    Test_SqlDscBackupFile_VerifyFailed = Backup file '{0}' verification failed. {1} (TSBF0003)
    Test_SqlDscBackupFile_Error = Failed to verify backup file '{0}'. (TSBF0004)

    ## Get-SqlDscBackupFileList
    Get_SqlDscBackupFileList_Reading = Reading file list from backup file '{0}'. (GSBFL0001)
    Get_SqlDscBackupFileList_Failed = Failed to read file list from backup file '{0}'. (GSBFL0002)

    ## Test-SqlDscIsDatabase
    IsDatabase_Test = Testing if database '{0}' exists on instance '{1}'. (TSID0001)

    ## Test-SqlDscDatabaseProperty
    DatabaseProperty_TestingProperties = Testing properties of database '{0}' on instance '{1}'. (TSDDP0001)
    DatabaseProperty_TestingPropertiesFromObject = Testing properties of database '{0}' on instance '{1}' using database object. (TSDDP0002)
    DatabaseProperty_PropertyWrong = The database '{0}' property '{1}' has the value '{2}', but expected it to have the value '{3}'. (TSDDP0003)
    DatabaseProperty_PropertyCorrect = The database '{0}' property '{1}' has the expected value '{2}'. (TSDDP0004)
    DatabaseProperty_PropertyNotFound = The property '{0}' does not exist on database '{1}'. This might be due to the property not being supported on this SQL Server version. (TSDDP0005)

    ## Set-SqlDscDatabaseDefault
    DatabaseDefault_Set = Setting default objects of database '{0}' on instance '{1}'. (SSDDD0001)
    DatabaseDefault_Updated = Database '{0}' default objects were updated successfully. (SSDDD0002)
    DatabaseDefault_SetFailed = Failed to set default objects of database '{0}' on instance '{1}'. (SSDDD0003)
    DatabaseDefault_SetFileGroup_ShouldProcessVerboseDescription = Setting the default filegroup of database '{0}' to '{1}' on instance '{2}'.
    DatabaseDefault_SetFileGroup_ShouldProcessVerboseWarning = Are you sure you want to set the default filegroup of database '{0}' to '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseDefault_SetFileGroup_ShouldProcessCaption = Set database default filegroup
    DatabaseDefault_SetFileStreamFileGroup_ShouldProcessVerboseDescription = Setting the default FILESTREAM filegroup of database '{0}' to '{1}' on instance '{2}'.
    DatabaseDefault_SetFileStreamFileGroup_ShouldProcessVerboseWarning = Are you sure you want to set the default FILESTREAM filegroup of database '{0}' to '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseDefault_SetFileStreamFileGroup_ShouldProcessCaption = Set database default FILESTREAM filegroup
    DatabaseDefault_SetFullTextCatalog_ShouldProcessVerboseDescription = Setting the default Full-Text catalog of database '{0}' to '{1}' on instance '{2}'.
    DatabaseDefault_SetFullTextCatalog_ShouldProcessVerboseWarning = Are you sure you want to set the default Full-Text catalog of database '{0}' to '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    DatabaseDefault_SetFullTextCatalog_ShouldProcessCaption = Set database default Full-Text catalog

    ## Get-AgentAlertObject
    Get_AgentAlertObject_GettingAlert = Getting SQL Agent Alert '{0}'. (GAAO0001)

    ## Get-SqlDscAgentAlert
    Get_SqlDscAgentAlert_GettingAlerts = Getting SQL Agent Alerts from instance '{0}'. (GSAA0001)
    Get_SqlDscAgentAlert_ReturningAllAlerts = Returning all {0} SQL Agent Alerts. (GSAA0005)

    ## New-SqlDscAgentAlert
    New_SqlDscAgentAlert_AlertAlreadyExists = SQL Agent Alert '{0}' already exists. (NSAA0001)
    New_SqlDscAgentAlert_CreatingAlert = Creating SQL Agent Alert '{0}'. (NSAA0002)
    New_SqlDscAgentAlert_AlertCreated = SQL Agent Alert '{0}' was created successfully. (NSAA0003)
    New_SqlDscAgentAlert_CreateFailed = Failed to create SQL Agent Alert '{0}'. (NSAA0004)
    New_SqlDscAgentAlert_SettingSeverity = Setting severity '{0}' for SQL Agent Alert '{1}'. (NSAA0005)
    New_SqlDscAgentAlert_SettingMessageId = Setting message ID '{0}' for SQL Agent Alert '{1}'. (NSAA0006)
    New_SqlDscAgentAlert_CreateShouldProcessVerboseDescription = Creating the SQL Agent Alert '{0}' on the instance '{1}'.
    New_SqlDscAgentAlert_CreateShouldProcessVerboseWarning = Are you sure you want to create the SQL Agent Alert '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    New_SqlDscAgentAlert_CreateShouldProcessCaption = Create SQL Agent Alert on instance

    ## Set-SqlDscAgentAlert
    Set_SqlDscAgentAlert_RefreshingServerObject = Refreshing server object's alerts collection. (SSAA0001)
    Set_SqlDscAgentAlert_AlertNotFound = SQL Agent Alert '{0}' was not found. (SSAA0002)
    Set_SqlDscAgentAlert_UpdatingAlert = Updating SQL Agent Alert '{0}'. (SSAA0003)
    Set_SqlDscAgentAlert_SettingSeverity = Setting severity '{0}' for SQL Agent Alert '{1}'. (SSAA0004)
    Set_SqlDscAgentAlert_SettingMessageId = Setting message ID '{0}' for SQL Agent Alert '{1}'. (SSAA0005)
    Set_SqlDscAgentAlert_AlertUpdated = SQL Agent Alert '{0}' was updated successfully. (SSAA0006)
    Set_SqlDscAgentAlert_NoChangesNeeded = No changes needed for SQL Agent Alert '{0}'. (SSAA0007)
    Set_SqlDscAgentAlert_UpdateFailed = Failed to update SQL Agent Alert '{0}'. (SSAA0008)
    Set_SqlDscAgentAlert_SeverityAlreadyCorrect = Severity '{0}' for SQL Agent Alert '{1}' is already correct. (SSAA0009)
    Set_SqlDscAgentAlert_MessageIdAlreadyCorrect = Message ID '{0}' for SQL Agent Alert '{1}' is already correct. (SSAA0010)
    Set_SqlDscAgentAlert_UpdateShouldProcessVerboseDescription = Updating the SQL Agent Alert '{0}' on the instance '{1}'.
    Set_SqlDscAgentAlert_UpdateShouldProcessVerboseWarning = Are you sure you want to update the SQL Agent Alert '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscAgentAlert_UpdateShouldProcessCaption = Update SQL Agent Alert on instance

    ## Remove-SqlDscAgentAlert
    Remove_SqlDscAgentAlert_RefreshingServerObject = Refreshing server object's alerts collection. (RSAA0001)
    Remove_SqlDscAgentAlert_AlertNotFound = SQL Agent Alert '{0}' was not found. (RSAA0002)
    Remove_SqlDscAgentAlert_RemovingAlert = Removing SQL Agent Alert '{0}'. (RSAA0003)
    Remove_SqlDscAgentAlert_AlertRemoved = SQL Agent Alert '{0}' was removed successfully. (RSAA0004)
    Remove_SqlDscAgentAlert_RemoveFailed = Failed to remove SQL Agent Alert '{0}'. (RSAA0005)
    Remove_SqlDscAgentAlert_RemoveShouldProcessVerboseDescription = Removing the SQL Agent Alert '{0}' on the instance '{1}'.
    Remove_SqlDscAgentAlert_RemoveShouldProcessVerboseWarning = Are you sure you want to remove the SQL Agent Alert '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscAgentAlert_RemoveShouldProcessCaption = Remove SQL Agent Alert on instance

    ## Test-SqlDscIsAgentAlert
    Test_SqlDscIsAgentAlert_TestingAlert = Testing if the SQL Agent Alert '{0}' exists. (TSIAA0001)
    Test_SqlDscIsAgentAlert_AlertNotFound = SQL Agent Alert '{0}' was not found. (TSIAA0002)
    Test_SqlDscIsAgentAlert_AlertFound = SQL Agent Alert '{0}' was found. (TSIAA0003)

    ## Test-SqlDscAgentAlertProperty
    Test_SqlDscAgentAlertProperty_AlertNotFound = SQL Agent Alert '{0}' was not found. (TSDAAP0001)

    ## Get-SqlDscAgentOperator
    Get_SqlDscAgentOperator_GettingOperator = Getting SQL Agent Operator '{0}'. (GSAO0003)
    Get_SqlDscAgentOperator_GettingOperators = Getting SQL Agent Operators from instance '{0}'. (GSAO0001)
    Get_SqlDscAgentOperator_ReturningAllOperators = Returning all {0} SQL Agent Operators. (GSAO0002)

    ## New-SqlDscAgentOperator
    New_SqlDscAgentOperator_OperatorAlreadyExists = SQL Agent Operator '{0}' already exists. (NSAO0001)
    New_SqlDscAgentOperator_CreateFailed = Failed to create SQL Agent Operator '{0}'. (NSAO0004)
    New_SqlDscAgentOperator_CreateShouldProcessVerboseDescription = Creating the SQL Agent Operator '{0}' on the instance '{1}'.
    New_SqlDscAgentOperator_CreateShouldProcessVerboseWarning = Are you sure you want to create the SQL Agent Operator '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    New_SqlDscAgentOperator_CreateShouldProcessCaption = Create SQL Agent Operator on instance

    ## Set-SqlDscAgentOperator
    Set_SqlDscAgentOperator_RefreshingServerObject = Refreshing server object's operators collection. (SSAO0001)
    Set_SqlDscAgentOperator_UpdateFailed = Failed to update SQL Agent Operator '{0}'. (SSAO0007)
    Set_SqlDscAgentOperator_UpdateShouldProcessVerboseDescription = Updating the SQL Agent Operator '{0}' on the instance '{1}' with parameters:{2}
    Set_SqlDscAgentOperator_UpdateShouldProcessVerboseWarning = Are you sure you want to update the SQL Agent Operator '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscAgentOperator_UpdateShouldProcessCaption = Update SQL Agent Operator on instance

    ## Remove-SqlDscAgentOperator
    Remove_SqlDscAgentOperator_RemoveFailed = Failed to remove SQL Agent Operator '{0}'. (RSAO0005)
    Remove_SqlDscAgentOperator_RemoveShouldProcessVerboseDescription = Removing the SQL Agent Operator '{0}' on the instance '{1}'.
    Remove_SqlDscAgentOperator_RemoveShouldProcessVerboseWarning = Are you sure you want to remove the SQL Agent Operator '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscAgentOperator_RemoveShouldProcessCaption = Remove SQL Agent Operator on instance
    Remove_SqlDscAgentOperator_OperatorNotFound = SQL Agent Operator '{0}' was not found. (RSAO0002)

    ## Test-SqlDscIsAgentOperator
    Test_SqlDscIsAgentOperator_TestingOperator = Testing if the SQL Agent Operator '{0}' exists and has the desired properties. (TISAO0001)
    Test_SqlDscIsAgentOperator_OperatorNotFound = SQL Agent Operator '{0}' was not found. (TISAO0002)
    Test_SqlDscIsAgentOperator_OperatorFound = SQL Agent Operator '{0}' was found. (TISAO0003)

    ## Enable-SqlDscAgentOperator
    Enable_SqlDscAgentOperator_EnableFailed = Failed to enable SQL Agent Operator '{0}'. (ESAO0005)
    Enable_SqlDscAgentOperator_ShouldProcessVerboseDescription = Enabling the SQL Agent Operator '{0}' on the instance '{1}'.
    Enable_SqlDscAgentOperator_ShouldProcessVerboseWarning = Are you sure you want to enable the SQL Agent Operator '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Enable_SqlDscAgentOperator_ShouldProcessCaption = Enable SQL Agent Operator on instance

    ## Disable-SqlDscAgentOperator
    Disable_SqlDscAgentOperator_DisableFailed = Failed to disable SQL Agent Operator '{0}'. (DSAO0005)
    Disable_SqlDscAgentOperator_ShouldProcessVerboseDescription = Disabling the SQL Agent Operator '{0}' on the instance '{1}'.
    Disable_SqlDscAgentOperator_ShouldProcessVerboseWarning = Are you sure you want to disable the SQL Agent Operator '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Disable_SqlDscAgentOperator_ShouldProcessCaption = Disable SQL Agent Operator on instance

    ## Agent Operator common
    AgentOperator_NotFound = The SQL Agent Operator '{0}' was not found. (AO0001)

    ## Get-AgentOperatorObject
    Get_AgentOperatorObject_GettingOperator = Getting SQL Agent Operator '{0}' from server object. (GAOO0002)
    Get_AgentOperatorObject_RefreshingOperators = Refreshing SQL Agent Operators collection. (GAOO0003)

    ## ConvertTo-FormattedParameterDescription
    ConvertTo_FormattedParameterDescription_NoParametersToUpdate = (no parameters to update)

    ## Get-SqlDscSetupLog
    Get_SqlDscSetupLog_SearchingForFile = Searching for '{0}' in path '{1}'. (GSDSL0001)
    Get_SqlDscSetupLog_FileFound = Found setup log file at '{0}'. (GSDSL0002)
    Get_SqlDscSetupLog_FileNotFound = Setup log file '{0}' not found. (GSDSL0003)
    Get_SqlDscSetupLog_Header = ==== SQL Server Setup {0} (from {1}) ==== (GSDSL0004)
    Get_SqlDscSetupLog_Footer = ==== End of {0} ==== (GSDSL0005)
    Get_SqlDscSetupLog_PathNotFound = Path '{0}' does not exist. (GSDSL0006)

    ## Invoke-SqlDscScalarQuery
    Invoke_SqlDscScalarQuery_ExecutingQuery = Executing the scalar query `{0}`. (ISDSQ0001)
    Invoke_SqlDscScalarQuery_FailedToExecute = Failed to execute scalar query: {0} (ISDSQ0002)

    ## Get-SqlDscDateTime
    Get_SqlDscDateTime_RetrievingDateTime = Retrieving date and time using {0}(). (GSDD0001)
    Get_SqlDscDateTime_FailedToRetrieve = Failed to retrieve date and time using {0}(): {1} (GSDD0002)

    ## Get-SqlDscRSPackage
    Get_SqlDscRSPackage_GettingVersionFromFile = Getting version information from file '{0}'. (GSDRSP0001)
    Get_SqlDscRSPackage_InvalidProductName = The product name '{0}' is not a valid Reporting Services package. Expected product names are: '{1}'. Use the Force parameter to skip this validation. (GSDRSP0002)
    Get_SqlDscRSPackage_ReturningVersionInfo = Returning version information for '{0}' version '{1}'. (GSDRSP0003)

    ## Get-OperatingSystem
    Get_OperatingSystem_Getting = Getting operating system information.
    Get_OperatingSystem_FailedToGet = Failed to get operating system information. Unable to find WMI object Win32_OperatingSystem. (GOS0001)
    Get_OperatingSystem_MissingLanguage = The Win32_OperatingSystem result does not specify an operating system language. (GOS0002)

    ## Get-SqlDscRSUrlReservation
    Get_SqlDscRSUrlReservation_Getting = Getting URL reservations for Reporting Services instance '{0}'.
    Get_SqlDscRSUrlReservation_FailedToGet = Failed to get URL reservations for Reporting Services instance '{0}'. (GSRUR0001)

    ## Add-SqlDscRSUrlReservation
    Add_SqlDscRSUrlReservation_Adding = Adding URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Add_SqlDscRSUrlReservation_ShouldProcessDescription = Adding URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Add_SqlDscRSUrlReservation_ShouldProcessConfirmation = Are you sure you want to add URL reservation '{0}' for application '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Add_SqlDscRSUrlReservation_ShouldProcessCaption = Add URL reservation for Reporting Services instance
    Add_SqlDscRSUrlReservation_FailedToAdd = Failed to add URL reservation for Reporting Services instance '{0}'. (ASRUR0001)

    ## Remove-SqlDscRSUrlReservation
    Remove_SqlDscRSUrlReservation_Removing = Removing URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Remove_SqlDscRSUrlReservation_ShouldProcessDescription = Removing URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Remove_SqlDscRSUrlReservation_ShouldProcessConfirmation = Are you sure you want to remove URL reservation '{0}' for application '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscRSUrlReservation_ShouldProcessCaption = Remove URL reservation for Reporting Services instance
    Remove_SqlDscRSUrlReservation_FailedToRemove = Failed to remove URL reservation for Reporting Services instance '{0}'. (RSRUR0001)

    ## Set-SqlDscRSUrlReservation
    Set_SqlDscRSUrlReservation_ShouldProcessVerboseDescription = Setting URL reservations for application '{0}' on Reporting Services instance '{1}'.
    Set_SqlDscRSUrlReservation_ShouldProcessVerboseWarning = Are you sure you want to set URL reservations for application '{0}' on Reporting Services instance '{1}'? Existing reservations not in the specified list will be removed.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSUrlReservation_ShouldProcessCaption = Set URL reservations for Reporting Services instance
    Set_SqlDscRSUrlReservation_CurrentUrls = Current URL reservations for application '{0}': {1}
    Set_SqlDscRSUrlReservation_DesiredUrls = Desired URL reservations for application '{0}': {1}
    Set_SqlDscRSUrlReservation_RemovingUrl = Removing URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Set_SqlDscRSUrlReservation_AddingUrl = Adding URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Set_SqlDscRSUrlReservation_RecreatingUrl = Recreating URL reservation '{0}' for application '{1}' on Reporting Services instance '{2}'. (SSRUR0001)
    Set_SqlDscRSUrlReservation_Recreate_ShouldProcessVerboseDescription = Recreating all URL reservations on Reporting Services instance '{0}'.
    Set_SqlDscRSUrlReservation_Recreate_ShouldProcessVerboseWarning = Are you sure you want to recreate all URL reservations on Reporting Services instance '{0}'? All existing reservations will be removed and re-added.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSUrlReservation_Recreate_ShouldProcessCaption = Recreate URL reservations for Reporting Services instance
    Set_SqlDscRSUrlReservation_NoReservationsToRecreate = No URL reservations found to recreate on Reporting Services instance '{0}'.

    ## Set-SqlDscRSVirtualDirectory
    Set_SqlDscRSVirtualDirectory_Setting = Setting virtual directory '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Set_SqlDscRSVirtualDirectory_ShouldProcessDescription = Setting virtual directory '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Set_SqlDscRSVirtualDirectory_ShouldProcessConfirmation = Are you sure you want to set virtual directory '{0}' for application '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSVirtualDirectory_ShouldProcessCaption = Set virtual directory for Reporting Services instance
    Set_SqlDscRSVirtualDirectory_FailedToSet = Failed to set virtual directory for Reporting Services instance '{0}'. (SSRSVD0001)

    ## Request-SqlDscRSDatabaseScript
    Request_SqlDscRSDatabaseScript_Generating = Generating database creation script for database '{0}' for Reporting Services instance '{1}'.
    Request_SqlDscRSDatabaseScript_FailedToGenerate = Failed to generate database creation script for Reporting Services instance '{0}'. (RSRDBS0001)
    Request_SqlDscRSDatabaseScript_ServiceNotRunning = The Reporting Services service '{0}' for instance '{1}' is not running. Start the service before generating the database creation script. (RSRDBS0002)

    ## Request-SqlDscRSDatabaseRightsScript
    Request_SqlDscRSDatabaseRightsScript_Generating = Generating database rights script for database '{0}' and user '{1}' for Reporting Services instance '{2}'.
    Request_SqlDscRSDatabaseRightsScript_FailedToGenerate = Failed to generate database rights script for Reporting Services instance '{0}'. (RSRDBRS0001)
    Request_SqlDscRSDatabaseRightsScript_InvalidUserNameFormat = When using IsRemote with Windows authentication, the UserName must be in the format '<domain>\<username>'. The provided value '{0}' is not in the correct format.

    ## Set-SqlDscRSDatabaseConnection
    Set_SqlDscRSDatabaseConnection_Setting = Setting report server database connection to database '{0}' on server '{1}' for Reporting Services instance '{2}'.
    Set_SqlDscRSDatabaseConnection_ShouldProcessDescription = Setting report server database connection to database '{0}' on server '{1}' for Reporting Services instance '{2}'.
    Set_SqlDscRSDatabaseConnection_ShouldProcessConfirmation = Are you sure you want to set the report server database connection to database '{0}' on server '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSDatabaseConnection_ShouldProcessCaption = Set report server database connection for Reporting Services instance
    Set_SqlDscRSDatabaseConnection_FailedToSet = Failed to set report server database connection for Reporting Services instance '{0}'. (SSRSDC0001)
    Set_SqlDscRSDatabaseConnection_CredentialRequired = The Credential parameter is required when Type is '{0}'. (SSRSDC0002)

    ## Restart-SqlDscRSService
    Restart_SqlDscRSService_GettingService = Getting service information for '{0}'.
    Restart_SqlDscRSService_ServiceNotFound = Failed to get service '{0}'. (RSRSRS0001)
    Restart_SqlDscRSService_ShouldProcessDescription = Restarting Reporting Services service '{0}'.
    Restart_SqlDscRSService_ShouldProcessConfirmation = Are you sure you want to restart the Reporting Services service '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Restart_SqlDscRSService_ShouldProcessCaption = Restart Reporting Services service
    Restart_SqlDscRSService_WaitingBeforeStart = Waiting {0} seconds before starting service '{1}'.
    Restart_SqlDscRSService_StartingDependentService = Starting dependent service '{0}'.

    ## Get-SqlDscRSSslCertificateBinding
    Get_SqlDscRSSslCertificateBinding_Getting = Getting SSL certificate bindings for Reporting Services instance '{0}'.
    Get_SqlDscRSSslCertificateBinding_FailedToGet = Failed to get SSL certificate bindings for Reporting Services instance '{0}'. (GSRSSCB0001)

    ## Add-SqlDscRSSslCertificateBinding
    Add_SqlDscRSSslCertificateBinding_Adding = Adding SSL certificate binding '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Add_SqlDscRSSslCertificateBinding_ShouldProcessDescription = Adding SSL certificate binding '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Add_SqlDscRSSslCertificateBinding_ShouldProcessConfirmation = Are you sure you want to add SSL certificate binding '{0}' for application '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Add_SqlDscRSSslCertificateBinding_ShouldProcessCaption = Add SSL certificate binding for Reporting Services instance
    Add_SqlDscRSSslCertificateBinding_FailedToAdd = Failed to add SSL certificate binding for Reporting Services instance '{0}'. (ASRSSCB0001)

    ## Remove-SqlDscRSSslCertificateBinding
    Remove_SqlDscRSSslCertificateBinding_Removing = Removing SSL certificate binding '{0}' for application '{1}' from Reporting Services instance '{2}'.
    Remove_SqlDscRSSslCertificateBinding_ShouldProcessDescription = Removing SSL certificate binding '{0}' for application '{1}' from Reporting Services instance '{2}'.
    Remove_SqlDscRSSslCertificateBinding_ShouldProcessConfirmation = Are you sure you want to remove SSL certificate binding '{0}' for application '{1}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscRSSslCertificateBinding_ShouldProcessCaption = Remove SSL certificate binding from Reporting Services instance
    Remove_SqlDscRSSslCertificateBinding_FailedToRemove = Failed to remove SSL certificate binding for Reporting Services instance '{0}'. (RSRSSCB0001)

    ## Set-SqlDscRSSslCertificateBinding
    Set_SqlDscRSSslCertificateBinding_ShouldProcessDescription = Setting SSL certificate binding '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Set_SqlDscRSSslCertificateBinding_ShouldProcessConfirmation = Are you sure you want to set SSL certificate binding '{0}' for application '{1}'? Existing bindings will be removed.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSSslCertificateBinding_ShouldProcessCaption = Set SSL certificate binding for Reporting Services instance
    Set_SqlDscRSSslCertificateBinding_RemovingExisting = Removing existing SSL certificate binding '{0}' for application '{1}' from Reporting Services instance '{2}'.
    Set_SqlDscRSSslCertificateBinding_Adding = Adding SSL certificate binding '{0}' for application '{1}' on Reporting Services instance '{2}'.
    Set_SqlDscRSSslCertificateBinding_AlreadyExists = SSL certificate binding '{0}' for application '{1}' already exists on Reporting Services instance '{2}'.

    ## Reporting Services encryption key commands
    Remove_RSEncryptionKeyTemporaryDrive_Failed = {0} {1} Removal of temporary drive '{2}' also failed. {3} (RRSEKTD0001)

    ## Backup-SqlDscRSEncryptionKey
    Backup_SqlDscRSEncryptionKey_BackingUp = Backing up encryption key for Reporting Services instance '{0}' to '{1}'.
    Backup_SqlDscRSEncryptionKey_ShouldProcessDescription = Backing up encryption key for Reporting Services instance '{0}' to '{1}'.
    Backup_SqlDscRSEncryptionKey_ShouldProcessConfirmation = Are you sure you want to back up the encryption key for Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Backup_SqlDscRSEncryptionKey_ShouldProcessCaption = Back up encryption key for Reporting Services instance
    Backup_SqlDscRSEncryptionKey_FailedToBackup = Failed to backup encryption key for Reporting Services instance '{0}'. (BSRSEK0001)

    ## Restore-SqlDscRSEncryptionKey
    Restore_SqlDscRSEncryptionKey_Restoring = Restoring encryption key for Reporting Services instance '{0}' from '{1}'.
    Restore_SqlDscRSEncryptionKey_ShouldProcessDescription = Restoring encryption key for Reporting Services instance '{0}' from '{1}'.
    Restore_SqlDscRSEncryptionKey_ShouldProcessConfirmation = Are you sure you want to restore the encryption key for Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Restore_SqlDscRSEncryptionKey_ShouldProcessCaption = Restore encryption key for Reporting Services instance
    Restore_SqlDscRSEncryptionKey_FailedToRestore = Failed to restore encryption key for Reporting Services instance '{0}'. (RSRSEK0001)

    ## New-SqlDscRSEncryptionKey
    New_SqlDscRSEncryptionKey_Generating = Generating new encryption key for Reporting Services instance '{0}'.
    New_SqlDscRSEncryptionKey_ShouldProcessDescription = Generating new encryption key for Reporting Services instance '{0}'. This will invalidate existing encryption key backups.
    New_SqlDscRSEncryptionKey_ShouldProcessConfirmation = Are you sure you want to generate a new encryption key for Reporting Services instance '{0}'? This will invalidate existing backups.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    New_SqlDscRSEncryptionKey_ShouldProcessCaption = Generate new encryption key for Reporting Services instance
    New_SqlDscRSEncryptionKey_FailedToGenerate = Failed to generate encryption key for Reporting Services instance '{0}'. (NRSEK0001)
    New_SqlDscRSEncryptionKey_BackupReminder = A new encryption key has been generated. Previous encryption key backups are no longer valid. Back up the new encryption key immediately using Backup-SqlDscRSEncryptionKey.

    ## Remove-SqlDscRSEncryptionKey
    Remove_SqlDscRSEncryptionKey_Removing = Removing encryption key from Reporting Services instance '{0}'.
    Remove_SqlDscRSEncryptionKey_ShouldProcessDescription = Removing encryption key from Reporting Services instance '{0}'. This is a destructive operation.
    Remove_SqlDscRSEncryptionKey_ShouldProcessConfirmation = Are you sure you want to remove the encryption key from Reporting Services instance '{0}'? This is a destructive operation.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscRSEncryptionKey_ShouldProcessCaption = Remove encryption key from Reporting Services instance
    Remove_SqlDscRSEncryptionKey_FailedToRemove = Failed to remove encryption key from Reporting Services instance '{0}'. (RSREK0001)

    ## Remove-SqlDscRSEncryptedInformation
    Remove_SqlDscRSEncryptedInformation_Removing = Removing encrypted information from Reporting Services instance '{0}'.
    Remove_SqlDscRSEncryptedInformation_ShouldProcessDescription = Removing encrypted information from Reporting Services instance '{0}'. This is a destructive operation.
    Remove_SqlDscRSEncryptedInformation_ShouldProcessConfirmation = Are you sure you want to remove all encrypted information from Reporting Services instance '{0}'? This is a destructive operation.
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscRSEncryptedInformation_ShouldProcessCaption = Remove encrypted information from Reporting Services instance
    Remove_SqlDscRSEncryptedInformation_FailedToRemove = Failed to remove encrypted information from Reporting Services instance '{0}'. (RSRSEI0001)

    ## Get-SqlDscRSServiceAccount
    Get_SqlDscRSServiceAccount_Getting = Getting service account for Reporting Services instance '{0}'.

    ## Set-SqlDscRSServiceAccount
    Set_SqlDscRSServiceAccount_Setting = Setting service account to '{0}' for Reporting Services instance '{1}'.
    Set_SqlDscRSServiceAccount_ShouldProcessDescription = Setting service account to '{0}' for Reporting Services instance '{1}'.
    Set_SqlDscRSServiceAccount_ShouldProcessConfirmation = Are you sure you want to set the service account to '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSServiceAccount_ShouldProcessCaption = Set service account for Reporting Services instance
    Set_SqlDscRSServiceAccount_FailedToSet = Failed to set service account for Reporting Services instance '{0}'. (SSRSSA0001)
    Set_SqlDscRSServiceAccount_RestartingService = Restarting Reporting Services service '{0}'.
    Set_SqlDscRSServiceAccount_FailedToRestart = Changed the service account for Reporting Services instance '{0}'. Failed to restart the service. (SSRSSA0003)
    Set_SqlDscRSServiceAccount_UrlReservationWarning = The service account has changed. URL reservations are tied to the service account and must be recreated. To recreate URL reservations for the new service account, run: `Get-SqlDscRSConfiguration -InstanceName '<InstanceName>' | Set-SqlDscRSUrlReservation -RecreateExisting -Force` (SSRSSA0002)

    ## Test-SqlDscRSInitialized
    Test_SqlDscRSInitialized_Testing = Testing if Reporting Services instance '{0}' is initialized.
    Test_SqlDscRSInitialized_IsInitialized = Reporting Services instance '{0}' is initialized.
    Test_SqlDscRSInitialized_NotInitialized = Reporting Services instance '{0}' is not initialized.

    ## Initialize-SqlDscRS
    Initialize_SqlDscRS_Initializing = Initializing Reporting Services instance '{0}'.
    Initialize_SqlDscRS_ShouldProcessDescription = Initializing Reporting Services instance '{0}'.
    Initialize_SqlDscRS_ShouldProcessConfirmation = Are you sure you want to initialize Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Initialize_SqlDscRS_ShouldProcessCaption = Initialize Reporting Services instance
    Initialize_SqlDscRS_FailedToInitialize = Failed to initialize the Reporting Services instance '{0}'. (ISRS0001)

    ## Set-SqlDscRSSmtpConfiguration
    Set_SqlDscRSSmtpConfiguration_Setting = Setting SMTP configuration with SMTP server '{0}' for Reporting Services instance '{1}'.
    Set_SqlDscRSSmtpConfiguration_ShouldProcessDescription = Setting SMTP configuration with SMTP server '{0}' and sender email address '{1}' for Reporting Services instance '{2}'.
    Set_SqlDscRSSmtpConfiguration_ShouldProcessConfirmation = Are you sure you want to set the SMTP configuration with SMTP server '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSSmtpConfiguration_ShouldProcessCaption = Set SMTP configuration for Reporting Services instance
    Set_SqlDscRSSmtpConfiguration_FailedToSet = Failed to set SMTP configuration for Reporting Services instance '{0}'. (SSRSSC0001)

    ## Set-SqlDscRSUnattendedExecutionAccount
    Set_SqlDscRSUnattendedExecutionAccount_Setting = Setting unattended execution account to '{0}' for Reporting Services instance '{1}'.
    Set_SqlDscRSUnattendedExecutionAccount_ShouldProcessDescription = Setting unattended execution account to '{0}' for Reporting Services instance '{1}'.
    Set_SqlDscRSUnattendedExecutionAccount_ShouldProcessConfirmation = Are you sure you want to set the unattended execution account to '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSUnattendedExecutionAccount_ShouldProcessCaption = Set unattended execution account for Reporting Services instance
    Set_SqlDscRSUnattendedExecutionAccount_FailedToSet = Failed to set unattended execution account for Reporting Services instance '{0}'. (SSRSUEA0001)

    ## Remove-SqlDscRSUnattendedExecutionAccount
    Remove_SqlDscRSUnattendedExecutionAccount_Removing = Removing unattended execution account from Reporting Services instance '{0}'.
    Remove_SqlDscRSUnattendedExecutionAccount_ShouldProcessDescription = Removing unattended execution account from Reporting Services instance '{0}'.
    Remove_SqlDscRSUnattendedExecutionAccount_ShouldProcessConfirmation = Are you sure you want to remove the unattended execution account from Reporting Services instance '{0}'?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Remove_SqlDscRSUnattendedExecutionAccount_ShouldProcessCaption = Remove unattended execution account from Reporting Services instance
    Remove_SqlDscRSUnattendedExecutionAccount_FailedToRemove = Failed to remove unattended execution account for Reporting Services instance '{0}'. (RSRSUEA0001)

    ## Get-SqlDscRSSslCertificate
    Get_SqlDscRSSslCertificate_Getting = Getting available SSL certificates for Reporting Services instance '{0}'.
    Get_SqlDscRSSslCertificate_FailedToGet = Failed to get available SSL certificates for Reporting Services instance '{0}'. (GSRSSC0001)

    ## Get-SqlDscRSIPAddress
    Get_SqlDscRSIPAddress_Getting = Getting available IP addresses for Reporting Services instance '{0}'.
    Get_SqlDscRSIPAddress_FailedToGet = Failed to get available IP addresses for Reporting Services instance '{0}'. (GSRSIP0001)

    ## Get-SqlDscRSDatabaseInstallation
    Get_SqlDscRSDatabaseInstallation_Getting = Getting report server installations registered in the database for Reporting Services instance '{0}'.
    Get_SqlDscRSDatabaseInstallation_FailedToGet = Failed to get report server installations for Reporting Services instance '{0}'. (GSRSDI0001)

    ## Request-SqlDscRSDatabaseUpgradeScript
    Request_SqlDscRSDatabaseUpgradeScript_Generating = Generating database upgrade script for Reporting Services instance '{0}'.
    Request_SqlDscRSDatabaseUpgradeScript_FailedToGenerate = Failed to generate database upgrade script for Reporting Services instance '{0}'. (RSRDBUS0001)

    ## Test-SqlDscRSAccessible
    Test_SqlDscRSAccessible_Testing = Testing if Reporting Services instance '{0}' sites are accessible.
    Test_SqlDscRSAccessible_TestingExplicitUris = Testing accessibility of explicitly specified URIs.
    Test_SqlDscRSAccessible_TestingSite = Testing accessibility of site '{0}' at URI '{1}'.
    Test_SqlDscRSAccessible_SiteAccessible = Site '{0}' is accessible (attempt {1}).
    Test_SqlDscRSAccessible_RetryingAccess = Site '{0}' not yet accessible (attempt {1} of {2}). Waiting {3} seconds...
    Test_SqlDscRSAccessible_SiteReturnedError = Site '{0}' returned HTTP status code {1}.
    Test_SqlDscRSAccessible_SiteNotAccessible = Site '{0}' is not accessible after {1} attempts.
    Test_SqlDscRSAccessible_NoUrlReservations = No URL reservations found for Reporting Services instance '{0}'. (TSRSA0001)
    Test_SqlDscRSAccessible_SiteNotConfigured = The site '{0}' is not configured for Reporting Services instance '{1}'. (TSRSA0002)
    Test_SqlDscRSAccessible_NoUrisSpecified = No URIs specified. At least one of ReportServerUri or ReportsUri must be provided. (TSRSA0003)

    ## Set-SqlDscRSDatabaseTimeout
    Set_SqlDscRSDatabaseTimeout_SettingLogon = Setting database logon timeout to '{0}' seconds for Reporting Services instance '{1}'.
    Set_SqlDscRSDatabaseTimeout_SettingQuery = Setting database query timeout to '{0}' seconds for Reporting Services instance '{1}'.
    Set_SqlDscRSDatabaseTimeout_ShouldProcessDescription_LogonTimeout = Setting database logon timeout to '{0}' seconds for Reporting Services instance '{1}'.
    Set_SqlDscRSDatabaseTimeout_ShouldProcessDescription_QueryTimeout = Setting database query timeout to '{0}' seconds for Reporting Services instance '{1}'.
    Set_SqlDscRSDatabaseTimeout_ShouldProcessDescription_BothTimeouts = Setting database logon timeout to '{0}' seconds and query timeout to '{1}' seconds for Reporting Services instance '{2}'.
    Set_SqlDscRSDatabaseTimeout_ShouldProcessConfirmation_LogonTimeout = Are you sure you want to set the database logon timeout to '{0}' seconds?
    Set_SqlDscRSDatabaseTimeout_ShouldProcessConfirmation_QueryTimeout = Are you sure you want to set the database query timeout to '{0}' seconds?
    Set_SqlDscRSDatabaseTimeout_ShouldProcessConfirmation_BothTimeouts = Are you sure you want to set the database logon timeout to '{0}' seconds and query timeout to '{1}' seconds?
    # This string shall not end with full stop (.) since it is used as a title of ShouldProcess messages.
    Set_SqlDscRSDatabaseTimeout_ShouldProcessCaption = Set database timeout for Reporting Services instance
    Set_SqlDscRSDatabaseTimeout_FailedToSetLogon = Failed to set database logon timeout for Reporting Services instance '{0}'. (SSRSDT0001)
    Set_SqlDscRSDatabaseTimeout_FailedToSetQuery = Failed to set database query timeout for Reporting Services instance '{0}'. (SSRSDT0002)
    Remove_SqlDscMailAccount_Linked = Remove the profile account links for account '{0}' before you delete it. (RSDMA0001)
    Remove_SqlDscMailAccount_ShouldProcessDescription = Remove Database Mail account '{0}'.
    Remove_SqlDscMailAccount_ShouldProcessConfirmation = Remove Database Mail account '{0}'?
    Remove_SqlDscMailAccount_ShouldProcessCaption = Remove a Database Mail account
    Remove_SqlDscMailProfile_Linked = Remove the profile account links for profile '{0}' before you delete it. (RSDMP0001)
    Remove_SqlDscMailProfile_ShouldProcessDescription = Remove Database Mail profile '{0}'.
    Remove_SqlDscMailProfile_ShouldProcessConfirmation = Remove Database Mail profile '{0}'?
    Remove_SqlDscMailProfile_ShouldProcessCaption = Remove a Database Mail profile
    Get_SqlDscMailServer_InvalidServerCount = Expected one SMTP server for account '{0}'. (GSDMS0001)
    Set_SqlDscMailAccount_ShouldProcessDescription = Update sender settings for '{0}'.
    Set_SqlDscMailAccount_ShouldProcessConfirmation = Update sender settings for '{0}'?
    Set_SqlDscMailAccount_ShouldProcessCaption = Update a Database Mail sender
    Set_SqlDscMailServer_ShouldProcessDescription = Update SMTP settings for '{0}'.
    Set_SqlDscMailServer_ShouldProcessConfirmation = Update SMTP settings for '{0}'?
    Set_SqlDscMailServer_ShouldProcessCaption = Update a Database Mail SMTP server
    Set_SqlDscMailServer_InvalidAuthentication = Supply SmtpCredential if and only if Authentication is Basic. (SSDMS0001)
    New_SqlDscMailAccount_ShouldProcessDescription = Create Database Mail account '{0}' on '{1}'.
    New_SqlDscMailAccount_ShouldProcessConfirmation = Create Database Mail account '{0}' on '{1}'?
    New_SqlDscMailAccount_ShouldProcessCaption = Create a Database Mail account
    New_SqlDscMailAccount_InvalidAuthentication = Supply SmtpCredential if and only if Authentication is Basic. (NSDMA0001)
    New_SqlDscMailProfile_ShouldProcessDescription = Create Database Mail profile '{0}' on '{1}'.
    New_SqlDscMailProfile_ShouldProcessConfirmation = Create Database Mail profile '{0}' on '{1}'?
    New_SqlDscMailProfile_ShouldProcessCaption = Create a Database Mail profile
    Set_SqlDscMailProfile_ShouldProcessDescription = Update Database Mail profile '{0}' on '{1}'.
    Set_SqlDscMailProfile_ShouldProcessConfirmation = Update Database Mail profile '{0}' on '{1}'?
    Set_SqlDscMailProfile_ShouldProcessCaption = Update a Database Mail profile
    Set_SqlDscMailProfile_MissingProfile = Database Mail profile '{0}' does not exist. (SSDMP0001)
    Add_SqlDscMailProfileAccount_ShouldProcessDescription = Add link between profile '{0}' and account '{1}'.
    Add_SqlDscMailProfileAccount_ShouldProcessConfirmation = Add link between profile '{0}' and account '{1}'?
    Add_SqlDscMailProfileAccount_ShouldProcessCaption = Add an account to a Database Mail profile
    Add_SqlDscMailProfileAccount_MissingObject = Verify that profile '{0}' and account '{1}' exist. (ASDMPA0001)
    Set_SqlDscMailProfileAccount_ShouldProcessDescription = Set link between profile '{0}' and account '{1}'.
    Set_SqlDscMailProfileAccount_ShouldProcessConfirmation = Set link between profile '{0}' and account '{1}'?
    Set_SqlDscMailProfileAccount_ShouldProcessCaption = Change the order of a Database Mail profile account
    Set_SqlDscMailProfileAccount_MissingObject = Verify that profile '{0}' and account '{1}' exist. (SSDMPA0001)
    Remove_SqlDscMailProfileAccount_ShouldProcessDescription = Remove link between profile '{0}' and account '{1}'.
    Remove_SqlDscMailProfileAccount_ShouldProcessConfirmation = Remove link between profile '{0}' and account '{1}'?
    Remove_SqlDscMailProfileAccount_ShouldProcessCaption = Remove an account from a Database Mail profile
    Remove_SqlDscMailProfileAccount_MissingObject = Verify that profile '{0}' and account '{1}' exist. (RSDMPA0001)
    Get_SqlDscMailConfiguration_InvalidLevel = Unknown Database Mail logging level '{0}'. (GSDMC0001)
    Set_SqlDscMailConfiguration_ShouldProcessDescription = Set Database Mail logging to '{0}' on '{1}'.
    Set_SqlDscMailConfiguration_ShouldProcessConfirmation = Set Database Mail logging to '{0}' on '{1}'?
    Set_SqlDscMailConfiguration_ShouldProcessCaption = Set the Database Mail logging level
    Set_SqlDscAgentMail_ShouldProcessDescription = Select Database Mail profile '{0}' for SQL Server Agent on '{1}'.
    Set_SqlDscAgentMail_ShouldProcessConfirmation = Select Database Mail profile '{0}' for SQL Server Agent on '{1}'?
    Set_SqlDscAgentMail_ShouldProcessCaption = Select a Database Mail profile for SQL Server Agent
    Set_SqlDscAgentMail_MissingProfile = Database Mail profile '{0}' does not exist. (SSDAM0001)
    Disable_SqlDscAgentMail_ShouldProcessDescription = Disable Database Mail for SQL Server Agent on '{0}'.
    Disable_SqlDscAgentMail_ShouldProcessConfirmation = Disable Database Mail for SQL Server Agent on '{0}'?
    Disable_SqlDscAgentMail_ShouldProcessCaption = Disable Database Mail for SQL Server Agent
'@
