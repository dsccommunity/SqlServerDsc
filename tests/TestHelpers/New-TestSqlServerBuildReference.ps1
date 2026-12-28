<#
    .SYNOPSIS
        Creates a minimal builds workbook for package tests.

    .DESCRIPTION
        Writes XML worksheets with synthetic releases in the Microsoft
        workbook format. The file is for the offline tests.

    .PARAMETER Path
        Specifies the path to the test workbook.

    .PARAMETER Force
        Suppresses a confirmation prompt.

    .EXAMPLE
        ./New-TestSqlServerBuildReference.ps1 -Path '/tmp/builds.xlsx'
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Low')]
[OutputType()]
param
(
    [Parameter(Mandatory = $true)]
    [System.String]
    $Path,

    [Parameter()]
    [System.Management.Automation.SwitchParameter]
    $Force
)

if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
{
    $ConfirmPreference = 'None'
}

$description = "Write a synthetic SQL Server builds workbook to $Path."
$confirmation = "Write a synthetic workbook to $Path?"
if (-not $PSCmdlet.ShouldProcess($description, $confirmation, 'Create test fixture'))
{
    return
}

Add-Type -AssemblyName 'System.IO.Compression' -ErrorAction 'Stop'
$parts = @{
    'xl/workbook.xml' = @'
<workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets><sheet name="2022" sheetId="1" r:id="rId1"/></sheets>
</workbook>
'@
    'xl/_rels/workbook.xml.rels' = @'
<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>
'@
    'xl/sharedStrings.xml' = @'
<sst>
  <si><t>Build Number</t></si>
  <si><t>KB Number</t></si>
  <si><t>KB URL</t></si>
  <si><t>Servicing Model</t></si>
  <si><t>Cumulative Update</t></si>
  <si><t>Cumulative Update with GDR</t></si>
  <si><t>https://support.microsoft.com/help/5010001</t></si>
  <si><t>https://support.microsoft.com/help/5010002</t></si>
</sst>
'@
    'xl/worksheets/sheet1.xml' = @'
<worksheet>
  <sheetData>
    <row r="1">
      <c r="A1" t="s"><v>0</v></c>
      <c r="B1" t="s"><v>1</v></c>
      <c r="C1" t="s"><v>2</v></c>
      <c r="D1" t="s"><v>3</v></c>
    </row>
    <row r="2">
      <c r="A2"><v>16.0.4100.1</v></c>
      <c r="B2"><v>5010001</v></c>
      <c r="C2" t="s"><v>6</v></c>
      <c r="D2" t="s"><v>4</v></c>
    </row>
    <row r="3">
      <c r="A3"><v>16.0.4100.2</v></c>
      <c r="B3"><v>5010002</v></c>
      <c r="C3" t="s"><v>7</v></c>
      <c r="D3" t="s"><v>5</v></c>
    </row>
  </sheetData>
</worksheet>
'@
}

$stream = [System.IO.File]::Open($Path, 'CreateNew', 'ReadWrite')
try
{
    $archive = [System.IO.Compression.ZipArchive]::new($stream, 'Create', $true)
    try
    {
        foreach ($part in $parts.GetEnumerator())
        {
            $entry = $archive.CreateEntry($part.Key)
            $writer = [System.IO.StreamWriter]::new($entry.Open())
            try
            {
                $writer.Write($part.Value)
            }
            finally
            {
                $writer.Dispose()
            }
        }
    }
    finally
    {
        $archive.Dispose()
    }
}
finally
{
    $stream.Dispose()
}
