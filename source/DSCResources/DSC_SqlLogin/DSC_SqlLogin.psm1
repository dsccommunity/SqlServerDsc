$script:sqlServerDscHelperModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Modules\SqlServerDsc.Common'
$script:resourceHelperModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\..\Modules\DscResource.Common'

Import-Module -Name $script:sqlServerDscHelperModulePath
Import-Module -Name $script:resourceHelperModulePath

$script:localizedData = Get-LocalizedData -DefaultUICulture 'en-US'

<#
    .SYNOPSIS
        Gets the specified login by name.

    .PARAMETER Name
        The name of the login to retrieve.

    .PARAMETER ServerName
        Hostname of the SQL Server to retrieve the login from. Default value is
        the current computer name.

    .PARAMETER InstanceName
        Name of the SQL instance to retrieve the login from.
#>
function Get-TargetResource
{
    [CmdletBinding()]
    [OutputType([System.Collections.Hashtable])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ServerName = (Get-ComputerName),

        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName
    )

    Write-Verbose -Message (
        $script:localizedData.GetLogin -f $Name, $ServerName, $InstanceName
    )

    $serverObject = Connect-SQL -ServerName $ServerName -InstanceName $InstanceName -ErrorAction 'Stop'
    if ($serverObject)
    {
        $login = $serverObject.Logins[$Name]

        if ($login)
        {
            $ensure = 'Present'
        }
        else
        {
            $ensure = 'Absent'
        }
    }

    Write-Verbose -Message (
        $script:localizedData.LoginCurrentState -f $Name, $ensure, $ServerName, $InstanceName
    )

    $returnValue = @{
        Ensure          = $ensure
        Name            = $Name
        LoginType       = $login.LoginType
        ServerName      = $ServerName
        InstanceName    = $InstanceName
        Disabled        = $login.IsDisabled
        DefaultDatabase = $login.DefaultDatabase
        Language        = $login.Language
        Sid             = $login.Sid
    }

    if ($login.LoginType -eq 'SqlLogin')
    {
        $returnValue.Add('LoginMustChangePassword', $login.MustChangePassword)
        $returnValue.Add('LoginPasswordExpirationEnabled', $login.PasswordExpirationEnabled)
        $returnValue.Add('LoginPasswordPolicyEnforced', $login.PasswordPolicyEnforced)
    }

    return $returnValue
}

<#
    .SYNOPSIS
        Creates a login.

    .PARAMETER Ensure
        Specifies if the login to exist. Default is 'Present'.

    .PARAMETER Name
        The name of the login to retrieve.

    .PARAMETER LoginType
        The type of login to create. Default is 'WindowsUser'

    .PARAMETER ServerName
        Hostname of the SQL Server to create the login on. Default value is the
        current computer name.

    .PARAMETER InstanceName
        Name of the SQL instance to create the login on.

    .PARAMETER LoginCredential
        The credential containing the password for a SQL Login. Only applies if the login type is SqlLogin.

    .PARAMETER PasswordValidationMethod
        Select Login to check the credential by connecting, or PasswordHash to compare it on the server.

    .PARAMETER SuppressPasswordResetWarning
        Silence only the Login warning for unknown CONNECT SQL or endpoint access. This does not change Set.

    .PARAMETER LoginMustChangePassword
        Specifies if the login is required to have its password change on the next login. Only applies to SQL Logins. Does not update pre-existing SQL Logins.

    .PARAMETER LoginPasswordExpirationEnabled
        Specifies if the login password is required to expire in accordance to the operating system security policy. Only applies to SQL Logins.

    .PARAMETER LoginPasswordPolicyEnforced
        Specifies if the login password is required to conform to the password policy specified in the system security policy. Only applies to SQL Logins.

    .PARAMETER Disabled
        Specifies if the login is disabled. Default is $false.

    .PARAMETER DefaultDatabase
        Specifies the default database for the login.

    .PARAMETER Language
        Specifies the default language for the login.

    .PARAMETER Sid
        Specifies the security identifier (SID) for the login. Only applies to SQL Logins. The value should be a hexadecimal string (e.g. '0x1234...').
