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

Set **LoginCredential** to supply the desired password. **Test** checks
the password if the other properties match. **Set** checks the password
before it changes the login. If the password matches and does not require
a reset, a change to a policy flag does not reset the password.

### Use the default database

**PasswordValidationMethod** defaults to `Login`. The resource connects
as the login. If SQL Server reports database error 4060, 4064 or 976,
the resource tries `master` once. Error 18456 can occur with these errors.
If the response also contains other errors, the resource stops.
The login needs access to `master`. If the retry fails with error 18456,
the resource stops.

An initial error 18456 alone can have several causes. The resource checks
the authentication mode, login status and available default database
status. It stops for a locked login, an enabled login with denied or
revoked `CONNECT SQL` permission, Windows-only mode or a known abnormal
database state. If no cause is apparent, the resource treats 18456 as a
password mismatch for compatibility. This can cause an unnecessary reset.
Failed connections can count toward lockout. Use `PasswordHash` if you
need to avoid these attempts.

If `CONNECT SQL` is denied or revoked for an enabled login, SQL Server
returns 18456 for both a correct and a wrong password. `Login` cannot tell
them apart, so a wrong password stays unchanged. Use `PasswordHash` to
check and correct it.

For a disabled login, SQL Server returns error 18470 if the password is
correct. The resource treats 18456 as a mismatch and resets the password.

### Compare on the server

With **PasswordValidationMethod** set to `PasswordHash`, the configuration
account uses `PWDCOMPARE` on SQL Server. The resource does not sign in as
the target login. Before the resource sends the password, it checks that
the configuration account's connection requires encryption.
Configure a server certificate that the target node trusts. Use a server
name that matches the certificate.

The account needs access to the login's password hash in
`sys.sql_logins` and its expiration and change flags from `LOGINPROPERTY`.
These permissions expose sensitive metadata. On SQL Server 2022 and later
check `VIEW ANY CRYPTOGRAPHICALLY SECURED DEFINITION`. Earlier versions
can require `CONTROL SERVER`. Use `Login` if you cannot grant this access.
If comparison is unavailable, the resource stops before it changes the
login. It does not switch to `Login`.

### Expired passwords and required changes

For both methods, an expired password or a required password change causes
a reset if the login is enabled. If **Disabled** is `true`, **Set** resets
the password before it disables the login.

The methods differ for a login that is already disabled.

- With `Login`, SQL Server returns 18470 for a correct password, even if
  the password must be changed. The resource accepts the password.
- With `PasswordHash`, the resource reads the expiration and change flags.
  It stops if **Disabled** is `true`. Otherwise, it resets the password.

If the password matches and neither flag is set, both methods leave the
password of a disabled login unchanged.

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
