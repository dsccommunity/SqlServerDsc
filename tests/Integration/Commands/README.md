# Integration tests for SqlServerDsc

## Debugging

There is a build worker that runs on the service Appveyor. Appveyor allows
you to use RDP to access the build worker which can be helpful when debugging
integration test.

What images is used, what SQL Server version that is installed, and what
integration tests is run is controlled by the file `appveyor.yml` in the
project folder.

For debug purpose every contributor is allowed to change the file `appveyor.yml`
on a PR for debug purpose. But before a PR will be merged the file `appveyor.yml`
must be reverted so that is looks like it does on the **main** branch (unless
an issue is being fixed or a maintainer says otherwise).

On each build run Appveyor outputs the IP address, account, and password
for the connection. This information is at the top of each builds output
log and can be found here: https://ci.appveyor.com/project/dsccommunity/sqlserverdsc

By default the build worker is terminated once the build finishes, to keep
the build worker online after the build finishes uncomment the required line
in the file `appveyor.yml`. The build worker will always be terminated after
60 minutes for open source projects.

## Depends On

For it to be easier to write integration tests for a command that depends
on other command, each commands integration test should have run order number.

If an integration test is dependent on one or more integration test
then the run order for the new integration tests should be set to
a higher run order number than the highest run order of the dependent
integration tests.

**Below are the integration tests listed in the run order, and with the dependency
to each other. Dependencies are made to speed up the testing. The tests are
organized by Azure Pipeline job.**

### Integration_Test_Commands_SqlServer

Tests for SQL Server Database Engine commands.

Only this job prepares _Mailpit_ for `Set-SqlDscMailServer`. Group 0 checks
the SHA256 hash of the Windows archive before it extracts the files. The
delivery tests start _Mailpit_ on `127.0.0.1` with SMTP port `1025` and
HTTP port `8025`. They use disposable credentials, stop _Mailpit_ and
restore the previous `Database Mail XPs` setting.

