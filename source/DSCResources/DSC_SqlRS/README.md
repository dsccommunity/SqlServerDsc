# Description

Use _SqlRS_ to initialize and configure an installed instance of
_SQL Server Reporting Services_ (SSRS). The resource connects SSRS to a
report server database (the catalog) and configures the web service and
portal URLs.

## Requirements

- The target node must run _Windows Server_ 2012 or later.
- The target node must run _SQL Server Reporting Services_ 2012 or later.

### SQL permissions

The account that runs the resource needs the permissions for each applicable
task. If you set **PsDscRunAsCredential**, give these permissions to the
account you specify.

- For each consistency check, the account needs access to `master` on the
  _SQL Server_ instance. If the catalog exists, the account also needs
  access to it. Keep this access after setup.
- To create a catalog, the account needs permission to create databases.
  If necessary, grant `CREATE DATABASE` in `master` for this task.
  You can omit this permission if you use an existing catalog.
- To check that a new catalog name is available, the login can use
  `VIEW ANY DATABASE` on the instance. If the login already has
  `ALTER ANY DATABASE`, it needs no additional permission for this check.
- The account must be able to grant database access to the SSRS service
  account. This applies when you connect SSRS to a new or existing catalog.

### Catalog metadata

For each consistency check, the account that runs the resource must be able
to see the metadata for `dbo.ConfigurationInfo` and `dbo.Catalog` in the
existing catalog. `VIEW ANY DATABASE` alone does not give access to table
metadata.

If the account cannot see the metadata for a table, grant `VIEW DEFINITION`
on that table. You do not need to grant it on the entire database.

## Choose a catalog

Set **InstanceName** to the name of the SSRS instance on the target node.
Use **DatabaseServerName** and **DatabaseInstanceName** to identify the
_SQL Server_ instance that hosts the catalog.

To select a catalog by name, set **DatabaseName** to the name of the
primary database. SSRS uses this name to determine the name of the
temporary database.

### Initialize a new report server

- To create a catalog, select a database name that is available. If you
  create an empty database with that name first, _SqlRS_ cannot initialize
  the report server.
- To use an existing catalog, specify the name of an SSRS database. If you
  restored the database, make sure that recovery is complete. Check that the
  catalog is ready for use before you apply the configuration.
- To join a scale-out deployment, specify the shared catalog. If the server
  waits for approval, follow the steps for `DSC_SQLRS0003` below.

If you omit **DatabaseName** during initialization, _SqlRS_ selects a name
for the catalog.

- For SSRS 2017 or later, _SqlRS_ uses `ReportServer`.
- For SSRS 2016 or earlier, _SqlRS_ uses `ReportServer` for the default
  instance. For a named instance, it adds `$` and the SSRS instance name.
  For example, the default catalog name for `Finance` is `ReportServer$Finance`.

### Change the catalog or move to another SQL Server instance

Before you move the catalog, connect _Report Server Configuration Manager_
to the source SSRS instance. On the **Encryption Keys** page, back up the
encryption keys.

Make sure that the catalog exists on the destination _SQL Server_ instance.
If you omit **DatabaseName**, _SqlRS_ keeps the current catalog name.
This also applies when you change **DatabaseServerName** or
**DatabaseInstanceName**. If the destination catalog has a different name,
specify that name in **DatabaseName**.

_SqlRS_ can change the connection only if SSRS uses its service account
for the current connection. If SSRS uses SQL authentication or explicit
Windows credentials, change the connection in
_Report Server Configuration Manager_. Then apply the new DSC configuration.

After the destination SSRS instance connects to the moved catalog, use
_Report Server Configuration Manager_ to restore the keys on that instance.
On the **Encryption Keys** page, select **Restore**. Specify the backup
file and its password so that SSRS can read the encrypted data.

## Configure SQL connections

To require encryption when DSC checks or configures the catalog, set
**Encrypt** to `Mandatory`. In _SqlRS_, `Strict` has the same effect as
`Mandatory`. If you omit **Encrypt** or select `Optional`, the SQL client
and server settings determine whether the connection uses encryption.

