[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

BeforeAll {
    # Define platform-appropriate paths for use in mocks and assertions
    if ($IsWindows -or $PSVersionTable.PSVersion.Major -le 5)
    {
        $script:mockDefaultDataPath = 'C:\mssql\data'
        $script:mockMasterDbPath = 'C:\mssql\master'
    }
    else
    {
        $script:mockDefaultDataPath = '/var/opt/mssql/data'
        $script:mockMasterDbPath = '/var/opt/mssql/master'
    }
}

Describe 'New-SqlDscDatabaseSnapshot' -Tag 'Public' {
    BeforeDiscovery {
        $mockFailureCases = @(
            @{
                MockFailure   = 'source lookup'
                MockErrorKind = 'non-terminating'
            }
            @{
                MockFailure   = 'source lookup'
                MockErrorKind = 'statement-terminating'
            }
            @{
                MockFailure   = 'sparse file construction'
                MockErrorKind = 'statement-terminating'
            }
            @{
                MockFailure   = 'file group construction'
                MockErrorKind = 'statement-terminating'
            }
        )

        $mockCollectionCases = @(
            @{
                Collection    = 'FileGroups'
                Failure       = 'getter error'
                ExpectedSpecs = 1
            }
            @{
                Collection    = 'Files'
                Failure       = 'getter error'
                ExpectedSpecs = 2
            }
            @{
                Collection      = 'FileGroups'
                Failure         = 'null'
                ExpectedSpecs   = 1
                ExpectedErrorId = 'NSDS0003'
            }
            @{
                Collection      = 'Files'
                Failure         = 'null'
                ExpectedSpecs   = 2
                ExpectedErrorId = 'NSDS0004'
            }
        )
    }

    Context 'When <MockFailure> reports a <MockErrorKind> error' -ForEach $mockFailureCases {
        BeforeAll {
            $mockFirstServer = [Microsoft.SqlServer.Management.Smo.Server]::new('First')
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Unavailable')
            $mockNextServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Available')

            foreach ($server in @($mockFirstServer, $mockServer, $mockNextServer))
            {
                $server | Add-Member -NotePropertyName EngineEdition -NotePropertyValue 'Standard'
                $server | Add-Member -NotePropertyName Edition -NotePropertyValue 'Developer Edition'
                $server | Add-Member -NotePropertyName Settings -NotePropertyValue ([pscustomobject] @{ DefaultFile = $script:mockDefaultDataPath })
            }

            $mockSourceDatabases = @{}

            foreach ($server in @($mockFirstServer, $mockServer, $mockNextServer))
            {
                $mockSourceDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($server, 'Source')
                $mockFileGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockSourceDatabase, 'PRIMARY')
                $mockFileName = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Source.mdf'
                $mockFileGroup.Files.Add([Microsoft.SqlServer.Management.Smo.DataFile]::new($mockFileGroup, 'Source', $mockFileName))
                $mockSourceDatabase.FileGroups.Add($mockFileGroup)
                $mockSourceDatabases[$server.Name] = $mockSourceDatabase
            }

            # The first file group succeeds before either construction failure.
            $mockSourceDatabase = $mockSourceDatabases[$mockServer.Name]
            $mockFileGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockSourceDatabase, 'SECONDARY')
            $mockFileName = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Secondary.ndf'
            $mockFileGroup.Files.Add([Microsoft.SqlServer.Management.Smo.DataFile]::new($mockFileGroup, 'Secondary', $mockFileName))
            $mockSourceDatabase.FileGroups.Add($mockFileGroup)

            $mockPrimaryFilePath = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Source.ss'
            $mockSecondaryFilePath = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Secondary.ss'
            $mockDataFileSpecs = @{
                Source    = New-SqlDscDataFile -Name 'Source' -FileName $mockPrimaryFilePath -AsSpec
                Secondary = New-SqlDscDataFile -Name 'Secondary' -FileName $mockSecondaryFilePath -AsSpec
            }
            $mockFileGroupSpecs = @{
                PRIMARY   = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($mockDataFileSpecs.Source) -AsSpec
                SECONDARY = New-SqlDscFileGroup -Name 'SECONDARY' -Files @($mockDataFileSpecs.Secondary) -AsSpec
            }

            $mockFirstSnapshot = [Microsoft.SqlServer.Management.Smo.Database]::new($mockFirstServer, 'Snapshot')
            $mockSnapshot = [Microsoft.SqlServer.Management.Smo.Database]::new($mockNextServer, 'Snapshot')
            $mockFailureRecord = [System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new(
                    "Failed $MockFailure.",
                    [System.TimeoutException]::new('The underlying operation did not complete.')
                ),
                'MockSnapshotDependencyFailed',
                [System.Management.Automation.ErrorCategory]::InvalidOperation,
                'Source'
            )

            $snapshotParameters = @{
                Name         = 'Snapshot'
                DatabaseName = 'Source'
                Force        = $true
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith {
                return $mockSourceDatabases[$ServerObject.Name]
            }

            Mock -CommandName New-SqlDscDataFile -MockWith {
                return $mockDataFileSpecs[$Name]
            }

            Mock -CommandName New-SqlDscFileGroup -MockWith {
                return $mockFileGroupSpecs[$Name]
            }

            if ($MockFailure -eq 'source lookup')
            {
                Mock -CommandName Get-SqlDscDatabase -ParameterFilter { $ServerObject.Name -eq 'Unavailable' } -MockWith {
                    if ($MockErrorKind -eq 'statement-terminating')
                    {
                        $PSCmdlet.ThrowTerminatingError($mockFailureRecord)
                    }

                    # Pester runs the mock body with its own preferences.
                    $mockErrorParameters = @{ ErrorRecord = $mockFailureRecord }

                    if ($PesterBoundParameters.ContainsKey('ErrorAction'))
                    {
                        $mockErrorParameters.ErrorAction = $PesterBoundParameters.ErrorAction
                    }

                    Write-Error @mockErrorParameters
                }
            }
            elseif ($MockFailure -eq 'sparse file construction')
            {
                Mock -CommandName New-SqlDscDataFile -ParameterFilter { $Name -eq 'Secondary' } -MockWith {
                    $PSCmdlet.ThrowTerminatingError($mockFailureRecord)
                }
            }
            else
            {
                Mock -CommandName New-SqlDscFileGroup -ParameterFilter { $Name -eq 'SECONDARY' } -MockWith {
                    $PSCmdlet.ThrowTerminatingError($mockFailureRecord)
                }
            }

            Mock -CommandName New-SqlDscDatabase -MockWith {
                if ($ServerObject.Name -eq 'First')
                {
                    return $mockFirstSnapshot
                }

                return $mockSnapshot
            }
        }

        It 'Should report the original error without a snapshot' {
            $mockResult = @(New-SqlDscDatabaseSnapshot -ServerObject $mockServer @snapshotParameters -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be $mockFailureRecord.Exception.Message
            $mockResult[0].Exception.InnerException | Should-Be $mockFailureRecord.Exception.InnerException
            ($mockResult[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be 'MockSnapshotDependencyFailed'

            if ($MockFailure -eq 'source lookup')
            {
                Should-NotInvoke -CommandName New-SqlDscDataFile
                Should-NotInvoke -CommandName New-SqlDscFileGroup
            }

            Should-NotInvoke -CommandName New-SqlDscDatabase
        }

        It 'Should process the first and third servers with ErrorAction Continue' {
            $mockResult = @(
                @($mockFirstServer, $mockServer, $mockNextServer) |
                    New-SqlDscDatabaseSnapshot @snapshotParameters -ErrorAction 'Continue' 2>&1
            )

            $mockResult.Count | Should-Be 3
            $mockResult[0] | Should-BeSame $mockFirstSnapshot
            $mockResult[1] | Should-HaveType ([System.Management.Automation.ErrorRecord])
            $mockResult[1].Exception.Message | Should-Be $mockFailureRecord.Exception.Message
            $mockResult[1].Exception.InnerException | Should-Be $mockFailureRecord.Exception.InnerException
            ($mockResult[1].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be 'MockSnapshotDependencyFailed'
            $mockResult[2] | Should-BeSame $mockSnapshot
            Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerObject.Name -eq 'First' -and $FileGroup[0].Files[0].Name -eq 'Source'
            }
            Should-NotInvoke -CommandName New-SqlDscDatabase -ParameterFilter { $ServerObject.Name -eq 'Unavailable' }
            Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerObject.Name -eq 'Available' -and $FileGroup[0].Files[0].Name -eq 'Source'
            }
        }

        It 'Should stop before the third server with ErrorAction Stop' {
            $mockResult = [System.Collections.Generic.List[object]]::new()

            $mockError = {
                @($mockFirstServer, $mockServer, $mockNextServer) |
                    New-SqlDscDatabaseSnapshot @snapshotParameters -ErrorAction 'Stop' |
                    ForEach-Object -Process { $mockResult.Add($_) }
            } | Should-Throw -ExceptionType ([System.InvalidOperationException])

            $mockError.Exception.Message | Should-Be $mockFailureRecord.Exception.Message
            $mockError.Exception.InnerException | Should-Be $mockFailureRecord.Exception.InnerException
            ($mockError.FullyQualifiedErrorId -split ',', 2)[0] | Should-Be 'MockSnapshotDependencyFailed'
            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeSame $mockFirstSnapshot
            Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerObject.Name -eq 'First' -and $FileGroup[0].Files[0].Name -eq 'Source'
            }
            Should-NotInvoke -CommandName New-SqlDscDatabase -ParameterFilter { $ServerObject.Name -eq 'Unavailable' }
            Should-NotInvoke -CommandName Get-SqlDscDatabase -ParameterFilter { $ServerObject.Name -eq 'Available' }
            Should-NotInvoke -CommandName New-SqlDscDatabase -ParameterFilter { $ServerObject.Name -eq 'Available' }

            if ($MockFailure -eq 'source lookup')
            {
                Should-Invoke -CommandName New-SqlDscDataFile -Exactly -Times 1 -Scope It
                Should-Invoke -CommandName New-SqlDscFileGroup -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When source <Collection> returns <Failure>' -ForEach $mockCollectionCases {
        BeforeAll {
            $mockUnavailableServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Unavailable')
            $mockAvailableServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Available')
            $mockSourceDatabases = @{}
            $mockSourceFilePath = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Source.mdf'

            foreach ($server in @($mockUnavailableServer, $mockAvailableServer))
            {
                $server | Add-Member -NotePropertyName EngineEdition -NotePropertyValue 'Enterprise'
                $server | Add-Member -NotePropertyName Settings -NotePropertyValue ([pscustomobject] @{ DefaultFile = $script:mockDefaultDataPath })

                $database = [Microsoft.SqlServer.Management.Smo.Database]::new($server, 'Source')
                $fileGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($database, 'PRIMARY')
                $fileGroup.Files.Add([Microsoft.SqlServer.Management.Smo.DataFile]::new($fileGroup, 'Source', $mockSourceFilePath))
                $database.FileGroups.Add($fileGroup)
                $database.FileGroups.Add([Microsoft.SqlServer.Management.Smo.FileGroup]::new($database, 'SECONDARY'))
                $mockSourceDatabases[$server.Name] = $database
            }

            $mockUnavailableDatabase = $mockSourceDatabases['Unavailable']
            $mockEmptyGroup = $mockUnavailableDatabase.FileGroups['SECONDARY']
            $mockGetterException = [System.InvalidOperationException]::new('Cannot read the source collection.')
            $mockSnapshot = [Microsoft.SqlServer.Management.Smo.Database]::new($mockAvailableServer, 'Snapshot')
            $mockFilePath = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Source.ss'
            $mockFileSpec = New-SqlDscDataFile -Name 'Source' -FileName $mockFilePath -AsSpec
            $mockGroupSpecs = @{
                PRIMARY   = New-SqlDscFileGroup -Name 'PRIMARY' -Files @($mockFileSpec) -AsSpec
                SECONDARY = New-SqlDscFileGroup -Name 'SECONDARY' -Files @() -AsSpec
            }

            if ($Collection -eq 'FileGroups')
            {
                $mockCollectionOwner = $mockUnavailableDatabase
            }
            else
            {
                $mockCollectionOwner = $mockEmptyGroup
            }

            if ($Failure -eq 'getter error')
            {
                $mockCollectionOwner."Mock${Collection}Exception" = $mockGetterException
            }
            else
            {
                $mockCollectionOwner.$Collection = $null
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith { return $mockSourceDatabases[$ServerObject.Name] }
            Mock -CommandName New-SqlDscDataFile -MockWith { return $mockFileSpec }
            Mock -CommandName New-SqlDscFileGroup -MockWith { return $mockGroupSpecs[$Name] }
            Mock -CommandName New-SqlDscDatabase -MockWith { return $mockSnapshot }
        }

        It 'Should report the failure and create only the snapshot for the available server' {
            $mockResult = @(@($mockUnavailableServer, $mockAvailableServer) |
                New-SqlDscDatabaseSnapshot -Name 'Snapshot' -DatabaseName 'Source' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 2
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])

            if ($Failure -eq 'getter error')
            {
                $mockResult[0].Exception.GetBaseException() | Should-BeSame $mockGetterException
            }
            else
            {
                $mockResult[0].CategoryInfo.Category | Should-Be 'InvalidData'
                ($mockResult[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be $ExpectedErrorId
            }

            $mockResult[1] | Should-BeSame $mockSnapshot
            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 2 -Scope It
            Should-Invoke -CommandName New-SqlDscDataFile -Exactly -Times $ExpectedSpecs -Scope It
            Should-Invoke -CommandName New-SqlDscFileGroup -Exactly -Times ($ExpectedSpecs + 1) -Scope It
            Should-Invoke -CommandName New-SqlDscFileGroup -Exactly -Times 1 -Scope It -ParameterFilter {
                $Name -eq 'SECONDARY' -and $Files.Count -eq 0
            }
            Should-NotInvoke -CommandName New-SqlDscDatabase -ParameterFilter { $ServerObject.Name -eq 'Unavailable' }
            Should-Invoke -CommandName New-SqlDscDatabase -Exactly -Times 1 -Scope It -ParameterFilter {
                $ServerObject.Name -eq 'Available' -and $FileGroup.Count -eq 2 -and $FileGroup[1].Name -eq 'SECONDARY'
            }
        }
    }

    BeforeDiscovery {
        $mockPropertyCases = @(
            @{ Owner = 'Group'; Property = 'Name'; Failure = 'getter error' }
            @{ Owner = 'File'; Property = 'Name'; Failure = 'getter error' }
            @{ Owner = 'File'; Property = 'FileName'; Failure = 'getter error' }
            @{ Owner = 'File'; Property = 'FileName'; Failure = 'empty value' }
            @{ Owner = 'Server'; Property = 'Settings'; Failure = 'getter error' }
            @{ Owner = 'Settings'; Property = 'DefaultFile'; Failure = 'getter error' }
            @{ Owner = 'Server'; Property = 'Information'; Failure = 'getter error' }
            @{ Owner = 'Information'; Property = 'MasterDBPath'; Failure = 'getter error' }
        )
    }

    Context 'When <Owner>.<Property> reports <Failure>' -ForEach $mockPropertyCases {
        BeforeAll {
            $mockServer = [Microsoft.SqlServer.Management.Smo.Server]::new('Unavailable')
            $mockServer | Add-Member -NotePropertyName EngineEdition -NotePropertyValue 'Enterprise'
            $mockSettings = [pscustomobject] @{ DefaultFile = $script:mockDefaultDataPath }
            $mockInformation = [pscustomobject] @{ MasterDBPath = $script:mockMasterDbPath }
            $mockServer | Add-Member -NotePropertyName Settings -NotePropertyValue $mockSettings
            $mockServer | Add-Member -NotePropertyName Information -NotePropertyValue $mockInformation

            if ($Owner -eq 'Information' -or $Property -eq 'Information')
            {
                $mockSettings.DefaultFile = ''
            }

            $mockDatabase = [Microsoft.SqlServer.Management.Smo.Database]::new($mockServer, 'Source')
            $mockGroup = [Microsoft.SqlServer.Management.Smo.FileGroup]::new($mockDatabase, 'PRIMARY')
            $mockPath = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'Source.mdf'
            $mockFile = [Microsoft.SqlServer.Management.Smo.DataFile]::new($mockGroup, 'Source', $mockPath)
            $mockGroup.Files.Add($mockFile)
            $mockDatabase.FileGroups.Add($mockGroup)
            $mockPropertyOwners = @{
                Server      = $mockServer
                Settings    = $mockSettings
                Information = $mockInformation
                Group       = $mockGroup
                File        = $mockFile
            }
            $mockPropertyOwner = $mockPropertyOwners[$Owner]
            $mockGetterException = [System.InvalidOperationException]::new("Cannot read $Owner.$Property.")

            if ($Failure -eq 'getter error')
            {
                $mockPropertyOwner |
                    Add-Member -MemberType ScriptProperty -Name $Property -Value ({ throw $mockGetterException }.GetNewClosure()) -Force
            }
            else
            {
                $mockPropertyOwner.$Property = ''
            }

            Mock -CommandName Get-SqlDscDatabase -MockWith { return $mockDatabase }
            Mock -CommandName New-SqlDscDataFile
            Mock -CommandName New-SqlDscFileGroup
            Mock -CommandName New-SqlDscDatabase
        }

        It 'Should report the failure before constructing any specifications' {
            $mockResult = @(New-SqlDscDatabaseSnapshot -ServerObject $mockServer -Name 'Snapshot' -DatabaseName 'Source' -Force -ErrorAction 'Continue' 2>&1)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-HaveType ([System.Management.Automation.ErrorRecord])

            if ($Failure -eq 'getter error')
            {
                $mockResult[0].Exception.GetBaseException() | Should-BeSame $mockGetterException
            }
            else
            {
                ($mockResult[0].FullyQualifiedErrorId -split ',', 2)[0] | Should-Be 'NSDS0005'
                $mockResult[0].CategoryInfo.Category | Should-Be 'InvalidData'
            }

            Should-Invoke -CommandName Get-SqlDscDatabase -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName New-SqlDscDataFile
            Should-NotInvoke -CommandName New-SqlDscFileGroup
            Should-NotInvoke -CommandName New-SqlDscDatabase
        }
    }

    Context 'When creating a database snapshot using ServerObject parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'EngineEdition' -Value 'Enterprise' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'Edition' -Value 'Enterprise Edition' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'VersionMajor' -Value 15 -Force

            # Mock Settings for default data directory
            $mockSettings = New-Object -TypeName 'PSObject'
            $mockSettings | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFile' -Value $script:mockDefaultDataPath -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'Settings' -Value $mockSettings -Force

            # Mock source database with file groups and files
            $mockSourceDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockSourceDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'SourceDatabase' -Force

            # Mock file group and data file
            $mockDataFile = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DataFile'
            $mockDataFile | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'SourceDatabase' -Force
            $mockDataFile | Add-Member -MemberType 'NoteProperty' -Name 'FileName' -Value (Join-Path -Path $script:mockDefaultDataPath -ChildPath 'SourceDatabase.mdf') -Force

            $mockFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $mockFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'PRIMARY' -Force
            $mockFileGroup | Add-Member -MemberType 'ScriptProperty' -Name 'Files' -Value {
                return @($mockDataFile)
            } -Force

            $mockSourceDatabase | Add-Member -MemberType 'ScriptProperty' -Name 'FileGroups' -Value {
                return @($mockFileGroup)
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockSourceDatabase
            }

            Mock -CommandName 'New-SqlDscDatabase' -MockWith {
                $mockSnapshotDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $Name -Force
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'DatabaseSnapshotBaseName' -Value $DatabaseSnapshotBaseName -Force
                return $mockSnapshotDatabase
            }
        }

        It 'Should create a database snapshot successfully with minimal parameters' {
            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObject -Name 'TestSnapshot' -DatabaseName 'SourceDatabase' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestSnapshot'
            $result.DatabaseSnapshotBaseName | Should-Be 'SourceDatabase'
            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -Times 1
            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -Times 1
        }

        It 'Should auto-generate file groups when not specified' {
            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObject -Name 'TestSnapshot' -DatabaseName 'SourceDatabase' -Force

            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'SourceDatabase' -and
                $ErrorAction -eq 'Stop'
            } -Times 1

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -ParameterFilter {
                $expectedPath = Join-Path -Path $script:mockDefaultDataPath -ChildPath 'SourceDatabase.ss'
                $FileGroup -and
                $FileGroup.Count -eq 1 -and
                $FileGroup[0].Name -eq 'PRIMARY' -and
                $FileGroup[0].Files.Count -eq 1 -and
                $FileGroup[0].Files[0].Name -eq 'SourceDatabase' -and
                $FileGroup[0].Files[0].FileName -eq $expectedPath
            } -Times 1
        }

        It 'Should pass the correct parameters to New-SqlDscDatabase' {
            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObject -Name 'MySnapshot' -DatabaseName 'SourceDatabase' -Force

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'MySnapshot' -and
                $DatabaseSnapshotBaseName -eq 'SourceDatabase' -and
                $Force -eq $true
            } -Times 1
        }

        It 'Should pass Refresh parameter to Get-SqlDscDatabase when specified' {
            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObject -Name 'TestSnapshot' -DatabaseName 'SourceDatabase' -Refresh -Force

            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Times 1

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -ParameterFilter {
                $Refresh -eq $true
            } -Times 1
        }

        It 'Should pass FileGroup parameter when specified' {
            # Create a mock DatabaseFileGroupSpec using InModuleScope to access internal classes
            $mockFileGroupSpec = InModuleScope -ScriptBlock {
                $mockDataFileSpec = [DatabaseFileSpec]@{
                    Name = 'TestData'
                    FileName = 'C:\Snapshots\TestData.ss'
                }

                [DatabaseFileGroupSpec]@{
                    Name = 'PRIMARY'
                    Files = @($mockDataFileSpec)
                }
            }

            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObject -Name 'TestSnapshot' -DatabaseName 'SourceDatabase' -FileGroup @($mockFileGroupSpec) -Force

            # Should not call Get-SqlDscDatabase when FileGroup is specified
            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -Scope It -Times 0

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -ParameterFilter {
                $FileGroup -and $FileGroup.Count -eq 1 -and $FileGroup[0].Name -eq 'PRIMARY'
            } -Times 1
        }

        It 'Should use MasterDBPath when DefaultFile is not set' {
            # Create a server object without DefaultFile set
            $mockServerObjectNoDefaultFile = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectNoDefaultFile | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectNoDefaultFile | Add-Member -MemberType 'NoteProperty' -Name 'EngineEdition' -Value 'Enterprise' -Force
            $mockServerObjectNoDefaultFile | Add-Member -MemberType 'NoteProperty' -Name 'Edition' -Value 'Enterprise Edition' -Force

            $mockSettingsNoDefault = New-Object -TypeName 'PSObject'
            $mockSettingsNoDefault | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFile' -Value $null -Force
            $mockServerObjectNoDefaultFile | Add-Member -MemberType 'NoteProperty' -Name 'Settings' -Value $mockSettingsNoDefault -Force

            $mockInformation = New-Object -TypeName 'PSObject'
            $mockInformation | Add-Member -MemberType 'NoteProperty' -Name 'MasterDBPath' -Value $script:mockMasterDbPath -Force
            $mockServerObjectNoDefaultFile | Add-Member -MemberType 'NoteProperty' -Name 'Information' -Value $mockInformation -Force

            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObjectNoDefaultFile -Name 'TestSnapshot' -DatabaseName 'SourceDatabase' -Force

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -ParameterFilter {
                $expectedPath = Join-Path -Path $script:mockMasterDbPath -ChildPath 'SourceDatabase.ss'
                $FileGroup[0].Files[0].FileName -eq $expectedPath
            } -Times 1
        }
    }

    Context 'When creating a database snapshot using DatabaseObject parameter set' {
        BeforeAll {
            $mockServerObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'EngineEdition' -Value 'Enterprise' -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'Edition' -Value 'Enterprise Edition' -Force

            # Mock Settings for default data directory
            $mockSettings = New-Object -TypeName 'PSObject'
            $mockSettings | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFile' -Value $script:mockDefaultDataPath -Force
            $mockServerObject | Add-Member -MemberType 'NoteProperty' -Name 'Settings' -Value $mockSettings -Force

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObject -Force

            # Mock file group and data file for DatabaseObject
            $mockDataFile = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DataFile'
            $mockDataFile | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force
            $mockDataFile | Add-Member -MemberType 'NoteProperty' -Name 'FileName' -Value (Join-Path -Path $script:mockDefaultDataPath -ChildPath 'MyDatabase.mdf') -Force

            $mockFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $mockFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'PRIMARY' -Force
            $mockFileGroup | Add-Member -MemberType 'ScriptProperty' -Name 'Files' -Value {
                return @($mockDataFile)
            } -Force

            $mockDatabaseObject | Add-Member -MemberType 'ScriptProperty' -Name 'FileGroups' -Value {
                return @($mockFileGroup)
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDatabaseObject
            }

            Mock -CommandName 'New-SqlDscDatabase' -MockWith {
                $mockSnapshotDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $Name -Force
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'DatabaseSnapshotBaseName' -Value $DatabaseSnapshotBaseName -Force
                return $mockSnapshotDatabase
            }
        }

        It 'Should create a database snapshot from DatabaseObject successfully' {
            $result = New-SqlDscDatabaseSnapshot -DatabaseObject $mockDatabaseObject -Name 'TestSnapshot' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestSnapshot'
            $result.DatabaseSnapshotBaseName | Should-Be 'MyDatabase'
            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -Times 1
            Should-Invoke -CommandName 'Get-SqlDscDatabase' -Exactly -Times 1
        }

        It 'Should pass the correct parameters to New-SqlDscDatabase from DatabaseObject' {
            $result = New-SqlDscDatabaseSnapshot -DatabaseObject $mockDatabaseObject -Name 'MySnapshot' -Force

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -ParameterFilter {
                $ServerObject.InstanceName -eq 'TestInstance' -and
                $Name -eq 'MySnapshot' -and
                $DatabaseSnapshotBaseName -eq 'MyDatabase' -and
                $Force -eq $true
            } -Times 1
        }
    }

    Context 'When SQL Server edition does not support snapshots' {
        BeforeAll {
            $mockServerObjectStandard = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectStandard | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectStandard | Add-Member -MemberType 'NoteProperty' -Name 'EngineEdition' -Value 'Standard' -Force
            $mockServerObjectStandard | Add-Member -MemberType 'NoteProperty' -Name 'Edition' -Value 'Standard Edition' -Force

            $mockDatabaseObject = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force
            $mockDatabaseObject | Add-Member -MemberType 'NoteProperty' -Name 'Parent' -Value $mockServerObjectStandard -Force

            Mock -CommandName 'New-SqlDscDatabase'
        }

        It 'Should throw error when SQL Server edition does not support snapshots' {
            $errorRecord = { New-SqlDscDatabaseSnapshot -ServerObject $mockServerObjectStandard -Name 'TestSnapshot' -DatabaseName 'MyDatabase' -Force } |
                Should-Throw -ExceptionMessage '*not supported*'

            $errorRecord.Exception.Message | Should-BeLikeString '*not supported*'
            $errorRecord.FullyQualifiedErrorId | Should-Be 'NSDS0001,New-SqlDscDatabaseSnapshot'
            $errorRecord.CategoryInfo.Category | Should-Be 'InvalidOperation'
        }

        It 'Should throw error when using DatabaseObject with unsupported edition' {
            $null = { New-SqlDscDatabaseSnapshot -DatabaseObject $mockDatabaseObject -Name 'TestSnapshot' -Force } |
                Should-Throw -ExceptionMessage '*not supported*'
        }

        It 'Should not call New-SqlDscDatabase when edition is not supported' {
            $null = { New-SqlDscDatabaseSnapshot -ServerObject $mockServerObjectStandard -Name 'TestSnapshot' -DatabaseName 'MyDatabase' -Force } |
                Should-Throw

            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -Times 0
        }
    }

    Context 'When SQL Server edition is Developer' {
        BeforeAll {
            $mockServerObjectDeveloper = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectDeveloper | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectDeveloper | Add-Member -MemberType 'NoteProperty' -Name 'EngineEdition' -Value 'Standard' -Force
            $mockServerObjectDeveloper | Add-Member -MemberType 'NoteProperty' -Name 'Edition' -Value 'Developer Edition' -Force

            # Mock Settings for default data directory
            $mockSettings = New-Object -TypeName 'PSObject'
            $mockSettings | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFile' -Value $script:mockDefaultDataPath -Force
            $mockServerObjectDeveloper | Add-Member -MemberType 'NoteProperty' -Name 'Settings' -Value $mockSettings -Force

            # Mock source database
            $mockDevSourceDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockDevSourceDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force

            $mockDevDataFile = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DataFile'
            $mockDevDataFile | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force
            $mockDevDataFile | Add-Member -MemberType 'NoteProperty' -Name 'FileName' -Value (Join-Path -Path $script:mockDefaultDataPath -ChildPath 'MyDatabase.mdf') -Force

            $mockDevFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $mockDevFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'PRIMARY' -Force
            $mockDevFileGroup | Add-Member -MemberType 'ScriptProperty' -Name 'Files' -Value {
                return @($mockDevDataFile)
            } -Force

            $mockDevSourceDatabase | Add-Member -MemberType 'ScriptProperty' -Name 'FileGroups' -Value {
                return @($mockDevFileGroup)
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockDevSourceDatabase
            }

            Mock -CommandName 'New-SqlDscDatabase' -MockWith {
                $mockSnapshotDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $Name -Force
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'DatabaseSnapshotBaseName' -Value $DatabaseSnapshotBaseName -Force
                return $mockSnapshotDatabase
            }
        }

        It 'Should create a database snapshot on Developer edition' {
            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObjectDeveloper -Name 'TestSnapshot' -DatabaseName 'MyDatabase' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestSnapshot'
            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -Times 1
        }
    }

    Context 'When SQL Server edition is Evaluation' {
        BeforeAll {
            $mockServerObjectEvaluation = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Server'
            $mockServerObjectEvaluation | Add-Member -MemberType 'NoteProperty' -Name 'InstanceName' -Value 'TestInstance' -Force
            $mockServerObjectEvaluation | Add-Member -MemberType 'NoteProperty' -Name 'EngineEdition' -Value 'Standard' -Force
            $mockServerObjectEvaluation | Add-Member -MemberType 'NoteProperty' -Name 'Edition' -Value 'Evaluation Edition' -Force

            # Mock Settings for default data directory
            $mockSettings = New-Object -TypeName 'PSObject'
            $mockSettings | Add-Member -MemberType 'NoteProperty' -Name 'DefaultFile' -Value $script:mockDefaultDataPath -Force
            $mockServerObjectEvaluation | Add-Member -MemberType 'NoteProperty' -Name 'Settings' -Value $mockSettings -Force

            # Mock source database
            $mockEvalSourceDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
            $mockEvalSourceDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force

            $mockEvalDataFile = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.DataFile'
            $mockEvalDataFile | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'MyDatabase' -Force
            $mockEvalDataFile | Add-Member -MemberType 'NoteProperty' -Name 'FileName' -Value (Join-Path -Path $script:mockDefaultDataPath -ChildPath 'MyDatabase.mdf') -Force

            $mockEvalFileGroup = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.FileGroup'
            $mockEvalFileGroup | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value 'PRIMARY' -Force
            $mockEvalFileGroup | Add-Member -MemberType 'ScriptProperty' -Name 'Files' -Value {
                return @($mockEvalDataFile)
            } -Force

            $mockEvalSourceDatabase | Add-Member -MemberType 'ScriptProperty' -Name 'FileGroups' -Value {
                return @($mockEvalFileGroup)
            } -Force

            Mock -CommandName 'Get-SqlDscDatabase' -MockWith {
                return $mockEvalSourceDatabase
            }

            Mock -CommandName 'New-SqlDscDatabase' -MockWith {
                $mockSnapshotDatabase = New-Object -TypeName 'Microsoft.SqlServer.Management.Smo.Database'
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'Name' -Value $Name -Force
                $mockSnapshotDatabase | Add-Member -MemberType 'NoteProperty' -Name 'DatabaseSnapshotBaseName' -Value $DatabaseSnapshotBaseName -Force
                return $mockSnapshotDatabase
            }
        }

        It 'Should create a database snapshot on Evaluation edition' {
            $result = New-SqlDscDatabaseSnapshot -ServerObject $mockServerObjectEvaluation -Name 'TestSnapshot' -DatabaseName 'MyDatabase' -Force

            $result | Should-BeTruthy
            $result.Name | Should-Be 'TestSnapshot'
            Should-Invoke -CommandName 'New-SqlDscDatabase' -Exactly -Times 1
        }
    }

    Context 'When checking command metadata' {
        It 'Should have exactly two parameter sets' {
            (Get-Command -Name 'New-SqlDscDatabaseSnapshot').ParameterSets.Count | Should-Be 2
        }

        It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName        = 'New-SqlDscDatabaseSnapshot'
                MockParameterSetName   = 'ServerObject'
                MockExpectedParameters = '-ServerObject <Server> -Name <string> -DatabaseName <string> [-FileGroup <DatabaseFileGroupSpec[]>] [-Force] [-Refresh] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
            @{
                MockCommandName        = 'New-SqlDscDatabaseSnapshot'
                MockParameterSetName   = 'DatabaseObject'
                MockExpectedParameters = '-DatabaseObject <Database> -Name <string> [-FileGroup <DatabaseFileGroupSpec[]>] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
                Select-Object -Property @(
                    @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                    @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
                )

            $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
            $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
        }

        It 'Should accept pipeline input by value for <MockExpectedPipelineParameters> in set <MockParameterSetName>' -ForEach @(
            @{
                MockCommandName                = 'New-SqlDscDatabaseSnapshot'
                MockParameterSetName           = 'ServerObject'
                MockExpectedPipelineParameters = @('ServerObject')
            }
            @{
                MockCommandName                = 'New-SqlDscDatabaseSnapshot'
                MockParameterSetName           = 'DatabaseObject'
                MockExpectedPipelineParameters = @('DatabaseObject')
            }
        ) {
            $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
                Where-Object -FilterScript { $_.Name -eq $MockParameterSetName }

            $mockPipelineParameters = @(
                $mockParameterSet.Parameters |
                    Where-Object -FilterScript { $_.ValueFromPipeline } |
                    Select-Object -ExpandProperty Name
            )

            Should-BeCollection -Actual $mockPipelineParameters -Expected $MockExpectedPipelineParameters -IgnoreOrder
        }

        It 'Should have ConfirmImpact set to Medium' {
            $mockCmdletBinding = (Get-Command -Name 'New-SqlDscDatabaseSnapshot').ScriptBlock.Attributes |
                Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

            $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
        }

        It 'Should declare the expected output types' {
            $mockOutputTypes = @((Get-Command -Name 'New-SqlDscDatabaseSnapshot').OutputType.Name)
            $mockExpectedOutputTypes = @('Microsoft.SqlServer.Management.Smo.Database')

            Should-BeCollection -Actual $mockOutputTypes -Expected $mockExpectedOutputTypes -IgnoreOrder
        }
    }
}