<!-- markdownlint-disable MD013 -->
Command | Run order # | Depends on # | Use instance | Creates persistent objects
--- | --- | --- | --- | ---
Prerequisites | 0 | - | - | Sets up dependencies
Prerequisites.Mailpit | 0 | - | - | Temporary Mailpit directory
Get-SqlDscPreferredModule | 1 | 0 (Prerequisites) | - | -
Save-SqlDscSqlServerMediaFile | 0 | - | - | Downloads SQL Server media files
ConvertTo-SqlDscEditionName | 0 | - | - | -
Import-SqlDscPreferredModule | 0 | - | - | -
Install-SqlDscServer | 1 | 0 (Prerequisites) | - | DSCSQLTEST instance
PostInstallationConfiguration | 2 | 1 (Install-SqlDscServer) | DSCSQLTEST | SSL certificate configuration
Connect-SqlDscDatabaseEngine | 3 | 2 (PostInstallationConfiguration), 0 (Prerequisites) | DSCSQLTEST | -
Disconnect-SqlDscDatabaseEngine | 3 | 2 (PostInstallationConfiguration), 0 (Prerequisites) | DSCSQLTEST | -
Invoke-SqlDscQuery | 3 | 2 (PostInstallationConfiguration), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Test database and table
Assert-SqlDscLogin | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
New-SqlDscLogin | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | IntegrationTestSqlLogin, SqlIntegrationTestGroup login
Get-SqlDscLogin | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscConfigurationOption | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscConfigurationOption | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsSupportedFeature | 4 | 0 (Prerequisites) | - | -
Get-SqlDscManagedComputer | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscManagedComputerInstance | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscManagedComputerService | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscServerProtocolName | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscServerProtocol | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscTraceFlag | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscConfigurationOption | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscStartupParameter | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscTraceFlag | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Disable-SqlDscLogin | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Enable-SqlDscLogin | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Enable-SqlDscAudit | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsLogin | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsLoginEnabled | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
New-SqlDscRole | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | SqlDscIntegrationTestRole_Persistent role
Get-SqlDscRole | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscStartupParameter | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsRole | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsDatabasePrincipal | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Test database and database principals
Grant-SqlDscServerPermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Grants CreateEndpoint permission to role
Get-SqlDscServerPermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscServerPermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
ConvertTo-SqlDscServerPermission | 2 | 2 (Grant-SqlDscServerPermission), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
ConvertFrom-SqlDscServerPermission | 4 | 0 (Prerequisites) | - | -
Test-SqlDscServerPermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Deny-SqlDscServerPermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Denies AlterTrace permission to login (persistent)
Revoke-SqlDscServerPermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscDatabase | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
ConvertFrom-SqlDscDatabasePermission | 4 | 0 (Prerequisites) | - | -
New-SqlDscDatabase | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | SqlDscIntegrationTestDatabase_Persistent database
New-SqlDscDatabaseSnapshot | 5 | 4 (New-SqlDscDatabase), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Backup-SqlDscDatabase | 5 | 4 (New-SqlDscDatabase), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscBackupFile | 5 | 5 (Backup-SqlDscDatabase), 4 (New-SqlDscDatabase), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscBackupFileList | 5 | 5 (Backup-SqlDscDatabase), 4 (New-SqlDscDatabase), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Restore-SqlDscDatabase | 6 | 5 (Backup-SqlDscDatabase), 4 (New-SqlDscDatabase), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscCompatibilityLevel | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscDatabaseProperty | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscDatabaseOwner | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscDatabaseDefaultFileGroup | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscDatabaseDefaultFullTextCatalog | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Test database and two full-text catalogs
Test-SqlDscIsDatabase | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscDatabaseProperty | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscDatabasePermission | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Test database, Test user
ConvertTo-SqlDscDatabasePermission | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscDatabasePermission | 4 | 4 (New-SqlDscLogin), 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscAgentAlert | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
New-SqlDscAgentAlert | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Test alerts
New-SqlDscAudit | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | Test audits
New-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Enable-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Disable-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Remove-SqlDscAuditSpecification | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Add-SqlDscMailProfileAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Disable-SqlDscAgentMail | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscAgentMail | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscMailAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscMailConfiguration | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscMailProfile | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscMailProfileAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscMailServer | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
New-SqlDscMailAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
New-SqlDscMailProfile | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Remove-SqlDscMailAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Remove-SqlDscMailProfile | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Remove-SqlDscMailProfileAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscAgentMail | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscMailAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscMailConfiguration | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscMailProfile | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscMailProfileAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscMailServer | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites, Prerequisites.Mailpit) | DSCSQLTEST | -
Test-SqlDscMailAccount | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscMailProfile | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Set-SqlDscAgentAlert | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscAgentAlertProperty | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsAgentAlert | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
New-SqlDscAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | SqlDscIntegrationTestOperator_Persistent operator
Set-SqlDscAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Test-SqlDscIsAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Assert-SqlDscAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Enable-SqlDscAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Disable-SqlDscAgentOperator | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Get-SqlDscAudit | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Disable-SqlDscAudit | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Add-SqlDscTraceFlag | 4 | 1 (Install-SqlDscServer), 0 (Prerequisites) | DSCSQLTEST | -
Remove-SqlDscAgentAlert | 7 | 4 (New-SqlDscAgentAlert) | DSCSQLTEST | -
Remove-SqlDscAgentOperator | 7 | 4 (New-SqlDscAgentOperator) | DSCSQLTEST | -
Remove-SqlDscAudit | 7 | - | DSCSQLTEST | -
Set-SqlDscAudit | 7 | - | DSCSQLTEST | -
Remove-SqlDscDatabase | 7 | 4 (New-SqlDscDatabase) | DSCSQLTEST | -
Remove-SqlDscRole | 7 | 4 (New-SqlDscRole) | DSCSQLTEST | -
Remove-SqlDscLogin | 7 | 4 (New-SqlDscLogin) | DSCSQLTEST | -
Remove-SqlDscTraceFlag | 7 | 1 (Install-SqlDscServer) | DSCSQLTEST | -
Repair-SqlDscServer | 8 | 1 (Install-SqlDscServer) | DSCSQLTEST | -
Initialize-SqlDscRebuildDatabase | 8 | 1 (Install-SqlDscServer) | DSCSQLTEST | -
Uninstall-SqlDscServer | 9 | 8 (Repair-SqlDscServer), 8 (Initialize-SqlDscRebuildDatabase) | - | -
<!-- markdownlint-enable MD013 -->