#>
function Set-TargetResource
{
    [CmdletBinding()]
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingPlainTextForPassword', 'PasswordValidationMethod', Justification = 'ValidateSet limits this method selector to Login and PasswordHash. LoginCredential holds the credential.')]
    param
    (
        [Parameter()]
        [ValidateSet('Present', 'Absent')]
        [System.String]
        $Ensure = 'Present',

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [ValidateSet(
            'WindowsUser',
            'WindowsGroup',
            'SqlLogin',
            'Certificate',
            'AsymmetricKey',
            'ExternalUser',
            'ExternalGroup'
        )]
        [System.String]
        $LoginType = 'WindowsUser',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ServerName = (Get-ComputerName),

        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $LoginCredential,

        [Parameter()]
        [ValidateSet('Login', 'PasswordHash')]
        [System.String]
        $PasswordValidationMethod = 'Login',

        [Parameter()]
        [System.Boolean]
        $SuppressPasswordResetWarning = $false,

        [Parameter()]
        [System.Boolean]
        $LoginMustChangePassword,

        [Parameter()]
        [System.Boolean]
        $LoginPasswordExpirationEnabled,

        [Parameter()]
        [System.Boolean]
        $LoginPasswordPolicyEnforced,

        [Parameter()]
        [System.Boolean]
        $Disabled,

        [Parameter()]
        [System.String]
        $DefaultDatabase,

        [Parameter()]
        [System.String]
        $Language,

        [Parameter()]
        [ValidatePattern('^0x([0-9A-Fa-f]{2})+$')]
        [System.String]
        $Sid
    )

    $compareOnServer = $Ensure -eq 'Present' -and $LoginCredential -and $PasswordValidationMethod -eq 'PasswordHash'
    $connectionParameters = @{
        ServerName   = $ServerName
        InstanceName = $InstanceName
        Encrypt      = $compareOnServer
        ErrorAction  = 'Stop'
    }

    try
    {
        $serverObject = Connect-SQL @connectionParameters
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    switch ( $Ensure )
    {
        'Present'
        {
            if ( $serverObject.Logins[$Name] )
            {
                $login = $serverObject.Logins[$Name]

                if ( $login.LoginType -eq 'SqlLogin' )
                {
                    # There is no way to update 'MustChangePassword' on existing login so must explicitly throw exception to avoid this functionality being assumed
                    if ( $PSBoundParameters.ContainsKey('LoginMustChangePassword') -and $login.MustChangePassword -ne $LoginMustChangePassword )
                    {
                        $errorMessage = $script:localizedData.MustChangePasswordCannotBeChanged
                        New-InvalidOperationException -Message $errorMessage
                    }

                    # Validate before changing any property of the existing login.
                    $changePassword = [System.Boolean] $LoginCredential

                    if ($compareOnServer)
                    {
                        # Reset an expired or must-change password before disabling an enabled login.
                        $validationParameters = @{
                            Name         = $Name
                            ServerName   = $ServerName
                            InstanceName = $InstanceName
                            Credential   = $LoginCredential
                            Method       = $PasswordValidationMethod
                            Disabled     = $Disabled -and $login.IsDisabled
                            ServerObject = $serverObject
                        }

                        try
                        {
                            $credentialMatches = Test-SqlLoginCredential @validationParameters -ErrorAction 'Stop'

                            if ($credentialMatches -isnot [System.Boolean])
                            {
                                New-InvalidOperationException -Message $script:localizedData.PasswordValidationError
                            }
                        }
                        catch
                        {
                            $PSCmdlet.ThrowTerminatingError($_)
                        }

                        $changePassword = -not $credentialMatches
                    }

                    # Update SQL login data if either `PasswordPolicyEnforced or `PasswordExpirationEnabled` is specified and not in desired state.
                    # Avoids executing `Update-SQLServerLogin` twice if both are not in desired state.
                    if ( ( $PSBoundParameters.ContainsKey('LoginPasswordPolicyEnforced') -and $login.PasswordPolicyEnforced -ne $LoginPasswordPolicyEnforced ) -or
                         ( $PSBoundParameters.ContainsKey('LoginPasswordExpirationEnabled') -and $login.PasswordExpirationEnabled -ne $LoginPasswordExpirationEnabled ) )
                    {
                        <#
                            PasswordExpirationEnabled can only be set to $true if PasswordPolicyEnforced
                            is also set or already set to $true. Otherwise the SQL Server will throw the
                            exception "The CHECK_EXPIRATION option cannot be used when CHECK_POLICY is OFF".
                        #>
                        if ( $PSBoundParameters.ContainsKey('LoginPasswordPolicyEnforced') )
                        {
                            Write-Verbose -Message (
                                $script:localizedData.SetPasswordPolicyEnforced -f $LoginPasswordPolicyEnforced, $Name, $ServerName, $InstanceName
                            )

                            $login.PasswordPolicyEnforced = $LoginPasswordPolicyEnforced
                        }

                        if ( $PSBoundParameters.ContainsKey('LoginPasswordExpirationEnabled') )
                        {
                            Write-Verbose -Message (
                                $script:localizedData.SetPasswordExpirationEnabled -f $LoginPasswordExpirationEnabled, $Name, $ServerName, $InstanceName
                            )

                            $login.PasswordExpirationEnabled = $LoginPasswordExpirationEnabled
                        }

                        Update-SQLServerLogin -Login $login
                    }

                    # Set the password if it is specified
                    if ($changePassword)
                    {
                        Write-Verbose -Message (
                            $script:localizedData.SetPassword -f $Name, $ServerName, $InstanceName
                        )

                        Set-SQLServerLoginPassword -Login $login -SecureString $LoginCredential.Password
                    }
                }

                if ( $PSBoundParameters.ContainsKey('Disabled') -and ($login.IsDisabled -ne $Disabled) )
                {
                    if ( $Disabled )
                    {
                        Write-Verbose -Message (
                            $script:localizedData.SetDisabled -f $Name, $ServerName, $InstanceName
                        )

                        $login.Disable()
                    }
                    else
                    {
                        Write-Verbose -Message (
                            $script:localizedData.SetEnabled -f $Name, $ServerName, $InstanceName
                        )

                        $login.Enable()
                    }
                }

                if ( ( $PSBoundParameters.ContainsKey('DefaultDatabase') -and ($login.DefaultDatabase -ne $DefaultDatabase) ) -or
                     ( $PSBoundParameters.ContainsKey('Language') -and ($login.Language -ne $Language) )
                   )
                {
                    if ( $PSBoundParameters.ContainsKey('DefaultDatabase') )
                    {
                        $login.DefaultDatabase = $DefaultDatabase
                    }

                    if ( $PSBoundParameters.ContainsKey('Language') )
                    {
                        $login.Language = $Language
                    }
                    Update-SQLServerLogin -Login $login
                }
            }
            else
            {
                # Some login types need additional work. These will need to be fleshed out more in the future
                if ( @('Certificate', 'AsymmetricKey', 'ExternalUser', 'ExternalGroup') -contains $LoginType )
                {
                    $errorMessage = $script:localizedData.LoginTypeNotImplemented -f $LoginType
                    New-NotImplementedException -Message $errorMessage
                }

                if ( ( $LoginType -eq 'SqlLogin' ) -and ( -not $LoginCredential ) )
                {
                    $errorMessage = $script:localizedData.LoginCredentialNotFound -f $Name
                    New-ObjectNotFoundException -Message $errorMessage
                }

                Write-Verbose -Message (
                    $script:localizedData.CreateLogin -f $Name, $LoginType, $ServerName, $InstanceName
                )

                $login = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Login' -ArgumentList $serverObject, $Name
                $login.LoginType = $LoginType

                switch ($LoginType)
                {
                    'SqlLogin'
                    {
                        # Verify the instance is in Mixed authentication mode
                        if ( $serverObject.LoginMode -notmatch 'Mixed|Normal' )
                        {
                            $errorMessage = $script:localizedData.IncorrectLoginMode -f $ServerName, $InstanceName, $serverObject.LoginMode
                            New-InvalidOperationException -Message $errorMessage
                        }

                        <#
                            PasswordExpirationEnabled can only be set to $true if PasswordPolicyEnforced
                            is also set to $true. If not the SQL Server will throw the exception
                            "The CHECK_EXPIRATION option cannot be used when CHECK_POLICY is OFF".
                        #>
                        $login.PasswordPolicyEnforced = $LoginPasswordPolicyEnforced
                        $login.PasswordExpirationEnabled = $LoginPasswordExpirationEnabled

                        if ( $LoginMustChangePassword )
                        {
                            $LoginCreateOptions = [Microsoft.SqlServer.Management.Smo.LoginCreateOptions]::MustChange
                        }
                        else
                        {
                            $LoginCreateOptions = [Microsoft.SqlServer.Management.Smo.LoginCreateOptions]::None
                        }

                        if ( $PSBoundParameters.ContainsKey('Sid') )
                        {
                            $login.Sid = ([byte[]] -split ( $Sid -replace '^0x', '' -replace '..', '0x$& '))
                        }

                        New-SQLServerLogin -Login $login -LoginCreateOptions $LoginCreateOptions -SecureString $LoginCredential.Password -ErrorAction 'Stop'
                    }

                    default
                    {
                        New-SQLServerLogin -Login $login
                    }
                }

                # We can only disable the login once it's been created
                if ( $Disabled )
                {
                    Write-Verbose -Message (
                        $script:localizedData.SetDisabled -f $Name, $ServerName, $InstanceName
                    )

                    $login.Disable()
                }

                if ( ( $PSBoundParameters.ContainsKey('DefaultDatabase') -and ($login.DefaultDatabase -ne $DefaultDatabase) ) -or
                     ( $PSBoundParameters.ContainsKey('Language') -and ($login.Language -ne $Language) )
                   )
                {
                    # Set the default database if specified
                    if ( $PSBoundParameters.ContainsKey('DefaultDatabase') )
                    {
                        $login.DefaultDatabase = $DefaultDatabase
                    }

                    # Set the language if specified
                    if ( $PSBoundParameters.ContainsKey('Language') )
                    {
                        $login.Language = $Language
                    }
                    Update-SQLServerLogin -Login $login
                }
            }
        }

        'Absent'
        {
            if ( $serverObject.Logins[$Name] )
            {
                Write-Verbose -Message (
                    $script:localizedData.DropLogin -f $Name, $ServerName, $InstanceName
                )

                Remove-SQLServerLogin -Login $serverObject.Logins[$Name]
            }
        }
    }
}

<#
    .SYNOPSIS
        Tests to verify the login exists and the properties are correctly set.

    .PARAMETER Ensure
        Specifies if the login is supposed to exist. Default is 'Present'.

    .PARAMETER Name
        The name of the login.

    .PARAMETER LoginType
        The type of login. Default is 'WindowsUser'

    .PARAMETER ServerName
        Hostname of the SQL Server to create the login on. Default value is the
        current computer name.

    .PARAMETER InstanceName
        Name of the SQL instance.

    .PARAMETER LoginCredential
        The credential containing the password for a SQL Login. Only applies if the login type is SqlLogin.

    .PARAMETER PasswordValidationMethod
        Select Login to check the credential by connecting, or PasswordHash to compare it on the server.

    .PARAMETER SuppressPasswordResetWarning
        Silence only the Login warning for unknown CONNECT SQL or endpoint access. This does not change Set.

    .PARAMETER LoginMustChangePassword
        Specifies if the login is required to have its password change on the next login. Only applies to SQL Logins.

    .PARAMETER LoginPasswordExpirationEnabled
        Specifies if the login password is required to expire in accordance to the operating system security policy. Only applies to SQL Logins.

    .PARAMETER LoginPasswordPolicyEnforced
        Specifies if the login password is required to conform to the password policy specified in the system security policy. Only applies to SQL Logins.

    .PARAMETER Disabled
        Specifies if the login is disabled. Default is $false.

    .PARAMETER DefaultDatabase
        Specifies the default database for the login.

    .PARAMETER Language
        Specifies the default language for the login.

    .PARAMETER Sid
        Specifies the security identifier (SID) for the login. Only applies to SQL Logins. The value should be a hexadecimal string (e.g. '0x1234...').

        Not currently used in Test-TargetResource to enforce Sid.
#>
function Test-TargetResource
{
    [CmdletBinding()]
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingPlainTextForPassword', 'PasswordValidationMethod', Justification = 'ValidateSet limits this method selector to Login and PasswordHash. LoginCredential holds the credential.')]
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('SqlServerDsc.AnalyzerRules\Measure-CommandsNeededToLoadSMO', '', Justification = 'Get-TargetResource calls Connect-SQL before the login state is evaluated.')]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter()]
        [ValidateSet('Present', 'Absent')]
        [System.String]
        $Ensure = 'Present',

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [ValidateSet('WindowsUser',
            'WindowsGroup',
            'SqlLogin',
            'Certificate',
            'AsymmetricKey',
            'ExternalUser',
            'ExternalGroup'
        )]
        [System.String]
        $LoginType = 'WindowsUser',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ServerName = (Get-ComputerName),

        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter()]
        [System.Management.Automation.PSCredential]
        $LoginCredential,

        [Parameter()]
        [ValidateSet('Login', 'PasswordHash')]
        [System.String]
        $PasswordValidationMethod = 'Login',

        [Parameter()]
        [System.Boolean]
        $SuppressPasswordResetWarning = $false,

        [Parameter()]
        [System.Boolean]
        $LoginMustChangePassword,

        [Parameter()]
        [System.Boolean]
        $LoginPasswordExpirationEnabled,

        [Parameter()]
        [System.Boolean]
        $LoginPasswordPolicyEnforced,

        [Parameter()]
        [System.Boolean]
        $Disabled,

        [Parameter()]
        [System.String]
        $DefaultDatabase,

        [Parameter()]
        [System.String]
        $Language,

        [Parameter()]
        [ValidatePattern('^0x([0-9A-Fa-f]{2})+$')]
        [System.String]
        $Sid
    )

    Write-Verbose -Message (
        $script:localizedData.TestingConfiguration -f $Name, $ServerName, $InstanceName
    )

    # Assume the test will pass
    $testPassed = $true

    $getParams = @{
        Name         = $Name
        ServerName   = $ServerName
        InstanceName = $InstanceName
    }

    $loginInfo = Get-TargetResource @getParams

    if ( $Ensure -ne $loginInfo.Ensure )
    {
        Write-Verbose -Message (
            $script:localizedData.WrongEnsureState -f $Name, $loginInfo.Ensure, $Ensure
        )

        $testPassed = $false
    }

    if ( $Ensure -eq 'Present' -and $($loginInfo.Ensure) -eq 'Present' )
    {
        if ( $PSBoundParameters.ContainsKey('LoginType') -and $LoginType -ne $loginInfo.LoginType )
        {
            Write-Verbose -Message (
                $script:localizedData.WrongLoginType -f $Name, $loginInfo.LoginType, $LoginType
            )

            $testPassed = $false
        }

        if ( $PSBoundParameters.ContainsKey('Disabled') -and ($loginInfo.Disabled -ne $Disabled) )
        {
            if ($Disabled)
            {
                Write-Verbose -Message (
                    $script:localizedData.ExpectedDisabled -f $Name
                )
            }
            else
            {
                Write-Verbose -Message (
                    $script:localizedData.ExpectedEnabled -f $Name
                )
            }

            $testPassed = $false
        }

        if ( $PSBoundParameters.ContainsKey('DefaultDatabase') -and ($loginInfo.DefaultDatabase -ne $DefaultDatabase) )
        {
            Write-Verbose -Message (
                $script:localizedData.WrongDefaultDatabase -f $Name, $loginInfo.DefaultDatabase, $DefaultDatabase
            )

            $testPassed = $false
        }

        if ( $PSBoundParameters.ContainsKey('Language') -and ($loginInfo.Language -ne $Language) )
        {
            Write-Verbose -Message (
                $script:localizedData.WrongLanguage -f $Name, $loginInfo.Language, $Language
            )

            $testPassed = $false
        }

        if ( $LoginType -eq 'SqlLogin' )
        {
            if ( $PSBoundParameters.ContainsKey('LoginPasswordExpirationEnabled') -and $LoginPasswordExpirationEnabled -ne $loginInfo.LoginPasswordExpirationEnabled )
            {
                if ($LoginPasswordExpirationEnabled)
                {
                    Write-Verbose -Message (
                        $script:localizedData.ExpectedLoginPasswordExpirationEnabled -f $Name
                    )
                }
                else
                {
                    Write-Verbose -Message (
                        $script:localizedData.ExpectedLoginPasswordExpirationDisabled -f $Name
                    )
                }

                $testPassed = $false
            }

            if ( $PSBoundParameters.ContainsKey('LoginPasswordPolicyEnforced') -and $LoginPasswordPolicyEnforced -ne $loginInfo.LoginPasswordPolicyEnforced )
            {
                if ($LoginPasswordPolicyEnforced)
                {
                    Write-Verbose -Message (
                        $script:localizedData.ExpectedLoginPasswordPolicyEnforcedEnabled -f $Name
                    )
                }
                else
                {
                    Write-Verbose -Message (
                        $script:localizedData.ExpectedLoginPasswordPolicyEnforcedDisabled -f $Name
                    )
                }

                $testPassed = $false
            }

            # If testPassed is still true and a login credential was specified, test the password
            if ($testPassed -and $LoginCredential)
            {
                $validationParameters = @{
                    Name         = $Name
                    ServerName   = $ServerName
                    InstanceName = $InstanceName
                    Credential   = $LoginCredential
                    Method       = $PasswordValidationMethod
                    Disabled     = $Disabled
                    SuppressPasswordResetWarning = $SuppressPasswordResetWarning
                }

                try
                {
                    $testPassed = Test-SqlLoginCredential @validationParameters -ErrorAction 'Stop'
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }

                if ($testPassed -isnot [System.Boolean])
                {
                    New-InvalidOperationException -Message $script:localizedData.PasswordValidationError
                }
            }
        }
    }

    return $testPassed
}

