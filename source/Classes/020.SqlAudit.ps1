<#
    .SYNOPSIS
        _SqlAudit_ creates, updates, or removes a _SQL Server_ audit.

    .DESCRIPTION
        Use _SqlAudit_ to create, change, or remove a server audit. You can
        select where _SQL Server_ writes audit events and what happens if
        it cannot write an event.

        ## Requirements

        - The target node must run _Windows Server_ 2012 or later.
        - The target instance must run _SQL Server Database Engine_ 2012 or later.
        - The target node must have the _SqlServer_ or _SQLPS_ PowerShell module
          installed.

        ### SQL permissions

        For each consistency check, the account that connects to _SQL Server_
        must be able to read the audit settings. To create, change, or remove
        an audit, this account needs `ALTER ANY SERVER AUDIT` on the instance.
        This permission also lets the account read the audit settings.

        By default, _SqlAudit_ connects as the account that runs the resource.
        To run the entire resource as a different user, set **PsDscRunAsCredential**.
        If only the SQL connection needs a different account, set **Credential**
        instead.

        **Credential** requires a Windows account. Use `user@domain.local` for
        a domain account or `user` for a local account. You cannot use a SQL
        login or a group managed service account for impersonation. For more
        information, see
        [Credential overview](https://github.com/dsccommunity/SqlServerDsc/wiki/Credential-overview).

        ## Choose an audit destination

        When you create an audit, specify either **Path** or **LogType**.
        You cannot use both parameters together.

        ### Write events to files

        Set **Path** to the directory for the audit files. Create the directory
        before you apply the configuration. The account that runs the resource
        must have access to this directory from the target node. The _SQL Server_
        service account must have permission to write to the directory on the
        database server.

        ### Write events to a Windows event log

        Set **LogType** to `ApplicationLog` or `SecurityLog`. Omit all file
        settings.

        For `SecurityLog`, configure the Windows audit policy before you run
        DSC. Give the _SQL Server_ service account permission to write to the
        Security log. See [Write SQL Server Audit events to the Security log](https://learn.microsoft.com/en-us/sql/relational-databases/security/auditing/write-sql-server-audit-events-to-the-security-log).

        ## Start recording events

        To enable a new audit, set **Enabled** to `$true`. If you omit this
        parameter, the new audit starts disabled.

        An audit specification selects the actions to record. Create a server
        or database audit specification separately. Associate the specification
        with the audit. Then enable the specification. To record only some of
        these events, use **AuditFilter**.

        ## Manage audit files

        To limit the size of each file, specify **MaximumFileSize** and
        **MaximumFileSizeUnit** together. To limit the number of files, choose
        one of the following options.

        - Use **MaximumRolloverFiles** to specify how many old files to keep.
          If a new file would exceed this limit, _SQL Server_ deletes the
          oldest file.
        - To keep all files, set **MaximumFiles**. Move older files to an
          archive before you reach the limit. If _SQL Server_ cannot create
          the next file, audited operations can fail.

        ## Change the destination of an existing audit

        To switch between files and a Windows event log, _SqlAudit_ must
        remove the audit and create it again. If you get error `SA0008`,
        check the destination in your configuration. Set **Force** to `$true`
        only if you intend to replace the audit.

        After the change, check whether the new audit is enabled. If an audit
        specification no longer refers to the audit, associate it with the
        new audit.

        ## Known issues

        If you use **PsDscRunAsCredential**, **Reasons** returns empty values
        for **Code** and **Phrase**. To see why the audit differs from your
        configuration, omit **PsDscRunAsCredential**. If the SQL connection
        needs a different account, use **Credential**.

        [View all open issues for SqlAudit](https://github.com/dsccommunity/SqlServerDsc/issues?q=is%3Aissue+is%3Aopen+in%3Atitle+SqlAudit).

    .PARAMETER Name
        For each operation, specify the name of the server audit on the
        target instance.

    .PARAMETER LogType
        If you create an audit without **Path**, you must select a Windows
        event log. Set **LogType** to `ApplicationLog` or `SecurityLog`.
        When you select an event log, omit **Path**,
        **MaximumFiles**, **MaximumFileSize**, **MaximumFileSizeUnit**,
        **MaximumRolloverFiles**, and **ReserveDiskSpace**. To replace a file
        audit with an event log audit, set **Force** to `$true`.

    .PARAMETER Path
        If you create an audit without **LogType**, use **Path** to specify
        the directory for the audit files. You cannot use **Path** and
        **LogType** together. Before you apply the configuration, create
        the directory. Give the _SQL Server_ service account permission to
        write to it. To replace an event log audit with a file audit, set
        **Force** to `$true`.

    .PARAMETER AuditFilter
        Use a predicate expression to select which events the audit records.
        If you omit **AuditFilter** when you create an audit, the audit records
        all events that its audit specifications select. For the syntax, see
        [CREATE SERVER AUDIT](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-server-audit-transact-sql).

    .PARAMETER MaximumFiles
        Use **MaximumFiles** to limit the number of audit files and keep
        the existing files. If _SQL Server_ needs another file after it reaches
        this limit, audited operations can fail. For a new audit, specify
        the directory in **Path**. You cannot use **MaximumFiles** with
        **MaximumRolloverFiles** or **LogType**.

    .PARAMETER MaximumFileSize
        To limit the size of each audit file, specify **MaximumFileSize** and
        **MaximumFileSizeUnit** together. For a new audit, specify **Path** and
        use a size from `2` to `2147483647`. If you omit both size parameters,
        the new audit has no file size limit. To remove an existing limit, set
        **MaximumFileSize** to `0` and specify **MaximumFileSizeUnit**. You
        cannot use **MaximumFileSize** with **LogType**.

    .PARAMETER MaximumFileSizeUnit
        Set **MaximumFileSizeUnit** to `Megabyte`, `Gigabyte`, or `Terabyte`.
        You must specify **MaximumFileSizeUnit** and **MaximumFileSize** together.
        For a new file audit, also specify **Path**. You cannot use
        **MaximumFileSizeUnit** with **LogType**.

    .PARAMETER MaximumRolloverFiles
        Specify how many old audit files to keep in addition to the current
        file. Use a value from `0` to `2147483647`. If a new file would exceed
        this limit, _SQL Server_ deletes the oldest file. For a new audit,
        specify **Path** to select the directory. You cannot use
        **MaximumRolloverFiles** with **MaximumFiles**, **ReserveDiskSpace**,
        or **LogType**.

    .PARAMETER OnFailure
        Select what happens if _SQL Server_ cannot write an audit event.
        By default, `Continue` lets the operation proceed without a record of
        the event. Use `FailOperation` to prevent the audited operation.
        Use `Shutdown` to stop the _SQL Server_ instance. If you select
        `Shutdown`, the account that connects to _SQL Server_ also needs
        the `SHUTDOWN` permission on the instance.

    .PARAMETER QueueDelay
        Specify how long _SQL Server_ can wait before it processes audit events.
        Use a value from `1000` to `2147483647` milliseconds. A new audit uses
        `1000` milliseconds by default. For an existing audit, you can also
        set **QueueDelay** to `0` for synchronous delivery.

    .PARAMETER AuditGuid
        If a database audit specification must work across replicas, use the
        same audit GUID on each replica. Specify the GUID when you create the
        audit. You cannot change the GUID of an existing audit in place.

    .PARAMETER ReserveDiskSpace
        To reserve space for each audit file in advance, set **ReserveDiskSpace**
        to `$true`. If you specify **ReserveDiskSpace**, you must also specify
        **MaximumFiles**. This rule also applies if you explicitly set
        **ReserveDiskSpace** to its default value of `$false`. For a new audit,
        also specify **Path**, **MaximumFileSize**, and **MaximumFileSizeUnit**.
        You cannot use **ReserveDiskSpace** with **LogType** or
        **MaximumRolloverFiles**.

    .PARAMETER Enabled
        Set **Enabled** to `$true` to enable the audit or to `$false` to disable
        it. If you omit this parameter, a new or replacement audit starts
        disabled. An existing audit keeps its current state.

    .PARAMETER Ensure
        By default, **Ensure** has the value `Present`. With this value,
        _SqlAudit_ creates or updates the audit. To create an audit,
        specify either **Path** or **LogType**.
        To remove the audit, set **Ensure** to `Absent`.

    .PARAMETER Force
        By default, _SqlAudit_ prevents a change between a file destination
        (**Path**) and a Windows event log (**LogType**). To allow this change,
        set **Force** to `$true`. _SqlAudit_ then removes the existing audit
        and creates a new audit with the selected destination.

    .EXAMPLE
        Invoke-DscResource -ModuleName SqlServerDsc -Name SqlAudit -Method Get -Property @{
            ServerName           = 'localhost'
            InstanceName         = 'SQL2017'
            Credential           = (Get-Credential -UserName 'myuser@company.local' -Message 'Password:')
            Name                 = 'Log1'
        }

        Get the current settings for the audit named `Log1` on the local
        `SQL2017` instance using a Windows credential.
#>
[DscResource(RunAsCredential = 'Optional')]
class SqlAudit : SqlResourceBase
{
    [DscProperty(Key)]
    [System.String]
    $Name

    [DscProperty()]
    [ValidateSet('SecurityLog', 'ApplicationLog')]
    [System.String]
    $LogType

    # The Path is evaluated if exist in AssertProperties().
    [DscProperty()]
    [System.String]
    $Path

    [DscProperty()]
    [System.String]
    $AuditFilter

    [DscProperty()]
    [Nullable[System.UInt32]]
    $MaximumFiles

    [DscProperty()]
    # There is an extra evaluation in AssertProperties() for this range.
    [ValidateRange(0, 2147483647)]
    [Nullable[System.UInt32]]
    $MaximumFileSize

    [DscProperty()]
    [ValidateSet('Megabyte', 'Gigabyte', 'Terabyte')]
    [System.String]
    $MaximumFileSizeUnit

    [DscProperty()]
    [ValidateRange(0, 2147483647)]
    [Nullable[System.UInt32]]
    $MaximumRolloverFiles

    [DscProperty()]
    [ValidateSet('Continue', 'FailOperation', 'Shutdown')]
    [System.String]
    $OnFailure

    [DscProperty()]
    # There is an extra evaluation in AssertProperties() for this range.
    [ValidateRange(0, 2147483647)]
    [Nullable[System.UInt32]]
    $QueueDelay

    [DscProperty()]
    [ValidatePattern('^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')]
    [System.String]
    $AuditGuid

    [DscProperty()]
    [Nullable[System.Boolean]]
    $ReserveDiskSpace

    [DscProperty()]
    [Nullable[System.Boolean]]
    $Enabled

    [DscProperty()]
    [Ensure]
    $Ensure = [Ensure]::Present

    [DscProperty()]
    [Nullable[System.Boolean]]
    $Force

    SqlAudit () : base ()
    {
        # Append to the properties set in SqlResourceBase that will not be enforced.
        $this.ExcludeDscProperties += @(
            'Name'
            'Force'
        )
    }

    [SqlAudit] Get()
    {
        # Call the base method to return the properties.
        return ([ResourceBase] $this).Get()
    }

    [System.Boolean] Test()
    {
        # Call the base method to test all of the properties that should be enforced.
        return ([ResourceBase] $this).Test()
    }

    [void] Set()
    {
        # Call the base method to enforce the properties.
        ([ResourceBase] $this).Set()
    }

    hidden [void] NormalizeProperties([System.Collections.Hashtable] $properties)
    {
        if ($properties.Ensure -eq [Ensure]::Absent)
        {
            # ResourceBase caches the keys separately. Only absence needs enforcing.
            $properties.Clear()
            $properties.Ensure = [Ensure]::Absent
        }
    }

    <#
        Base method Get() call this method to get the current state as a hashtable.
        The parameter properties will contain the key properties.
    #>
    hidden [System.Collections.Hashtable] GetCurrentState([System.Collections.Hashtable] $properties)
    {
        $evaluationMessage = $this.localizedData.EvaluateServerAudit -f $properties.Name, $properties.InstanceName
        Write-Verbose -Message $evaluationMessage

        $currentStateCredential = $null

        if ($this.Credential)
        {
            <#
                This does not work, even if username is set, the method Get() will
                return an empty PSCredential-object. Kept it here so it at least
                return a Credential object.
            #>
            $currentStateCredential = [PSCredential]::new(
                $this.Credential.UserName,
                [SecureString]::new()
            )
        }

        <#
            Only set key property Name if the audit exist. Base class will set it
            and handle Ensure.
        #>
        $currentState = @{
            Credential   = $currentStateCredential
            InstanceName = $properties.InstanceName
            ServerName   = $this.ServerName
            Force        = $this.Force
        }

        $serverObject = $this.GetServerObject()

        $auditObject = $null

        try
        {
            $auditObject = $serverObject |
                Get-SqlDscAudit -Name $properties.Name -ErrorAction 'Stop'
        }
        catch
        {
            # Only GSDA0001 confirms that the audit is missing. In that case,
            # leave Name unset so the base class reports Absent. Stop on any
            # other error because the audit's state is unknown.
            if ($_.FullyQualifiedErrorId -ne 'GSDA0001,Get-SqlDscAudit')
            {
                New-InvalidOperationException -Message $evaluationMessage -ErrorRecord $_
            }
        }

        if ($auditObject)
        {
            $currentState.Name = $properties.Name

            if ($auditObject.DestinationType -in @('ApplicationLog', 'SecurityLog'))
            {
                $currentState.LogType = $auditObject.DestinationType.ToString()
            }

            if ($auditObject.FilePath)
            {
                # Remove trailing slash or backslash.
                $currentState.Path = $auditObject.FilePath -replace '[\\|/]*$'
            }

            $currentState.AuditFilter = $auditObject.Filter
            $currentState.MaximumFiles = [System.UInt32] $auditObject.MaximumFiles
            $currentState.MaximumFileSize = [System.UInt32] $auditObject.MaximumFileSize

            # The value of MaximumFileSizeUnit can be zero, so have to check against $null
            if ($null -ne $auditObject.MaximumFileSizeUnit)
            {
                $convertedMaximumFileSizeUnit = (
                    @{
                        0 = 'Megabyte'
                        1 = 'Gigabyte'
                        2 = 'Terabyte'
                    }
                ).($auditObject.MaximumFileSizeUnit.value__)

                $currentState.MaximumFileSizeUnit = $convertedMaximumFileSizeUnit
            }

            $currentState.MaximumRolloverFiles = [System.UInt32] $auditObject.MaximumRolloverFiles
            $currentState.OnFailure = $auditObject.OnFailure
            $currentState.QueueDelay = [System.UInt32] $auditObject.QueueDelay
            $currentState.AuditGuid = $auditObject.Guid
            $currentState.ReserveDiskSpace = $auditObject.ReserveDiskSpace
            $currentState.Enabled = $auditObject.Enabled
        }

        return $currentState
    }

    <#
        Base method Set() call this method with the properties that should be
        enforced are not in desired state. It is not called if all properties
        are in desired state. The variable $properties contain the properties
        that are not in desired state.
    #>
    hidden [void] Modify([System.Collections.Hashtable] $properties)
    {
        $serverObject = $this.GetServerObject()
        $auditObject = $null

        if ($properties.Keys -contains 'Ensure')
        {
            # Evaluate the desired state for property Ensure.
            switch ($properties.Ensure)
            {
                'Present'
                {
                    # Create the audit since it was missing. Always created disabled.
                    $auditObject = $this.CreateAudit()
                }

                'Absent'
                {
                    # Remove the audit since it was present
                    try
                    {
                        $serverObject | Remove-SqlDscAudit -Name $this.Name -Force -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $message = $script:localizedData.Audit_Remove_ShouldProcessVerboseDescription -f $this.Name, $this.InstanceName
                        New-InvalidOperationException -Message $message -ErrorRecord $_
                    }
                }
            }
        }
        else
        {
            <#
                Update any properties not in desired state if the audit should be present.
                At this point it is assumed the audit exist since Ensure property was
                in desired state.

                If the desired state happens to be Absent then ignore any properties not
                in desired state (user have in that case wrongly added properties to an
                "absent configuration").
            #>
            if ($this.Ensure -eq [Ensure]::Present)
            {
                try
                {
                    $auditObject = $serverObject |
                        Get-SqlDscAudit -Name $this.Name -ErrorAction 'Stop'
                }
                catch
                {
                    $message = $this.localizedData.EvaluateServerAudit -f $this.Name, $this.InstanceName
                    New-InvalidOperationException -Message $message -ErrorRecord $_
                }

                if ($auditObject)
                {
                    $auditIsWrongType = (
                        # If $auditObject.DestinationType is not null.
                        $null -ne $auditObject.DestinationType -and (
                            # Path is not in desired state but the audit is not of type File.
                            $properties.ContainsKey('Path') -and $auditObject.DestinationType -ne 'File'
                        ) -or (
                            # LogType is not in desired state but the audit is of type File.
                            $properties.ContainsKey('LogType') -and $auditObject.DestinationType -eq 'File'
                        )
                    )

                    # Does the audit need to be re-created?
                    if ($auditIsWrongType)
                    {
                        if ($this.Force -eq $true)
                        {
                            try
                            {
                                $auditObject | Remove-SqlDscAudit -Force -ErrorAction 'Stop'
                            }
                            catch
                            {
                                $message = $script:localizedData.Audit_Remove_ShouldProcessVerboseDescription -f $this.Name, $this.InstanceName
                                New-InvalidOperationException -Message $message -ErrorRecord $_
                            }

                            $auditObject = $this.CreateAudit()
                        }
                        else
                        {
                            New-InvalidOperationException -Message $this.localizedData.AuditIsWrongType
                        }
                    }
                    else
                    {
                        <#
                            Should evaluate DestinationType so that is does not try to set a
                            File audit property when audit type is of a Log-type.
                        #>
                        if ($null -ne $auditObject.DestinationType -and $auditObject.DestinationType -ne 'File')
                        {
                            # Look for file audit properties not in desired state
                            $fileAuditProperty = $properties.Keys.Where({
                                    $_ -in @(
                                        'Path'
                                        'MaximumFiles'
                                        'MaximumFileSize'
                                        'MaximumFileSizeUnit'
                                        'MaximumRolloverFiles'
                                        'ReserveDiskSpace'
                                    )
                                })

                            # If a property was found, throw an exception.
                            if ($fileAuditProperty.Count -gt 0)
                            {
                                New-InvalidOperationException -Message ($this.localizedData.AuditOfWrongTypeForUseWithProperty -f $auditObject.DestinationType)
                            }
                        }

                        try
                        {
                            # LogType is set at creation. Enabled is applied after the update.
                            $assignedOptionalDscProperties = $this | Get-DscProperty -HasValue -Attribute 'Optional' -ExcludeName @(
                                'ServerName'
                                'Ensure'
                                'Force'
                                'Credential'
                                'Enabled'
                                'LogType'
                            ) -ErrorAction 'Stop'

                            if ($assignedOptionalDscProperties.Count -gt 0)
                            {
                                $auditObject | Set-SqlDscAudit @assignedOptionalDscProperties -Force -ErrorAction 'Stop'
                            }
                        }
                        catch
                        {
                            $message = $script:localizedData.Audit_Update_ShouldProcessVerboseDescription -f $this.Name, $this.InstanceName
                            New-InvalidOperationException -Message $message -ErrorRecord $_
                        }
                    }
                }
            }
        }

        <#
            If there is an audit object either from a newly created or fetched from
            current state, and if the desired state is Present, evaluate if the
            audit should be enable or disable.
        #>
        if ($auditObject -and $this.Ensure -eq [Ensure]::Present -and $properties.Keys -contains 'Enabled')
        {
            switch ($properties.Enabled)
            {
                $true
                {
                    try
                    {
                        $serverObject | Enable-SqlDscAudit -Name $this.Name -Force -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $message = $script:localizedData.Audit_Enable_ShouldProcessVerboseDescription -f $this.Name, $this.InstanceName
                        New-InvalidOperationException -Message $message -ErrorRecord $_
                    }
                }

                $false
                {
                    try
                    {
                        $serverObject | Disable-SqlDscAudit -Name $this.Name -Force -ErrorAction 'Stop'
                    }
                    catch
                    {
                        $message = $script:localizedData.Audit_Disable_ShouldProcessVerboseDescription -f $this.Name, $this.InstanceName
                        New-InvalidOperationException -Message $message -ErrorRecord $_
                    }
                }
            }
        }
    }

    <#
        Base method Assert() call this method with the properties that was assigned
        a value.
    #>
    hidden [void] AssertProperties([System.Collections.Hashtable] $properties)
    {
        # The properties MaximumFiles and MaximumRolloverFiles are mutually exclusive.
        $assertBoundParameterParameters = @{
            BoundParameterList     = $properties
            MutuallyExclusiveList1 = @(
                'MaximumFiles'
            )
            MutuallyExclusiveList2 = @(
                'MaximumRolloverFiles'
            )
        }

        try
        {
            Assert-BoundParameter @assertBoundParameterParameters -ErrorAction 'Stop'
        }
        catch
        {
            throw
        }

        # LogType is mutually exclusive from any of the File audit properties.
        $assertBoundParameterParameters = @{
            BoundParameterList     = $properties
            MutuallyExclusiveList1 = @(
                'LogType'
            )
            MutuallyExclusiveList2 = @(
                'Path'
                'MaximumFiles'
                'MaximumFileSize'
                'MaximumFileSizeUnit'
                'MaximumRolloverFiles'
                'ReserveDiskSpace'
            )
        }

        try
        {
            Assert-BoundParameter @assertBoundParameterParameters -ErrorAction 'Stop'
        }
        catch
        {
            throw
        }

        # Get all assigned *FileSize properties.
        $assignedSizeProperty = $properties.Keys.Where({
                $_ -in @(
                    'MaximumFileSize',
                    'MaximumFileSizeUnit'
                )
            })

        <#
            Neither or both of the properties MaximumFileSize and MaximumFileSizeUnit
            must be assigned.
        #>
        if ($assignedSizeProperty.Count -eq 1)
        {
            $errorMessage = $this.localizedData.BothFileSizePropertiesMustBeSet

            New-ArgumentException -ArgumentName 'MaximumFileSize, MaximumFileSizeUnit' -Message $errorMessage
        }

        <#
            Since we cannot use [ValidateScript()], and it is no possible to exclude
            a value in the [ValidateRange()], evaluate so 1 is not assigned.
        #>
        if ($properties.Keys -contains 'MaximumFileSize' -and $properties.MaximumFileSize -eq 1)
        {
            $errorMessage = $this.localizedData.MaximumFileSizeValueInvalid

            New-ArgumentException -ArgumentName 'MaximumFileSize' -Message $errorMessage
        }

        <#
            Since we cannot use [ValidateScript()], and it is no possible to exclude
            a value in the [ValidateRange()], evaluate so 1-999 is not assigned.
        #>
        if ($properties.Keys -contains 'QueueDelay' -and $properties.QueueDelay -in 1..999)
        {
            $errorMessage = $this.localizedData.QueueDelayValueInvalid

            New-ArgumentException -ArgumentName 'QueueDelay' -Message $errorMessage
        }

        # ReserveDiskSpace can only be used with MaximumFiles.
        if ($properties.Keys -contains 'ReserveDiskSpace' -and $properties.Keys -notcontains 'MaximumFiles')
        {
            $errorMessage = $this.localizedData.ReservDiskSpaceWithoutMaximumFiles

            New-ArgumentException -ArgumentName 'ReserveDiskSpace' -Message $errorMessage
        }

        # Test so that the path exists.
        if ($properties.ContainsKey('Path'))
        {
            $pathExists = $false

            try
            {
                $pathExists = Test-Path -Path $properties.Path -ErrorAction 'Stop'
            }
            catch
            {
                $message = $this.localizedData.PathInvalid -f $properties.Path
                New-InvalidOperationException -Message $message -ErrorRecord $_
            }

            if (-not $pathExists)
            {
                $message = $this.localizedData.PathInvalid -f $properties.Path
                New-ArgumentException -ArgumentName 'Path' -Message $message
            }
        }
    }

    <#
        Create and returns the desired audit object. Always created disabled.

        This should return an object of type [Microsoft.SqlServer.Management.Smo.Audit]
        but using that type fails the build process currently.
        See issue https://github.com/dsccommunity/DscResource.DocGenerator/issues/121.
    #>
    hidden [System.Object] CreateAudit()
    {
        # Get all properties that has an assigned value.
        $assignedDscProperties = $null

        try
        {
            $assignedDscProperties = $this | Get-DscProperty -HasValue -Attribute @(
                'Key'
                'Optional'
            ) -ExcludeName @(
                # Remove properties that is not an audit property.
                'InstanceName'
                'ServerName'
                'Port'
                'Protocol'
                'Ensure'
                'Force'
                'Credential'

                # Remove this audit property since it must be handled later.
                'Enabled'
            ) -ErrorAction 'Stop'
        }
        catch
        {
            $message = $this.localizedData.EvaluateServerAudit -f $this.Name, $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        if ($assignedDscProperties.Keys -notcontains 'LogType' -and $assignedDscProperties.Keys -notcontains 'Path')
        {
            New-InvalidOperationException -Message $this.localizedData.CannotCreateNewAudit
        }

        $serverObject = $this.GetServerObject()

        $auditObject = $null

        try
        {
            $auditObject = $serverObject | New-SqlDscAudit @assignedDscProperties -Force -PassThru -ErrorAction 'Stop'
        }
        catch
        {
            $message = $script:localizedData.Audit_Add_ShouldProcessVerboseDescription -f $this.Name, $this.InstanceName
            New-InvalidOperationException -Message $message -ErrorRecord $_
        }

        return $auditObject
    }
}
