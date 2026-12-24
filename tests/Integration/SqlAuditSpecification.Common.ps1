<#
    .SYNOPSIS
        Prepare a server audit for one integration test file.

    .DESCRIPTION
        Use the CI administrator to create a unique audit. Dot-source this
        script in BeforeAll and run the cleanup block in AfterAll.

    .EXAMPLE
        . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

$script:removeAuditFixture = {
    if ($script:fixtureAudit)
    {
        Remove-SqlDscAuditSpecification @script:lookup -Force
        Remove-SqlDscAudit -AuditObject $script:fixtureAudit -Force -ErrorAction 'Stop'
    }

    if ($script:fixtureServer)
    {
        Disconnect-SqlDscDatabaseEngine -ServerObject $script:fixtureServer -Force -ErrorAction 'Stop'
    }
}

Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
$script:fixtureAudit = $null
$script:fixtureServer = $null
$script:fixtureName = 'Spec_{0}' -f [System.Guid]::NewGuid().ToString('N')
$script:fixtureAuditName = 'Audit_{0}' -f $script:fixtureName
$script:fixtureCredential = [System.Management.Automation.PSCredential]::new(
    'SqlAdmin', (ConvertTo-SecureString -String 'P@ssw0rd1' -AsPlainText -Force)
)

$script:fixtureServer = Connect-SqlDscDatabaseEngine -InstanceName 'DSCSQLTEST' -Credential $script:fixtureCredential -ErrorAction 'Stop'
$script:lookup = @{
    ServerObject = $script:fixtureServer
    Name         = $script:fixtureName
    ErrorAction  = 'Stop'
}

$auditParameters = @{
    ServerObject = $script:fixtureServer
    Name         = $script:fixtureAuditName
    LogType      = 'ApplicationLog'
    PassThru     = $true
    Force        = $true
    ErrorAction  = 'Stop'
}

$script:fixtureAudit = New-SqlDscAudit @auditParameters
$script:initialGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