<#
    .SYNOPSIS
        Gets the SQL Server error numbers from an error record.
    .DESCRIPTION
        Reads each inner exception. SqlException.Number represents only the
        first entry in Errors.
    .PARAMETER ErrorRecord
        Error from the connection or the query.
    .EXAMPLE
        Get-SqlErrorNumber -ErrorRecord $_
    .INPUTS
        None.
    .OUTPUTS
        `System.Int32[]` - One value for each different error number.
#>
function Get-SqlErrorNumber
{
    [CmdletBinding()]
    [OutputType([System.Int32[]])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ErrorRecord]
        $ErrorRecord
    )

    $numbers = [System.Collections.Generic.HashSet[int]]::new()
    $failure = $ErrorRecord.Exception

    while ($failure)
    {
        if ($null -ne $failure.Number)
        {
            $null = $numbers.Add($failure.Number)
        }

        foreach ($reportedError in $failure.Errors)
        {
            $null = $numbers.Add($reportedError.Number)
        }

        $failure = $failure.InnerException
    }

    return [System.Int32[]] @($numbers)
}

<#
    .SYNOPSIS
        Describes a failure without the driver message.
    .DESCRIPTION
        A driver message can contain names or values. This function returns
        only the exception type and the SQL Server error numbers.
    .PARAMETER ErrorRecord
        Error to describe.
    .EXAMPLE
        Get-SqlFailureSummary -ErrorRecord $_
    .INPUTS
        None.
    .OUTPUTS
        `System.String` - Exception type, followed by any error numbers.