### Integration_Test_Commands_SqlServer_PreparedImage

Tests for SQL Server Database Engine commands using the prepared image installation
workflow. This test suite runs in a separate job with its own CI worker, testing
`Install-SqlDscServer` with `-PrepareImage` followed by `Complete-SqlDscImage`.

<!-- markdownlint-disable MD013 -->
Command | Run order # | Depends on # | Use instance | Creates persistent objects
--- | --- | --- | --- | ---
Prerequisites | 0 | - | - | Sets up dependencies
Save-SqlDscSqlServerMediaFile | 0 | - | - | Downloads SQL Server media files
Import-SqlDscPreferredModule | 0 | - | - | -
Install-SqlDscServer (PrepareImage) | 1 | 0 (Prerequisites) | - | DSCSQLTEST instance prepared
Complete-SqlDscImage | 2 | 1 (Install-SqlDscServer) | DSCSQLTEST | Completes prepared image installation
Uninstall-SqlDscServer | 9 | 2 (Complete-SqlDscImage) | - | -
<!-- markdownlint-enable MD013 -->

### Integration_Test_Commands_ReportingServices

Tests for SQL Server Reporting Services commands.

<!-- markdownlint-disable MD013 -->
Command | Run order # | Depends on # | Use instance | Creates persistent objects
--- | --- | --- | --- | ---
Prerequisites | 0 | - | - | Sets up dependencies
Prerequisites.RSDB | 0 | - | - | Installs RSDB SQL Server instance for RS database tests
Save-SqlDscSqlServerMediaFile | 0 | - | - | Downloads SQL Server media files
Import-SqlDscPreferredModule | 0 | - | - | -
Install-SqlDscReportingService | 1 | 0 (Prerequisites) | - | SSRS instance
Get-SqlDscInstalledInstance | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSPackage | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSSetupConfiguration | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSVersion | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSWebPortalApplicationName | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Test-SqlDscRSInstalled | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Request-SqlDscRSDatabaseScript | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Request-SqlDscRSDatabaseRightsScript | 2 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSConfiguration | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Enable-SqlDscRsSecureConnection | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Disable-SqlDscRsSecureConnection | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Set-SqlDscRSVirtualDirectory | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Add-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Set-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Set-SqlDscRSDatabaseConnection | 3 | 2 (Request-SqlDscRSDatabaseScript, Request-SqlDscRSDatabaseRightsScript), 1 (Install-SqlDscReportingService), 0 (Prerequisites, Prerequisites.RSDB) | SSRS, RSDB | ReportServer, ReportServerTempDB databases
Request-SqlDscRSDatabaseUpgradeScript | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Restart-SqlDscRSService | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Test-SqlDscRSInitialized | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSLogPath | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSConfigFile | 3 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Initialize-SqlDscRS | 4 | 3 (Set-SqlDscRSDatabaseConnection), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Post.Initialization.RS | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSUrl | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSIPAddress | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSDatabaseInstallation | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Get-SqlDscRSExecutionLog | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Set-SqlDscRSServiceAccount | 6 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | Changes service account to svc-RS
Get-SqlDscRSServiceAccount | 6 | 6 (Set-SqlDscRSServiceAccount), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Post.ServiceAccountChange.SQL2017.RS | 6 | 6 (Get-SqlDscRSServiceAccount), 6 (Set-SqlDscRSServiceAccount), 0 (Prerequisites) | SSRS | Validates sites accessible after service account change (SQL2017)
Post.ServiceAccountChange.SQL2019-2022.RS | 6 | 6 (Get-SqlDscRSServiceAccount), 6 (Set-SqlDscRSServiceAccount), 0 (Prerequisites) | SSRS | Validates sites accessible after service account change (SQL2019-2022)
Set-SqlDscRSUnattendedExecutionAccount | 7 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Set-SqlDscRSSmtpConfiguration | 7 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Remove-SqlDscRSUnattendedExecutionAccount | 7 | 7 (Set-SqlDscRSUnattendedExecutionAccount), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Repair-SqlDscReportingService | 8 | 1 (Install-SqlDscReportingService) | SSRS | -
Remove-SqlDscRSUrlReservation | 8 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Remove-SqlDscRSEncryptionKey | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | Removes encrypted content
New-SqlDscRSEncryptionKey | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | Destroys encrypted content
Remove-SqlDscRSEncryptedInformation | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Stop-SqlDscRSWindowsService | 9 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Start-SqlDscRSWindowsService | 9 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Stop-SqlDscRSWebService | 9 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Start-SqlDscRSWebService | 9 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Set-SqlDscRSDatabaseTimeout | 9 | 1 (Install-SqlDscReportingService), 0 (Prerequisites) | SSRS | -
Uninstall-SqlDscReportingService | 9 | 8 (Repair-SqlDscReportingService) | - | -
<!-- markdownlint-enable MD013 -->

