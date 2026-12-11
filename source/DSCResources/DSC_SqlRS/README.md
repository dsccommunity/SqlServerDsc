# Description

The `SqlRS` DSC resource initializes and configures SQL Reporting Services
server.

Use the optional `DatabaseName` property to select a custom-named or existing
Reporting Services catalog. If you omit it, an initialized instance keeps its
current catalog name, including when you change the SQL endpoint. An uninitialized
instance uses the default name for its Reporting Services version and instance.
Reporting Services derives the temporary database name from the primary catalog
name; do not configure the temporary name separately.

## Using an existing catalog

Specify its name in `DatabaseName` and grant the DSC execution identity the SQL
access and metadata permissions listed under **Requirements**. Use a Reporting
Services catalog rather than an empty database. If catalog verification fails,
check permissions and catalog availability before attempting recovery. The
resource preserves an existing database and does not recreate it. Its marker-table
checks do not establish full catalog integrity or replace recovery validation.

When joining a scale-out deployment, you may need to activate the new report
server manually. Connect Report Server Configuration Manager to an initialized
member, open **Scale-out Deployment**, select the waiting server, and choose
**Add Server**. This cross-server activation is not performed automatically.

## Changing the catalog or SQL endpoint

Specify `DatabaseName` to change an initialized instance's catalog. Ensure the
intended catalog already exists at the selected SQL endpoint. If it is missing,
correct the configuration or restore the intended catalog before rerunning DSC.
Automatic creation of a missing catalog is available only for an uninitialized
Reporting Services instance.

Changes on an initialized instance require its current catalog connection to use
service-account authentication. SQL authentication and explicit Windows credentials
cannot be preserved by this resource. Manage those connections through Reporting
Services Configuration Manager instead.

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
  rights described below. For automatic catalog creation, grant `VIEW ANY DATABASE`
  or `ALTER ANY DATABASE` so the login can verify that the catalog is absent.
* Keep SQL connectivity and catalog metadata access available to the DSC execution
  identity on every consistency check, including for an already-configured server.
  Connection and metadata-access failures can prevent desired-state evaluation.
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
