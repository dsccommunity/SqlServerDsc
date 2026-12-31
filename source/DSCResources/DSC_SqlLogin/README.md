# Description

The `SqlLogin` DSC resource manages SQL Server logins
for a SQL Server instance.

## Requirements

* Target machine must be running Windows Server 2012 or later.
* Target machine must be running SQL Server Database Engine 2012 or later.
* When the `LoginType` of `'SqlLogin'` is used, then the login authentication
  mode must have been set to `Mixed` or `Normal`. If set to `Integrated`
  and error will be thrown.
* The `LoginMustChangePassword` parameter is only valid on a `SqlLogin`
  where the `LoginType` parameter is set to `'SqlLogin'`.
* The `LoginMustChangePassword` parameter can **not** be used to change
  this setting on a pre-existing `SqlLogin` - This parameter can only
  be used when creating a new `SqlLogin` and where subsequent updates will
  not be applied or, alternatively, when the desired state will not change (for example,
  where `LoginMustChangePassword` is initially set to `$false` and will always
  be set to `$false`).
* The `LoginPasswordPolicyEnforced` parameter cannot be set to `$false` if
  the parameter `LoginPasswordExpirationEnabled` is set to `$true`, or if
  the property `PasswordExpirationEnabled` of the login has already been
  set to `$true` by other means. It will result in the error
  _"The CHECK_EXPIRATION option cannot be used when CHECK_POLICY is OFF"_.
  If the parameter `LoginPasswordPolicyEnforced` is set to to `$false` then
  `LoginPasswordExpirationEnabled` must also be set to `$false`.

## Check the password of an existing SQL login

Supply **LoginCredential** for a SQL login. **Test** checks the password
only if the other properties match.

### Use the default database

**PasswordValidationMethod** defaults to `Login`. **Test** connects as the
login to its default database. Failed attempts can count toward lockout.
For errors 976, 4060 or 4064, alone or with 18456, **Test** tries
`master` once. Give the login access to `master` for this check. If the
retry fails for an unknown reason, **Test** stops.

For error 18456, **Test** checks the authentication mode, login status
and default database. For an enabled login, it checks effective
`CONNECT SQL` access and `CONNECT` on the endpoint if the configuration
account can impersonate the login. This check includes server roles.
Without impersonation, a direct deny of `CONNECT SQL` can still confirm
missing access for a login outside `sysadmin`. You do not need to grant
impersonation. If **Test** confirms missing
access, it stops even if the password is wrong. Restore access or use
`PasswordHash`.

The endpoint is the one that the configuration account's own connection
uses, for example `TSQL Default TCP`. If you create a second T-SQL
endpoint, _SQL Server_ removes the `CONNECT` permission of `public` on the
default endpoint. Then grant `CONNECT` on the endpoint to the logins
that use it. If the configuration account cannot see the endpoint,
**Test** stops. This occurs if the account is denied `VIEW DEFINITION`
on the endpoint.

The access check runs in `master`. If the check itself fails, for example
because the query times out or `master` denies the login, **Test** stops
with an error. **SuppressPasswordResetWarning** does not silence this
error. Correct the failure and apply the configuration again. If `master`
denies the login and the configuration account can impersonate it, **Test**
stops even if the password is wrong. Restore access to `master` or use
`PasswordHash`.

If **Test** cannot determine access and finds no other cause, it returns
`false` and warns that **Set** can reset a correct password. To silence
only this warning, set **SuppressPasswordResetWarning** to `true`. With
`Login`, **Set** always sets the supplied password on an existing SQL
login, even for a policy change. **Set** does not sign in as that login.

With `Login`, **Test** can also mistake a correct password for a wrong one
while a command such as `ALTER DATABASE ... SET OFFLINE` waits for other
users to disconnect from the default database. Until the command finishes,
_SQL Server_ can return error 18456 for a correct password. **Test** does
not detect this. It returns `false`, even without a warning, and **Set**
resets the password. Use `PasswordHash` to avoid this.

Use `PasswordHash` for reliable comparison. With this method, **Set**
checks the password before it changes the login. It preserves a matching
password unless it has expired or must change.

### Compare on the server

With **PasswordValidationMethod** set to `PasswordHash`, the configuration
account uses `PWDCOMPARE` on _SQL Server_. The resource does not sign in as
the target login. Before the resource sends the password, it checks that
the configuration account's connection requires encryption.
Configure a server certificate that the target node trusts. Use a server
name that matches the certificate.

The account needs access to the login's password hash in
`sys.sql_logins` and its expiration and change flags from `LOGINPROPERTY`.
These permissions expose sensitive metadata. On _SQL Server 2022_ and later
check `VIEW ANY CRYPTOGRAPHICALLY SECURED DEFINITION`. Earlier versions
can require `CONTROL SERVER`. Use `Login` if you cannot grant this access.
If comparison is unavailable or the resource cannot release the connection,
the resource stops before it changes the login. It does not switch to
`Login`.

### Expired passwords and required changes

For both methods, an expired password or a required password change causes
a reset if the login is enabled. If **Disabled** is `true`, **Set** resets
the password before it disables the login.

The methods differ for a login that is already disabled.

- With `Login`, _SQL Server_ returns 18470 for a correct password, even if
  the password must be changed. The resource accepts the password.
- With `PasswordHash`, the resource reads the expiration and change flags.
  It stops if **Disabled** is `true`. Otherwise, it resets the password.

If neither flag is set, `PasswordHash` preserves a matching password
for a disabled login. With `Login`, **Set** still sets the supplied password.

## Recover from a partial update

**Set** can change the password policy and expiration settings before it
resets the password. If the reset fails, the new settings remain in effect.

1. Check the login in `sys.sql_logins`. Compare `is_policy_checked` and
  `is_expiration_checked` with the desired settings.
1. Correct the cause of the failure. For example, supply a **LoginCredential**
  that meets the new policy. Apply the configuration again.
1. Run **Test** to verify the settings and the password.

If you must undo the update, restore the previous policy and expiration
settings together. Verify the active credential before you resume DSC.

## Known issues

All issues are not listed here, see [here for all open issues](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlLogin).