#>
function Get-SqlFailureSummary
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ErrorRecord]
        $ErrorRecord
    )

    # PowerShell and SMO wrap the SqlException, and a timeout has its own inner exception.
    $failure = $ErrorRecord.Exception

    while ($null -eq $failure.Number -and $failure.InnerException)
    {
        $failure = $failure.InnerException
    }

    $summary = @($failure.GetType().Name)
    $summary += Get-SqlErrorNumber -ErrorRecord $ErrorRecord

    return $summary -join ' '
}

<#
    .SYNOPSIS
        Creates the error record for a password check that must stop.
    .DESCRIPTION
        Adds the error ID and the login name that identify the failed check.
    .PARAMETER Message
        Localized message.
    .PARAMETER ErrorId
        Unique ID of the error.
    .PARAMETER Name
        SQL login name.
    .PARAMETER ErrorRecord
        Error that caused the failure.
    .EXAMPLE
        Get-SqlLoginErrorRecord -Message $message -ErrorId 'TSLC0001' -Name $name
    .INPUTS
        None.
    .OUTPUTS
        `System.Management.Automation.ErrorRecord` - Record to stop the caller with.
#>
function Get-SqlLoginErrorRecord
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ErrorRecord])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Message,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ErrorId,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter()]
        [System.Management.Automation.ErrorRecord]
        $ErrorRecord
    )

    $exceptionParameters = @{
        Message = $Message
    }

    if ($ErrorRecord)
    {
        $exceptionParameters.ErrorRecord = $ErrorRecord
    }

    # The text includes the cause because DSC reports only the message.
    $invalidOperation = New-InvalidOperationException @exceptionParameters -PassThru
    $exceptionParameters.Message = $invalidOperation.ToString()

    $errorParameters = @{
        Exception     = New-Exception @exceptionParameters
        ErrorCategory = 'InvalidOperation'
        ErrorId       = $ErrorId
        TargetObject  = $Name
    }

    return New-ErrorRecord @errorParameters
}