### Integration_Test_Commands_BIReportServer

Tests for Power BI Report Server commands.

<!-- markdownlint-disable MD013 -->
Command | Run order # | Depends on # | Use instance | Creates persistent objects
--- | --- | --- | --- | ---
Prerequisites | 0 | - | - | Sets up dependencies
Prerequisites.RSDB | 0 | - | - | Installs RSDB SQL Server instance for RS database tests
Save-SqlDscSqlServerMediaFile | 0 | - | - | Downloads SQL Server media files
Import-SqlDscPreferredModule | 0 | - | - | -
Install-SqlDscPowerBIReportServer | 1 | 0 (Prerequisites) | - | PBIRS instance
Get-SqlDscInstalledInstance | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSPackage | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSSetupConfiguration | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSVersion | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSWebPortalApplicationName | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Test-SqlDscRSInstalled | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Request-SqlDscRSDatabaseScript | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Request-SqlDscRSDatabaseRightsScript | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSConfiguration | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Enable-SqlDscRsSecureConnection | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Disable-SqlDscRsSecureConnection | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSVirtualDirectory | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Add-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSDatabaseConnection | 3 | 2 (Request-SqlDscRSDatabaseScript, Request-SqlDscRSDatabaseRightsScript), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites, Prerequisites.RSDB) | PBIRS, RSDB | ReportServer, ReportServerTempDB databases
Request-SqlDscRSDatabaseUpgradeScript | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Restart-SqlDscRSService | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Test-SqlDscRSInitialized | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSLogPath | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSConfigFile | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Initialize-SqlDscRS | 4 | 3 (Set-SqlDscRSDatabaseConnection), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Post.Initialization.RS | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSUrl | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSIPAddress | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSDatabaseInstallation | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSExecutionLog | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSServiceAccount | 6 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Changes service account to svc-RS
Get-SqlDscRSServiceAccount | 6 | 6 (Set-SqlDscRSServiceAccount), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Post.ServiceAccountChange.PowerBI.RS | 6 | 6 (Get-SqlDscRSServiceAccount), 6 (Set-SqlDscRSServiceAccount), 0 (Prerequisites) | PBIRS | Validates sites accessible after service account change
Set-SqlDscRSUnattendedExecutionAccount | 7 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSSmtpConfiguration | 7 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Remove-SqlDscRSUnattendedExecutionAccount | 7 | 7 (Set-SqlDscRSUnattendedExecutionAccount), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Repair-SqlDscPowerBIReportServer | 8 | 1 (Install-SqlDscPowerBIReportServer) | PBIRS | -
Remove-SqlDscRSUrlReservation | 8 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Remove-SqlDscRSEncryptionKey | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Removes encrypted content
New-SqlDscRSEncryptionKey | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Destroys encrypted content
Remove-SqlDscRSEncryptedInformation | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Stop-SqlDscRSWindowsService | 9 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Start-SqlDscRSWindowsService | 9 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Stop-SqlDscRSWebService | 9 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Start-SqlDscRSWebService | 9 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSDatabaseTimeout | 9 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Uninstall-SqlDscPowerBIReportServer | 9 | 8 (Repair-SqlDscPowerBIReportServer) | - | -
<!-- markdownlint-enable MD013 -->

### Integration_Test_Commands_BIReportServer_Secure

Tests for Power BI Report Server SSL/TLS commands. This test suite focuses on
secure connection configuration including SSL certificate bindings and service
account changes with encryption key backup/restore.

