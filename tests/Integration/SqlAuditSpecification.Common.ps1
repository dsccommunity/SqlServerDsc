<#
    .SYNOPSIS
        Prepare a server audit for an integration test.

    .DESCRIPTION
        Use the CI administrator to create a unique audit. Dot-source this
        script in BeforeAll or BeforeEach. Add any additional audits to
        $script:fixtureAudits. Run the cleanup block in AfterAll or AfterEach.

    .EXAMPLE
        . "$PSScriptRoot/../SqlAuditSpecification.Common.ps1"

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

$script:removeAuditFixture = {
    $cleanupErrors = @()

    try
    {
        if ($script:fixtureAudits.Count -gt 0)
        {
            try
            {
                Remove-SqlDscAuditSpecification @script:lookup -Force
            }
            catch
            {
                $cleanupErrors += $_
            }
        }

        foreach ($audit in $script:fixtureAudits)
        {
            try
            {
                Remove-SqlDscAudit -AuditObject $audit -Force -ErrorAction 'Stop'
            }
            catch
            {
                $cleanupErrors += $_
            }
        }
    }
    finally
    {
        if ($script:fixtureServer)
        {
            try
            {
                Disconnect-SqlDscDatabaseEngine -ServerObject $script:fixtureServer -Force -ErrorAction 'Stop'
            }
            catch
            {
                $cleanupErrors += $_
            }
        }
    }

    if ($cleanupErrors.Count -eq 1)
    {
        throw $cleanupErrors[0]
    }

    if ($cleanupErrors.Count -gt 1)
    {
        throw [System.AggregateException]::new([System.Exception[]] $cleanupErrors.Exception)
    }
}

$script:fixtureAudits = @()
$script:fixtureServer = $null
Import-Module -Name SqlServerDsc -ErrorAction 'Stop'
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

$script:fixtureAudits += New-SqlDscAudit @auditParameters
$script:initialGroups = @('FailedLoginGroup', 'BackupRestoreGroup')