<#
    .SYNOPSIS
        Compares a SQL login password on the target instance.
    .DESCRIPTION
        Uses the administrative connection. Only the comparison result and
        password state leave SQL Server. A missing result is indeterminate.
    .PARAMETER ServerObject
        Administrative SMO connection.
    .PARAMETER Name
        SQL login name.
    .PARAMETER Credential
        Desired password.
    .EXAMPLE
        Get-SqlLoginPasswordState -ServerObject $server -Name $name -Credential $credential
    .INPUTS
        None.
    .OUTPUTS
        `System.Int32` - Zero for mismatch, one for match, two for a required reset.
#>
function Get-SqlLoginPasswordState
{
    [CmdletBinding()]
    [OutputType([System.Int32])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Object]
        $ServerObject,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $Credential
    )

    $ErrorActionPreference = 'Stop'
    $command = $null
    $openedHere = $false
    $queryFailure = $null

    try
    {
        $connection = $ServerObject.ConnectionContext.SqlConnectionObject

        # Check the actual provider settings before binding the plaintext parameter.
        $settings = [System.Data.Common.DbConnectionStringBuilder]::new()
        $settings.set_ConnectionString($connection.ConnectionString)
    }
    catch
    {
        # Do not include driver messages in this error.
        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordHash_Unavailable -ErrorId 'GSLPS0001' -Name $Name
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    if ($settings['Encrypt'] -notin @('True', 'Yes', 'Mandatory', 'Strict'))
    {
        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordHash_Unavailable -ErrorId 'GSLPS0002' -Name $Name
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    try
    {
        $openedHere = $connection.State -eq 'Closed'
        $command = $connection.CreateCommand()

        if ($openedHere)
        {
            $connection.Open()
        }

        # Do not convert hidden metadata or truncated input to a mismatch.
        $command.CommandText = @'
SELECT CASE
    WHEN password_hash IS NULL OR DATALENGTH(@candidate) > 256 THEN NULL
    WHEN PWDCOMPARE(@candidate, password_hash) = 0 THEN 0
    WHEN PWDCOMPARE(@candidate, password_hash) = 1 THEN
        CASE WHEN LOGINPROPERTY(name, 'IsExpired') = 1 OR LOGINPROPERTY(name, 'IsMustChange') = 1 THEN 2
             WHEN LOGINPROPERTY(name, 'IsExpired') = 0 AND LOGINPROPERTY(name, 'IsMustChange') = 0 THEN 1 END
END
FROM sys.sql_logins WHERE name = @login;
'@
        $command.Parameters.Add('@login', [System.Data.SqlDbType]::NVarChar, -1).Value = $Name
        $command.Parameters.Add('@candidate', [System.Data.SqlDbType]::NVarChar, -1).Value = $Credential.GetNetworkCredential().Password
        $state = $command.ExecuteScalar()
    }
    catch
    {
        $queryFailure = $_
    }

    # Try each step even if an earlier one fails. Clear the plaintext parameter first.
    $cleanupFailures = @(
        if ($command)
        {
            try
            {
                $command.Parameters.Clear()
            }
            catch
            {
                Get-SqlFailureSummary -ErrorRecord $_
            }

            try
            {
                $command.Dispose()
            }
            catch
            {
                Get-SqlFailureSummary -ErrorRecord $_
            }

            if ($openedHere)
            {
                try
                {
                    $connection.Close()
                }
                catch
                {
                    Get-SqlFailureSummary -ErrorRecord $_
                }
            }
        }
    )

    # Do not include driver messages or parameter values in these errors.
    if ($cleanupFailures -and $queryFailure)
    {
        $queryFailureSummary = Get-SqlFailureSummary -ErrorRecord $queryFailure

        $errorRecord = Get-SqlLoginErrorRecord -Message ($script:localizedData.PasswordHash_QueryAndCleanupFailed -f $queryFailureSummary, ($cleanupFailures -join ', ')) -ErrorId 'GSLPS0003' -Name $Name
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    if ($cleanupFailures)
    {
        $errorRecord = Get-SqlLoginErrorRecord -Message ($script:localizedData.PasswordHash_CleanupFailed -f ($cleanupFailures -join ', ')) -ErrorId 'GSLPS0004' -Name $Name
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    if ($queryFailure)
    {
        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordHash_Unavailable -ErrorId 'GSLPS0005' -Name $Name
        $PSCmdlet.ThrowTerminatingError($errorRecord)
    }

    return $state
}

<#
    .SYNOPSIS
        Checks the password of an existing SQL login.
    .DESCRIPTION
        Returns false only for password drift or a required reset.
        Stops on an indeterminate result before Set changes the login.
    .PARAMETER Name
        SQL login name.
    .PARAMETER ServerName
        Target host.
    .PARAMETER InstanceName
        Target SQL Server instance.
    .PARAMETER Credential
        Desired password.
    .PARAMETER Method
        Login or PasswordHash.
    .PARAMETER Disabled
        Desired disabled state.
    .PARAMETER SuppressPasswordResetWarning
        Silence the warning if the administrative account cannot confirm CONNECT SQL or endpoint access.
    .PARAMETER ServerObject
        Administrative SMO connection from Set.
    .EXAMPLE
        Test-SqlLoginCredential -Name $name -ServerName $server -InstanceName $instance -Credential $credential -Method Login
    .INPUTS
        None.
    .OUTPUTS
        `System.Boolean` - True if no password change is needed.
#>
function Test-SqlLoginCredential
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ServerName,

        [Parameter(Mandatory = $true)]
        [System.String]
        $InstanceName,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSCredential]
        $Credential,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Login', 'PasswordHash')]
        [System.String]
        $Method,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Disabled,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $SuppressPasswordResetWarning,

        [Parameter()]
        [System.Object]
        $ServerObject
    )

    $ErrorActionPreference = 'Stop'
    $target = @{
        ServerName   = $ServerName
        InstanceName = $InstanceName
        ErrorAction  = 'Stop'
    }

    if ($Method -eq 'PasswordHash')
    {
        try
        {
            if (-not $ServerObject)
            {
                $ServerObject = Connect-SQL @target -Encrypt
            }
        }
        catch
        {
            # Do not include driver diagnostics or parameter values.
            $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordHash_Unavailable -ErrorId 'TSLC0001' -Name $Name
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        # This function removes the driver messages from its own errors.
        $state = Get-SqlLoginPasswordState -ServerObject $ServerObject -Name $Name -Credential $Credential -ErrorAction 'Stop'

        if ($state -isnot [int] -or $state -notin @(0, 1, 2))
        {
            $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordHash_Unavailable -ErrorId 'TSLC0002' -Name $Name
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        if ($state -eq 2 -and $Disabled.IsPresent)
        {
            $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0003' -Name $Name
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }

        return $state -eq 1
    }

    $parameters = $target.Clone()
    $parameters.SetupCredential = [PSCredential]::new($Name, $Credential.Password)
    $parameters.LoginType = 'SqlLogin'
    # The connection pool can repeat an earlier failure after its cause is corrected.
    $parameters.NonPooled = $true
    $closeServerObject = $false
    $errorRecord = $null

    foreach ($database in @('Default', 'master'))
    {
        if ($database -eq 'master')
        {
            $parameters.DatabaseName = 'master'
        }

        try
        {
            $null = Connect-SQL @parameters
            return $true
        }
        catch
        {
            $errorNumbers = @(Get-SqlErrorNumber -ErrorRecord $_)
            $numbers = [System.Collections.Generic.HashSet[int]]::new([System.Int32[]] $errorNumbers)

            # Only database errors, possibly accompanied by 18456, justify a retry.
            $databaseErrors = [System.Int32[]] @(976, 4060, 4064)

            if ($database -eq 'Default' -and $numbers.Overlaps($databaseErrors) -and
                $numbers.IsSubsetOf([System.Int32[]] ($databaseErrors + 18456)))
            {
                continue
            }

            if ($numbers.Count -ne 1)
            {
                $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0004' -Name $Name -ErrorRecord $_
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }

            if ($numbers.Contains(18470))
            {
                Write-Verbose -Message ($script:localizedData.PasswordValidButLoginDisabled -f $Name)
                return $true
            }

            if ($numbers.Contains(18487) -or $numbers.Contains(18488))
            {
                if (-not $Disabled.IsPresent)
                {
                    return $false
                }

                $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0005' -Name $Name -ErrorRecord $_
                $PSCmdlet.ThrowTerminatingError($errorRecord)
            }

            if ($database -eq 'Default' -and $numbers.Contains(18456))
            {
                if (-not $ServerObject)
                {
                    try
                    {
                        <#
                            The access check impersonates the login, which must be able
                            to use the current database. Every login can use master by
                            default. EXECUTE AS and REVERT must run in the same session,
                            which the connection pool does not guarantee.
                        #>
                        $ServerObject = Connect-SQL @target -DatabaseName 'master' -NonPooled
                        $closeServerObject = $true
                    }
                    catch
                    {
                        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0006' -Name $Name -ErrorRecord $_
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }
                }

                <#
                    LoginMode is the configured mode, which can differ from the
                    running mode until SQL Server restarts.
                #>
                try
                {
                    $login = $ServerObject.Logins[$Name]
                    $isLocked = $login.IsLocked
                    $databaseUnavailable = $false

                    if ($login.DefaultDatabase)
                    {
                        $defaultDatabase = $ServerObject.Databases[$login.DefaultDatabase]
                        $databaseUnavailable = $defaultDatabase -and $defaultDatabase.Status -ne 'Normal'
                    }

                    $windowsOnly = $ServerObject.ConnectionContext.ExecuteScalar("SELECT CONVERT(int, SERVERPROPERTY('IsIntegratedSecurityOnly'));")
                }
                catch
                {
                    $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0007' -Name $Name -ErrorRecord $_
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                if (-not $login -or $windowsOnly -ne 0 -or $isLocked)
                {
                    $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0008' -Name $Name
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                if ($databaseUnavailable)
                {
                    $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0009' -Name $Name
                    $PSCmdlet.ThrowTerminatingError($errorRecord)
                }

                # Disabled logins return 18470 for a correct password, even with a deny.
                if (-not $login.IsDisabled)
                {
                    # HasAccess does not account for inherited grants or denies.
                    $loginLiteral = $login.Name.Replace("'", "''")

                    <#
                        EXECUTE AS returns error 15406 if the account cannot
                        impersonate the login. Only this error leaves the access
                        unknown. Any other error stops the check.

                        The sign-in also needs CONNECT on the endpoint. This
                        connection uses the same server name as the sign-in, so it
                        uses the same endpoint. An account can always see its own
                        session, but it can be denied the view of the endpoint.

                        Result: -1 is unknown, 0 is no CONNECT SQL, 1 is access,
                        2 is no CONNECT on the endpoint and 3 is an endpoint that
                        the account cannot see.
                    #>
                    $permissionQuery = @"
DECLARE @access int = -1, @impersonating bit = 0, @endpoint nvarchar(258);
SELECT @endpoint = QUOTENAME(e.name)
FROM sys.dm_exec_sessions AS s
INNER JOIN sys.endpoints AS e ON e.endpoint_id = s.endpoint_id
WHERE s.session_id = @@SPID;
BEGIN TRY
    EXECUTE AS LOGIN = N'$loginLiteral';
    SET @impersonating = 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 15406 THROW;
END CATCH;
IF @impersonating = 1
BEGIN
    SET @access = HAS_PERMS_BY_NAME(NULL, NULL, 'CONNECT SQL');
    IF @access = 1
        SET @access = CASE
            WHEN @endpoint IS NULL THEN 3
            ELSE CASE HAS_PERMS_BY_NAME(@endpoint, 'ENDPOINT', 'CONNECT') WHEN 1 THEN 1 WHEN 0 THEN 2 END
        END;
    REVERT;
END;
SELECT @access;
"@

                    try
                    {
                        $access = $ServerObject.ConnectionContext.ExecuteScalar($permissionQuery)

                        if ($access -eq -1 -and $login.DenyWindowsLogin)
                        {
                            $roles = @($login.ListMembers())

                            if ($roles -notcontains 'sysadmin')
                            {
                                $access = 0
                            }
                        }
                    }
                    catch
                    {
                        $checkFailure = Get-SqlFailureSummary -ErrorRecord $_

                        # A timeout can leave this connection in the context of the login.
                        try
                        {
                            $null = $ServerObject.ConnectionContext.ExecuteNonQuery('REVERT;')
                        }
                        catch
                        {
                            $revertFailure = Get-SqlFailureSummary -ErrorRecord $_

                            $errorRecord = Get-SqlLoginErrorRecord -Message ($script:localizedData.ConnectSql_CheckAndRevertFailed -f $checkFailure, $revertFailure) -ErrorId 'TSLC0010' -Name $Name
                            $PSCmdlet.ThrowTerminatingError($errorRecord)
                        }

                        $errorRecord = Get-SqlLoginErrorRecord -Message ($script:localizedData.ConnectSql_CheckFailed -f $checkFailure) -ErrorId 'TSLC0011' -Name $Name
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

                    # HAS_PERMS_BY_NAME returns NULL if it fails.
                    if ($access -notin @(-1, 0, 1, 2, 3))
                    {
                        $errorRecord = Get-SqlLoginErrorRecord -Message ($script:localizedData.ConnectSql_CheckFailed -f 'HAS_PERMS_BY_NAME') -ErrorId 'TSLC0012' -Name $Name
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

                    if ($access -eq 0)
                    {
                        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.ConnectSql_Denied -ErrorId 'TSLC0013' -Name $Name
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

                    if ($access -eq 2)
                    {
                        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.ConnectEndpoint_Denied -ErrorId 'TSLC0014' -Name $Name
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

                    if ($access -eq 3)
                    {
                        $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.ConnectEndpoint_NotVisible -ErrorId 'TSLC0015' -Name $Name
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

                    if ($access -ne 1 -and -not $SuppressPasswordResetWarning.IsPresent)
                    {
                        Write-Warning -Message $script:localizedData.ConnectSql_Unknown
                    }
                }

                Write-Verbose -Message ($script:localizedData.PasswordValidationFailed -f $Name)
                return $false
            }

            $errorRecord = Get-SqlLoginErrorRecord -Message $script:localizedData.PasswordValidationError -ErrorId 'TSLC0016' -Name $Name -ErrorRecord $_
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }
        finally
        {
            if ($closeServerObject)
            {
                try
                {
                    $ServerObject.ConnectionContext.Disconnect()
                }
                catch
                {
                    $disconnectSummary = Get-SqlFailureSummary -ErrorRecord $_
                    $disconnectMessage = $script:localizedData.ConnectSql_DisconnectFailed -f $disconnectSummary

                    if (-not $errorRecord)
                    {
                        $errorRecord = Get-SqlLoginErrorRecord -Message $disconnectMessage -ErrorId 'TSLC0017' -Name $Name
                        $PSCmdlet.ThrowTerminatingError($errorRecord)
                    }

                    # The check already failed. Keep that error and add this one to it.
                    $errorRecord.ErrorDetails = [System.Management.Automation.ErrorDetails]::new("$($errorRecord.Exception.Message) $disconnectMessage")
                }
            }
        }
    }
}

<#
    .SYNOPSIS
        Alters a login.

    .PARAMETER Login
        The Login object to alter.

    .NOTES
        This function allows us to more easily write mocks.
#>
function Update-SQLServerLogin
{
    param
    (
        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Login]
        $Login
    )

    try
    {
        $originalErrorActionPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Stop'

        $Login.Alter()
    }
    catch
    {
        $errorMessage = $script:localizedData.AlterLoginFailed -f $Login.Name
        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }
    finally
    {
        $ErrorActionPreference = $originalErrorActionPreference
    }
}

<#
    .SYNOPSIS
        Creates a login.

    .PARAMETER Login
        The Login object to create.

    .PARAMETER LoginCreateOptions
        The LoginCreateOptions object to use when creating a SQL login.

    .PARAMETER SecureString
        The SecureString object that contains the password for a SQL login.

    .EXAMPLE
        CreateLogin -Login $login -LoginCreateOptions $LoginCreateOptions -SecureString $LoginCredential.Password -ErrorAction 'Stop'

    .EXAMPLE
        CreateLogin -Login $login

    .NOTES
        This function allows us to more easily write mocks.
#>
function New-SQLServerLogin
{
    [CmdletBinding(DefaultParameterSetName = 'WindowsLogin')]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'WindowsLogin')]
        [Parameter(Mandatory = $true, ParameterSetName = 'SqlLogin')]
        [Microsoft.SqlServer.Management.Smo.Login]
        $Login,

        [Parameter(Mandatory = $true, ParameterSetName = 'SqlLogin')]
        [Microsoft.SqlServer.Management.Smo.LoginCreateOptions]
        $LoginCreateOptions,

        [Parameter(Mandatory = $true, ParameterSetName = 'SqlLogin')]
        [System.Security.SecureString]
        $SecureString
    )

    switch ( $PSCmdlet.ParameterSetName )
    {
        'SqlLogin'
        {
            try
            {
                $originalErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Stop'

                $login.Create($SecureString, $LoginCreateOptions)
            }
            catch [Microsoft.SqlServer.Management.Smo.FailedOperationException]
            {
                if ( $_.Exception.InnerException.InnerException.InnerException -match 'Password validation failed' )
                {
                    $errorMessage = $script:localizedData.CreateLoginFailedOnPassword -f $Login.Name
                    New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
                }
                else
                {
                    $errorMessage = $script:localizedData.CreateLoginFailed -f $Login.Name
                    New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
                }
            }
            catch
            {
                $errorMessage = $script:localizedData.CreateLoginFailed -f $Login.Name
                New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
            }
            finally
            {
                $ErrorActionPreference = $originalErrorActionPreference
            }
        }

        'WindowsLogin'
        {
            try
            {
                $originalErrorActionPreference = $ErrorActionPreference
                $ErrorActionPreference = 'Stop'

                $login.Create()
            }
            catch
            {
                $errorMessage = $script:localizedData.CreateLoginFailed -f $Login.Name
                New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
            }
            finally
            {
                $ErrorActionPreference = $originalErrorActionPreference
            }
        }
    }
}

<#
    .SYNOPSIS
        Drops a login.

    .PARAMETER Login
        The Login object to drop.

    .NOTES
        This function allows us to more easily write mocks.
#>
function Remove-SQLServerLogin
{
    param
    (
        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Login]
        $Login
    )

    try
    {
        $originalErrorActionPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Stop'

        $Login.Drop()
    }
    catch
    {
        $errorMessage = $script:localizedData.DropLoginFailed -f $Login.Name
        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }
    finally
    {
        $ErrorActionPreference = $originalErrorActionPreference
    }
}

<#
    .SYNOPSIS
        Changes the password of a SQL Login.

    .PARAMETER Login
        The Login object to change the password on.

    .PARAMETER SecureString
        The SecureString object that contains the password for a SQL login.

    .NOTES
        This function allows us to more easily write mocks.
#>
function Set-SQLServerLoginPassword
{
    param
    (
        [Parameter(Mandatory = $true)]
        [Microsoft.SqlServer.Management.Smo.Login]
        $Login,

        [Parameter(Mandatory = $true)]
        [System.Security.SecureString]
        $SecureString
    )

    try
    {
        $originalErrorActionPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Stop'

        $Login.ChangePassword($SecureString)
    }
    catch [Microsoft.SqlServer.Management.Smo.FailedOperationException]
    {
        if ( $_.Exception.InnerException.InnerException.InnerException -match 'Password validation failed' )
        {
            $errorMessage = $script:localizedData.SetPasswordValidationFailed -f $Login.Name
            New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
        }
        else
        {
            $errorMessage = $script:localizedData.SetPasswordFailed -f $Login.Name
            New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
        }
    }
    catch
    {
        $errorMessage = $script:localizedData.SetPasswordFailed -f $Login.Name
        New-InvalidOperationException -Message $errorMessage -ErrorRecord $_
    }
    finally
    {
        $ErrorActionPreference = $originalErrorActionPreference
    }
}
