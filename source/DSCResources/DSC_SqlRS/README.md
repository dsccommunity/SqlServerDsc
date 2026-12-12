# Description

Use _SqlRS_ to initialize an installed _SQL Server Reporting Services_ (SSRS)
instance, connect it to a report server database (the catalog), and configure
the web service and portal URLs.

## Requirements

- The target node must run _Windows Server_ 2012 or later.
- The target node must run _SQL Server Reporting Services_ 2012 or later.

### SQL permissions

Grant the following permissions to the account that runs the resource. If you
set **PsDscRunAsCredential**, use the account specified in that credential.

- **Every consistency check** requires a connection to the _SQL Server_
  instance and access to the catalog once it exists. Keep these permissions
  after setup.
  The account must be able to view metadata for `dbo.ConfigurationInfo` and
  `dbo.Catalog`. You can grant `VIEW DEFINITION` on those two tables or on the
  database. `VIEW ANY DATABASE` alone does not expose table metadata.
- **Creating a catalog** also requires permission to create databases and
  either `VIEW ANY DATABASE` or `ALTER ANY DATABASE` to confirm that the name
  is available. You can use an existing catalog without granting permission
  to create databases.
- **Connecting SSRS to a new or existing catalog** requires permission to
  grant the SSRS service account access to the report server databases.

## Choose a catalog

Set **InstanceName** to the SSRS instance on the target node. Use
**DatabaseServerName** and **DatabaseInstanceName** to identify the
_SQL Server_ instance that hosts the catalog.

Set **DatabaseName** if you want to choose the catalog name. Specify only
the primary database name. SSRS derives the temporary database name from it.

### Initialize a new report server

- To have _SqlRS_ create a catalog, choose an unused database name. Creating
  an empty database with that name first prevents initialization.
- To reuse a catalog, specify an existing SSRS database. If you restored it,
  verify that recovery is complete and the catalog is ready to use before
  applying the configuration.
- To join a scale-out deployment, specify the shared catalog. If the server
  is waiting to join, follow the steps for `DSC_SQLRS0003` below.

If you omit **DatabaseName** during initialization, the default depends on
which SSRS instance you are configuring.

- For SSRS 2017 and later, or a default instance on earlier versions, the
  name is `ReportServer`.
- For a named instance on SSRS 2016 or earlier, _SqlRS_ appends `$` and the
  SSRS instance name to `ReportServer`. For example, the default for `Finance`
  is `ReportServer$Finance`.

### Change the catalog or move to another SQL Server instance

Make sure the catalog already exists on the destination _SQL Server_ instance.
_SqlRS_ keeps the current catalog name if you omit **DatabaseName**, even
when you change **DatabaseServerName** or **DatabaseInstanceName**. Specify
**DatabaseName** if the destination catalog has a different name.

_SqlRS_ can change the connection only when SSRS currently connects using
its service account. If the connection uses SQL authentication or explicit
Windows credentials, use _Report Server Configuration Manager_ to change it
before applying the updated DSC configuration.

## Configure connections and URLs

- To require encryption for the SQL connections that DSC uses to check and
  configure the catalog, set **Encrypt** to `Mandatory`. _SqlRS_ treats
  `Strict` the same as `Mandatory`. If you omit **Encrypt** or set it to
  `Optional`, the SQL client and server settings determine encryption.
- If SQL connections or queries time out, adjust **StatementTimeout**. The
  default is `600` seconds (10 minutes) for each connection attempt and query.
- Use **ReportServerReservedUrl** for the web service and **ReportsReservedUrl**
  for the portal. For each parameter you set, include every reservation you
  want to keep. If you omit either parameter, _SqlRS_ uses `http://+:80`
  for that application during initialization and keeps its existing
  reservations on an initialized server.

## Plan for service restarts

Initial setup restarts the SSRS service even if **SuppressRestart** is `$true`.
On an initialized server, set **SuppressRestart** to `$true` to schedule the
restart yourself. If SSRS needs more time to become available after an
automatic restart, set **RestartTimeout** to the number of additional seconds
DSC should wait.

## Known issues

For HTTPS, configure the certificate bindings separately and specify HTTPS
URL reservations. Setting **UseSsl** to `$true` does not bind a certificate.
See [issue #587](https://github.com/dsccommunity/SqlServerDsc/issues/587).

[View open issues for _SqlRS_](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlRS).

## Known error messages

### `DSC_SQLRS0003` — Report server waiting to join

Connect _Report Server Configuration Manager_ to the initialized member named
in the message. Open **Scale-out Deployment**, select the waiting server, and
choose **Add Server**. Run DSC again after the server joins.

### `DSC_SQLRS0004` — Cannot determine whether the database exists

Check the _SQL Server_ instance and catalog name. If the database exists,
verify that the account running the resource can see it. For a new database,
verify that the account has `VIEW ANY DATABASE` or `ALTER ANY DATABASE`.

### `DSC_SQLRS0005` or `DSC_SQLRS0008` — Cannot verify the catalog

Check the database name and confirm that the account running the resource can
access the database and see both tables listed under **SQL permissions**. If the
tables are missing, select a valid SSRS catalog or restore the intended one.
_SqlRS_ leaves the existing database in place.

### `DSC_SQLRS0006` — Catalog missing on an initialized server

Check the destination _SQL Server_ instance and catalog name. If both are
correct, restore the catalog on the destination before rerunning DSC.
_SqlRS_ creates a missing catalog only during initial setup.

### `DSC_SQLRS0007` — Cannot preserve catalog credentials

Use _Report Server Configuration Manager_ to connect SSRS to the intended
catalog with the required credentials. Make sure the server, instance, and
catalog names match your DSC configuration before rerunning DSC.

### The certificate chain was issued by an authority that is not trusted

Check the certificate presented by _SQL Server_ and make sure the target
node trusts its issuing certificate authority. See
[Configure SQL Server encryption](https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/special-cases-for-encrypting-connections-sql-server).

### URL reservation errors

- `The parameter is incorrect` (`HRESULT:-2147024809`). Check the URL scheme
  and port. For example, correct `htp://+:80` to `http://+:80`.
- `The Url has already been reserved` (`HRESULT:-2147220932`). Check for a
  duplicate reservation for the same application and remove the duplicate
  from your configuration.
- `Cannot create a file when that file already exists` (`HRESULT:-2147024713`).
  Check for another reservation using the same protocol, even on a different
  port. Resolve the conflict before rerunning DSC.
