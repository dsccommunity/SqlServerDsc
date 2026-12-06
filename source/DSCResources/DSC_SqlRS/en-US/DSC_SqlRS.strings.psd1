ConvertFrom-StringData @'
    Restart = Restarting Reporting Services.
    SuppressRestart = Suppressing restart of Reporting Services.
    TestFailedAfterSet = Test-TargetResource function returned false when Set-TargetResource function verified the desired state. This indicates that the Set-TargetResource did not correctly set the desired state, or that the function Test-TargetResource does not correctly evaluate the desired state.
    ReportingServicesNotFound = SQL Reporting Services instance '{0}' does not exist.
    GetConfiguration = Get the current reporting services configuration for the instance '{0}'.
    RestartToFinishInitialization = Restarting Reporting Services to finish initialization.
    WaitingForServiceReady = Waiting {0} seconds for Reporting Services to be fully ready after restart. (DSC_SQLRS0001)
    ServiceNameIsNullOrEmpty = The Configuration.ServiceName property is null or empty for SQL Server Reporting Services instance '{0}'. This property is required to determine the service name for SQL Server version 14 and higher. (DSC_SQLRS0002)
    ReportServerWaitingToJoin = Reporting Services installation '{0}\\{1}' is registered in the existing report server database but is waiting to join the scale-out deployment. Connect Report Server Configuration Manager to initialized installation '{2}\\{3}', open Scale-out Deployment, select the waiting server, and choose Add Server. (DSC_SQLRS0003)
    DatabaseExistenceCannotBeDetermined = Cannot safely determine whether report server database '{0}' exists on '{1}\\{2}' because the SQL login has neither VIEW ANY DATABASE nor ALTER ANY DATABASE permission. Grant database visibility or use a login that can verify catalog existence before allowing database creation. (DSC_SQLRS0004)
    ExistingDatabaseIsNotReportServerCatalog = Database '{0}' already exists on '{1}\\{2}', but its Reporting Services catalog schema could not be verified because dbo.ConfigurationInfo or dbo.Catalog is missing or not visible. The resource will not run the catalog-creation script against an existing database. Preserve the database and first verify database access and marker-table metadata visibility for the execution identity. If the marker tables are actually missing, restore or repair the catalog, or select a different database name. (DSC_SQLRS0005)
    CatalogMissingForInitializedServer = Report server database '{0}' does not exist on '{1}\\{2}', but the local Reporting Services instance is already initialized. Correct the configured endpoint or catalog name, or provision and restore the intended catalog before rerunning the resource. No new catalog will be created for an initialized instance. (DSC_SQLRS0006)
    DatabaseNameMismatch = The Reporting Services database name is '{0}', should be '{1}'.
    DatabaseEndpointMismatch = The Reporting Services database endpoint is '{0}\\{1}', should be '{2}\\{3}'.
    CatalogAuthenticationCannotBePreserved = The initialized Reporting Services instance does not use service-account catalog authentication, or its authentication type is unknown. The resource cannot preserve those credentials during a catalog or endpoint change. Configure the connection through Reporting Services Configuration Manager before rerunning. No connection settings were changed. (DSC_SQLRS0007)
'@