<!-- markdownlint-disable MD013 -->
Command | Run order # | Depends on # | Use instance | Creates persistent objects
--- | --- | --- | --- | ---
Prerequisites | 0 | - | - | Sets up dependencies
Prerequisites.RSDB | 0 | - | - | Installs RSDB SQL Server instance for RS database tests
Save-SqlDscSqlServerMediaFile | 0 | - | - | Downloads SQL Server media files
Import-SqlDscPreferredModule | 0 | - | - | -
Install-SqlDscPowerBIReportServer | 1 | 0 (Prerequisites) | - | PBIRS instance
Request-SqlDscRSDatabaseScript | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Request-SqlDscRSDatabaseRightsScript | 2 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Enable-SqlDscRsSecureConnection | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSVirtualDirectory | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Pre.Set-SqlDscRSUrlReservation | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Configures URL reservations for secure connection
Add-SqlDscRSSslCertificateBinding | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSDatabaseConnection | 3 | 2 (Request-SqlDscRSDatabaseScript, Request-SqlDscRSDatabaseRightsScript), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites, Prerequisites.RSDB) | PBIRS, RSDB | ReportServer, ReportServerTempDB databases
Restart-SqlDscRSService | 3 | 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Initialize-SqlDscRS | 4 | 3 (Set-SqlDscRSDatabaseConnection), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Post.Certificate.RS | 5 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Validates SSL/TLS configuration
Get-SqlDscRSSslCertificate | 6 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Get-SqlDscRSSslCertificateBinding | 6 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Remove-SqlDscRSSslCertificateBinding | 6 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSSslCertificateBinding | 6 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSUnattendedExecutionAccount | 7 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSSmtpConfiguration | 7 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Remove-SqlDscRSUnattendedExecutionAccount | 7 | 7 (Set-SqlDscRSUnattendedExecutionAccount), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Pre.ServiceAccountChange.Secure.RS | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Prepares for service account change
Backup-SqlDscRSEncryptionKey | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Set-SqlDscRSServiceAccount | 8 | 4 (Initialize-SqlDscRS), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Changes service account to svc-RS
Mid.ServiceAccountChange.Secure.RS | 8 | 8 (Set-SqlDscRSServiceAccount), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Validates state after service account change
Restore-SqlDscRSEncryptionKey | 8 | 8 (Backup-SqlDscRSEncryptionKey, Set-SqlDscRSServiceAccount), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | -
Post.ServiceAccountChange.Secure.RS | 8 | 8 (Restore-SqlDscRSEncryptionKey), 1 (Install-SqlDscPowerBIReportServer), 0 (Prerequisites) | PBIRS | Validates sites accessible after service account change
<!-- markdownlint-enable MD013 -->

### Integration_Test_SqlServerServicing

The servicing stage runs four jobs on separate Windows 2022 agents. Each
job installs the `DSCSQLTEST` instance from the [SQL Server 2022 Developer ISO].
Setup uses `UpdateEnabled = $false`. Each job verifies the running RTM
build `16.0.1000.6` before it runs a patch. The agent account and Local
System can connect with Windows authentication.

<!-- markdownlint-disable MD013 -->
Suite | Coverage and expected builds after RTM
--- | ---
`CommandsCu` | All ten commands. CU1 (KB5022375, `16.0.4003.1`), then CU14 (KB5038325, `16.0.4135.4`), then CU14 + GDR (KB5042578, `16.0.4140.3`).
`CommandsGdr` | Build discovery, exact build verification and policy enforcement. GDR (KB5042211, `16.0.1125.1`).
`LcmGdr` | Package file and instance resources through the LCM. GDR (KB5042211, `16.0.1125.1`).
`DscV3Gdr` | Package file and instance resources through DSC v3. GDR (KB5042211, `16.0.1125.1`).
<!-- markdownlint-enable MD013 -->

The `Test_Servicing` job in [`azure-pipelines.yml`](../../../azure-pipelines.yml)
lists the files in run order for each value of `SERVICING_SUITE`. Each job
calls `./build.ps1 -Tasks test` once with the `Integration_SQL2022_Servicing`
tag. This tag selects the media download and mount tests in `Prerequisites`
and the RTM installation in `Install-SqlDscServer`. The job publishes the
NUnit results for the full run.

