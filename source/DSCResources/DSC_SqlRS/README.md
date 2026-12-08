# Description

The `SqlRS` DSC resource initializes and configures SQL Reporting Services
server.

The optional `DatabaseName` property can be used to select a custom-named or
existing Reporting Services catalog. When it is omitted, the resource preserves
the existing database-name derivation based on the Reporting Services version
and instance name. Reporting Services derives the corresponding temporary
database name from the primary catalog name.

Before creating a catalog, the resource checks whether the resolved database name
already exists. This applies to both an explicitly configured `DatabaseName` and
the automatically derived default name. Existing catalogs are connected without
running the catalog-creation script. Before connecting, the resource checks for
`dbo.ConfigurationInfo` and `dbo.Catalog` as Reporting Services marker tables.
If either marker is missing or not visible, the resource preserves the database
and stops instead of running creation DDL against it. This marker check does not
validate the full catalog schema or detect every partial or damaged catalog.

Connecting a new report server to a catalog that already contains an initialized
report server can leave the new server waiting to join a scale-out deployment.
The resource detects this state and returns an actionable error. To complete the
join, connect Report Server Configuration Manager to an initialized member, open
**Scale-out Deployment**, select the waiting server, and choose **Add Server**.
The resource does not perform this cross-server activation automatically.

The resource compares the SQL server and instance as well as the resolved
catalog name, and reconnects initialized instances when the SQL endpoint changes.
When `DatabaseName` is omitted, an initialized instance retains its current
catalog name, including during an endpoint change. Connectivity and existence
checks use that current name. An uninitialized instance uses the version- and
instance-derived default. Specify `DatabaseName` to request a catalog change.
If the selected catalog is absent and the local Reporting Services instance is
already initialized, the resource stops rather than creating a new empty catalog.
Correct the endpoint or catalog name, or provision and restore the intended catalog
before rerunning. Uninitialized instances retain automatic catalog creation.

Every desired-state test connects to the configured SQL endpoint and checks that
the resolved catalog exists and its two marker tables are visible, even when the
local Reporting Services settings match.
Connection failures and unverifiable catalog absence stop the test. A missing
catalog is out of state for an uninitialized node and an error for an initialized
node; it is never silently accepted from WMI state alone.

The DSC execution identity now needs SQL connectivity and catalog visibility on
every test, including tests of an already-configured node.

If a marker cannot be verified during Test, the resource checks database-level
`VIEW DEFINITION` in the selected catalog before reporting missing markers.
Without that metadata visibility it reports a permissions problem instead of
concluding that the catalog is damaged. These checks remain read-only and do not
constitute full catalog-integrity validation.

Initialized catalog or endpoint changes require the current catalog connection to
use service-account authentication. The resource cannot preserve SQL or explicit
Windows credentials and stops before changing that connection. Configure those
connections through Reporting Services Configuration Manager before rerunning.

## Requirements

* Target machine must be running Windows Server 2012 or later.
* Target machine must be running SQL Server Reporting Services 20012 or later.
* To use parameter `UseSSL` target machine must be running SQL Server Reporting
  Services 2012 or later.
* If `PsDscRunAsCredential` common parameter is used to run the resource, the
  specified credential must have permissions to connect to the SQL Server instance
  specified in `DatabaseServerName` and `DatabaseInstanceName`. Permission to create
  the Reporting Services databases is required only when provisioning an absent
  catalog. Attaching to an existing catalog does not require database-creation
  permission, but still requires the access, metadata visibility, and configuration
  rights described below. Before creation, the login must be able to verify catalog
  absence through `VIEW ANY DATABASE` or `ALTER ANY DATABASE` permission. The resource
  fails closed if it cannot distinguish an absent database from a hidden existing one.
* Attaching to an existing catalog also requires access to that database and
  metadata visibility for `dbo.ConfigurationInfo` and `dbo.Catalog`. Database-level
  `VIEW DEFINITION`, or appropriate permissions on those objects, can provide
  metadata visibility; `VIEW ANY DATABASE` alone does not. These visibility
  permissions do not replace the rights required for catalog configuration.
  If marker verification fails, check the execution identity's database access
  and metadata permissions before concluding that the catalog needs recovery.
* Parameter `Encrypt` controls whether the connection used by `Invoke-SqlCmd`
  should enforce encryption. This parameter can only be used together with the
  module _SqlServer_ v22.x (minimum v22.0.49-preview). The parameter will be
  ignored if an older major versions of the module _SqlServer_ is used.
  Encryption is mandatory by default, which generates the following exception
  when the correct certificates are not present:

  ```plaintext
  A connection was successfully established with the server, but then
  an error occurred during the login process. (provider: SSL Provider,
  error: 0 - The certificate chain was issued by an authority that is
  not trusted.)
  ```

  For more details, see the article [Connect to SQL Server with strict encryption](https://learn.microsoft.com/en-us/sql/relational-databases/security/networking/connect-with-strict-encryption?view=sql-server-ver16)
  and [Configure SQL Server Database Engine for encrypting connections](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/configure-sql-server-encryption?view=sql-server-ver16).
* Parameter `StatementTimeout` controls the SQL timeout used when creating or
  checking the Reporting Services databases, including catalog metadata checks.
  The shared SQL connection implementation uses this value for both connection
  establishment and query execution. The default
  is 600 seconds (10 minutes).

## Known issues

* This resource does not currently have full SSL support, please see
  [issue #587](https://github.com/dsccommunity/SqlServerDsc/issues/587) for more
  information.

All issues are not listed here, see [here for all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlRS).

## Known error messages

### Error: `The parameter is incorrect (HRESULT:-2147024809)`

This is caused by trying to add an URL with the wrong format
i.e. 'htp://+:80'.

### Error: `The Url has already been reserved (HRESULT:-2147220932)`

This is caused when the URL is already reserved. For example when 'http://+:80'
already exist.

### Error: `Cannot create a file when that file already exists (HRESULT:-2147024713)`

This is caused when trying to add another URL using the same protocol. For example
when trying to add 'http://+:443' when 'http://+:80' already exist.

### Error: `A connection was successfully established with the server, but then an error occurred during the login process`

This is cause by encryption certificates are not correctly configured. Configure
the certificates so that encryption works, or turn off the need of encryption
by setting `Encrypt` to `Optional` (not recommended).