If a connection or query times out, adjust **StatementTimeout**. The
default is `600` seconds (10 minutes). This limit applies separately to
each connection attempt and each query.

## Configure URL reservations

Use **ReportServerReservedUrl** for the web service and **ReportsReservedUrl**
for the portal. For each parameter you set, include all the reservations
you want to keep.

During initialization, _SqlRS_ adds URL reservations only when it sets the
virtual directory for that application. If you omit the URL parameter,
the default reservation is `http://+:80`.

If initialization fails after _SqlRS_ sets the virtual directory, check
the reservations for that application. If the directory already has the
requested name, _SqlRS_ skips the reservations when you retry initialization.
Use _Report Server Configuration Manager_ to add any missing reservations
before you run DSC again.

On an initialized server, _SqlRS_ keeps the existing reservations for each
application whose URL parameter you omit.

## Plan for service restarts

During initialization, _SqlRS_ restarts the SSRS service even if you set
**SuppressRestart** to `$true`. On an initialized server, set
**SuppressRestart** to `$true` if you want to restart the service yourself.

If SSRS needs more time to start after an automatic restart, use
**RestartTimeout**. Specify how many additional seconds DSC must wait
before it continues.

## Known issues

If you use HTTPS, specify HTTPS URL reservations. Configure the certificate
bindings separately. When you set **UseSsl** to `$true`, _SqlRS_ does not
bind a certificate. See [issue #587](https://github.com/dsccommunity/SqlServerDsc/issues/587).

[View open issues for _SqlRS_](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlRS).

## Known error messages

### `DSC_SQLRS0003` — Report server waiting to join

Connect _Report Server Configuration Manager_ to the initialized member
that the message identifies. Open **Scale-out Deployment**. Select the
server that is waiting to join. Then select **Add Server**.

After the server joins, run DSC again.

### `DSC_SQLRS0004` — Cannot determine whether the database exists

Check the _SQL Server_ instance and the catalog name. If the database exists,
make sure that the account that runs the resource can see it. For a new
database, verify that the login can check the availability of the name.
See **SQL permissions**.

### `DSC_SQLRS0005` — Cannot verify the catalog

Check the database name and the account's access to the catalog. Verify
that the account can see the metadata for both tables under
**Catalog metadata**. If you confirm that one or both tables are missing,
select a valid SSRS catalog or restore the correct catalog. _SqlRS_ keeps
the existing database.

### `DSC_SQLRS0006` — Catalog missing on an initialized server

Check the destination _SQL Server_ instance and the catalog name. If both
are correct, restore the catalog on the destination before you run DSC again.
_SqlRS_ creates a catalog only during initialization.

### `DSC_SQLRS0007` — Cannot preserve catalog credentials

Use _Report Server Configuration Manager_ to connect SSRS to the correct
catalog with the required credentials. Before you run DSC again, make sure
that the server, instance, and catalog names match your configuration.

### `DSC_SQLRS0008` — Cannot view catalog metadata

Check the database name and the account's access to the catalog. If both
tables exist, give the account access to their metadata and run DSC again.
If you cannot verify both tables, use an account with `VIEW DEFINITION`
on the catalog database to check for missing tables before you start
database recovery.

### The certificate chain was issued by an authority that is not trusted

Check the certificate that _SQL Server_ uses. Make sure that the target
node trusts the certificate authority that issued the certificate. See
[Configure SQL Server encryption](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/special-cases-for-encrypting-connections-sql-server).

### URL reservation errors

- `The parameter is incorrect` (`HRESULT:-2147024809`). Check the URL scheme
  and port. For example, change `htp://+:80` to `http://+:80`.
- `The Url has already been reserved` (`HRESULT:-2147220932`). Check for a
  duplicate reservation for the same application. Remove the duplicate
  from your configuration.
- `Cannot create a file when that file already exists` (`HRESULT:-2147024713`).
  Check for another reservation with the same protocol, even on a different
  port. Correct the conflict before you run DSC again.