If a suite fails after the RTM installation, check the build artifacts for
`SqlSetupLogs_<suite>_<attempt>`. The job collects the `Summary.txt`,
`Summary_*.txt` and `Detail.txt` files that SQL Server Setup wrote during
the update tests. Start with the summary and open the detail log in the
matching timestamp folder. If Setup wrote no logs, the job omits the artifact.

The `Save-MockSqlServerUpdatePackage` function in
`tests/TestHelpers/CommonTestHelper.psm1` uses the public save and validation
commands to obtain an exact KB from Microsoft. It verifies
the expected build and the Microsoft signature. The fixture cache
(`SQLSERVICING_FIXTURE_PATH`) is separate from the approval directory
(`SQLSERVICING_APPROVED_PATH`). Add a file to the approval directory only
when the scenario approves that build. The instance resource tests use
**SuppressReboot**. If Windows requires a restart or the running build
differs from the expected build, the affected test fails. _Pester_ continues
with the remaining tests. Check the first failure if later tests depend
on the same instance.

Run the integration tests only in Windows CI.

[SQL Server 2022 Developer ISO]: https://download.microsoft.com/download/3/8/d/38de7036-2433-4207-8eae-06e247e17b25/SQLServer2022-x64-ENU-Dev.iso

## Integration Tests

### `Prerequisites`´

Makes sure all dependencies are in place. This integration test always runs
first.

### `Install-SqlDscServer`

Installs all the [instances](#instances).

### `New-SqlDscLogin`

Creates the test login `IntegrationTestSqlLogin` and the Windows group
login `.\SqlIntegrationTestGroup` that remains on the instance for other
tests to use.

### `New-SqlDscRole`

Creates a persistent role `SqlDscIntegrationTestRole_Persistent`
with sa owner that remains on the instance for other tests to use.

### `Grant-SqlDscServerPermission`

Grants `CreateEndpoint` permission to the role `SqlDscIntegrationTestRole_Persistent`

### `Deny-SqlDscServerPermission`

Creates a persistent `AlterTrace` denial on the persistent principals `IntegrationTestSqlLogin`
that remains for other tests to validate against.

### `New-SqlDscAgentOperator`

Creates a persistent agent operator `SqlDscIntegrationTestOperator_Persistent`
that remains on the instance for other tests to use.

### `New-SqlDscDatabase`

Creates a persistent database `SqlDscIntegrationTestDatabase_Persistent`
with Simple recovery model that remains on the instance for other tests to use.

## Dependencies

### SqlServer module

Azure Pipelines sets `TEST_CONFIGURATION` and passes the same value to
**-PesterTag**. During discovery, `Pester.BeforeContainer.ps1` uses the
environment variable to select the required version of
[_SqlServer_](https://www.powershellgallery.com/packages/SqlServer).

`TEST_CONFIGURATION` | SQL Server release | _SqlServer_ version
--- | --- | ---
`Integration_SQL2016` | SQL Server 2016 | `21.1.18256`
`Integration_SQL2017` | SQL Server 2017 | `21.1.18256`
`Integration_SQL2019` | SQL Server 2019 | `21.1.18256`
`Integration_SQL2022` | SQL Server 2022 | `22.2.0`
`Integration_SQL2022_Servicing` | SQL Server 2022 servicing | `22.2.0`
`Integration_PowerBI` | Power BI | `22.2.0`
`Integration_SQL2017_RS` | SQL Server 2017 Reporting Services | `22.2.0`
`Integration_SQL2019_RS` | SQL Server 2019 Reporting Services | `22.2.0`
`Integration_SQL2022_RS` | SQL Server 2022 Reporting Services | `22.2.0`
`Integration_SQL2025` | SQL Server 2025 | `22.4.5.1`

If the version is missing, discovery installs it from `PSGallery` for all
users. This can occur even if a tag filter excludes the tests. If the
installation fails, discovery fails for that file. The next command file
tries again if the required version is still missing.

Command test discovery fails if `TEST_CONFIGURATION` is missing, empty,
or set to an unknown category. When you call `Invoke-Pester` directly,
set `$env:TEST_CONFIGURATION` to the same category as **-TagFilter**.
This is required even if the module is already installed.

### Instances

These instances is available for integration tests.

<!-- cSpell:ignore DSCSQLTEST -->

Instance | Feature | State
--- | --- | ---
DSCSQLTEST | SQLENGINE | Running
MSSQLSERVER | SQLENGINE | Stopped

All running Database Engine instances also have a SQL Server Agent that is started.

The instance DSCSQLTEST support mixed authentication mode, and will have
both Named Pipes and TCP/IP protocol enabled.

> [!NOTE]
> Some services are stopped to save memory on the build worker. See the
> column _State_.

#### Reporting Services Instances

These additional instances are available for Reporting Services integration tests.

<!-- cSpell:ignore RSDB -->
<!-- markdownlint-disable MD013 -->
Instance | Feature | State | Description
--- | --- | --- | ---
RSDB | SQLENGINE | Running | Hosts report server databases for SSRS/PBIRS configuration tests
SSRS | ReportingServices | Running | SQL Server Reporting Services instance
PBIRS | ReportingServices | Running | Power BI Report Server instance
<!-- markdownlint-enable MD013 -->

> [!NOTE]
> The RSDB instance is installed by the `Prerequisites.RSDB.Integration.Tests.ps1`
> and is only available in the ReportingServices and BIReportServer test stages.

#### Instance properties

- **Collation:** Finnish\_Swedish\_CI\_AS
- **InstallSharedDir:** C:\Program Files\Microsoft SQL Server
- **InstallSharedWOWDir:** C:\Program Files (x86)\Microsoft SQL Server

### Users

The following local users are created and can be used by integration tests.

<!-- markdownlint-disable MD013 -->
User | Password | Permission | Description
--- | --- | --- | ---
.\SqlInstall | P@ssw0rd1 | Local Windows administrator and sysadmin | Runs Setup for all the instances.
.\SqlAdmin | P@ssw0rd1 | Local Windows user and sysadmin | Administrator of all the SQL Server instances.
.\SqlIntegrationTest | P@ssw0rd1 | Local Windows user | User for SQL integration testing.
.\svc-SqlPrimary | yig-C^Equ3 | Local Windows user. | Runs the SQL Server service.
.\svc-SqlAgentPri | yig-C^Equ3 | Local Windows user. | Runs the SQL Server Agent service.
.\svc-SqlSecondary | yig-C^Equ3 | Local Windows user. | Runs the SQL Server service in multi node scenarios.
.\svc-SqlAgentSec | yig-C^Equ3 | Local Windows user. | Runs the SQL Server Agent service in multi node scenarios.
.\svc-RS | yig-C^Equ3 | Local Windows user. | Runs the Reporting Services service for integration testing.

### Groups

The following local groups are created and can be used by integration tests.

Group | Description
--- | ---
.\SqlIntegrationTestGroup | Local Windows group for SQL integration testing.

### SQL Server Logins

Login | Password | Permission | Description
--- | --- | --- | ---
sa | P@ssw0rd1 | sysadmin | Administrator of all the Database Engine instances.
IntegrationTestSqlLogin | P@ssw0rd123! | AlterTrace (Deny) | SQL Server login created by New-SqlDscLogin integration tests. AlterTrace permission denied by Deny-SqlDscServerPermission integration tests for server permission testing.
.\SqlIntegrationTestGroup | - | - | Windows group login created by New-SqlDscLogin integration tests for testing purposes.

### SQL Server Roles

Role | Owner | Permission | Description
--- | --- | --- | ---
SqlDscIntegrationTestRole_Persistent | sa | CreateEndpoint | Server role created by New-SqlDscRole integration tests. CreateEndpoint permission granted by Grant-SqlDscServerPermission integration tests for server permission testing.

### SQL Server Databases

Database | Recovery Model | Description
--- | --- | ---
SqlDscIntegrationTestDatabase_Persistent | Simple | Database created by New-SqlDscDatabase integration tests for use by other integration tests.
<!-- markdownlint-enable MD013 -->

### Image media (ISO)

The environment variable `$env:IsoDriveLetter` contains the drive letter
(e.g. G, H, I) where the image media is mounted. The environment variable
`$env:IsoDrivePath` contains the drive root path
(e.g. G:\\, H:\\, I:\\) where the image media is mounted.

This information can be used by integration tests that depends on
the image media.
