<#
    .SYNOPSIS
        Reads the Microsoft builds workbook.

    .DESCRIPTION
        Reads release worksheets directly from the XLSX archive. It does not
        run Excel, read external connections or evaluate formulas.

    .PARAMETER Stream
        Specifies a readable, seekable stream for the workbook.

    .PARAMETER Source
        Specifies how the workbook was supplied.

    .EXAMPLE
        Read-SqlServerUpdateBuildReference -Stream $fileStream -Source 'Workbook'

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Returns one package description per supported release.
#>
function Read-SqlServerUpdateBuildReference
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.IO.Stream]
        $Stream,

        [Parameter(Mandatory = $true)]
        [ValidateSet('Online', 'Workbook')]
        [System.String]
        $Source
    )

    $archive = $null
    $operationError = $null
    $releases = [System.Collections.Generic.List[System.Object]]::new()

    try
    {
        Add-Type -AssemblyName 'System.IO.Compression' -ErrorAction 'Stop'
        $archive = [System.IO.Compression.ZipArchive]::new(
            $Stream, [System.IO.Compression.ZipArchiveMode]::Read, $true
        )

        $readPart = {
            param
            (
                [Parameter()]
                [System.String]
                $Name
            )

            $entry = $archive.GetEntry($Name)
            if ($null -eq $entry)
            {
                return
            }

            $settings = [System.Xml.XmlReaderSettings]::new()
            $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
            $settings.MaxCharactersInDocument = 4194304
            $entryStream = $null
            $xmlReader = $null
            $partError = $null
            try
            {
                $entryStream = $entry.Open()
                $xmlReader = [System.Xml.XmlReader]::Create($entryStream, $settings)
                $document = [System.Xml.XmlDocument]::new()
                $document.XmlResolver = $null
                $document.Load($xmlReader)
            }
            catch
            {
                $partError = $_
            }
            finally
            {
                foreach ($readResource in @($xmlReader, $entryStream))
                {
                    if ($null -eq $readResource)
                    {
                        continue
                    }

                    try
                    {
                        $readResource.Dispose()
                    }
                    catch
                    {
                        if ($null -eq $partError)
                        {
                            $partError = $_
                        }
                        else
                        {
                            $message = $script:localizedData.Read_SqlServerUpdateBuildReference_CleanupFailed -f $partError, $_
                            $recommendedAction = if ($null -ne $partError.ErrorDetails)
                            {
                                $partError.ErrorDetails.RecommendedAction
                            }

                            $partError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                            $partError.ErrorDetails.RecommendedAction = $recommendedAction
                        }
                    }
                }
            }

            if ($null -ne $partError)
            {
                $PSCmdlet.ThrowTerminatingError($partError)
            }

            return $document
        }

        $workbook = & $readPart 'xl/workbook.xml'
        $relationships = & $readPart 'xl/_rels/workbook.xml.rels'
        $stringsDocument = & $readPart 'xl/sharedStrings.xml'
        $sharedStrings = @()
        if ($null -ne $stringsDocument)
        {
            $sharedStrings = @(foreach ($stringNode in $stringsDocument.DocumentElement.ChildNodes)
                {
                    $stringNode.InnerText
                })
        }

        $parts = @{}
        if ($null -ne $relationships)
        {
            foreach ($relationship in $relationships.DocumentElement.ChildNodes)
            {
                $target = $relationship.GetAttribute('Target')
                if ($relationship.GetAttribute('TargetMode') -ne 'External' -and
                    $target -match '^(?:/xl/)?(?<Path>worksheets/sheet\d+\.xml)$')
                {
                    $parts[$relationship.GetAttribute('Id')] = 'xl/' + $Matches.Path
                }
            }
        }

        $readRow = {
            param
            (
                [Parameter()]
                [System.Xml.XmlElement]
                $Row
            )

            $cells = @{}
            foreach ($cell in $Row.SelectNodes('./*[local-name()="c"]'))
            {
                if ($cell.GetAttribute('r') -notmatch '^(?<Column>[A-Z]+)\d+$')
                {
                    continue
                }

                $column = $Matches.Column
                $value = $cell.SelectSingleNode('./*[local-name()="v"]')
                if ($cell.GetAttribute('t') -eq 'inlineStr')
                {
                    $inlineString = $cell.SelectSingleNode('./*[local-name()="is"]')
                    if ($null -ne $inlineString)
                    {
                        $cells[$column] = $inlineString.InnerText
                    }
                }
                elseif ($null -ne $value)
                {
                    if ($cell.GetAttribute('t') -eq 's')
                    {
                        $stringIndex = -1
                        if ([System.Int32]::TryParse($value.InnerText, [ref] $stringIndex) -and
                            $stringIndex -ge 0 -and $stringIndex -lt $sharedStrings.Count)
                        {
                            $cells[$column] = $sharedStrings[$stringIndex]
                        }
                    }
                    else
                    {
                        $cells[$column] = $value.InnerText
                    }
                }
            }

            return $cells
        }

        $releaseSheetCount = 0
        if ($null -ne $workbook)
        {
            $sheets = $workbook.SelectNodes('/*[local-name()="workbook"]/*[local-name()="sheets"]/*[local-name()="sheet"]')
            foreach ($sheet in $sheets)
            {
                if ($sheet.GetAttribute('name') -notmatch '^20\d{2}$' -or
                    [System.Int32] $sheet.GetAttribute('name') -lt 2017)
                {
                    continue
                }

                $partId = $sheet.GetAttribute('id', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships')
                if (-not $parts.ContainsKey($partId))
                {
                    continue
                }

                $sheetDocument = & $readPart $parts[$partId]
                if ($null -eq $sheetDocument)
                {
                    continue
                }

                $rows = $sheetDocument.SelectNodes('/*[local-name()="worksheet"]/*[local-name()="sheetData"]/*[local-name()="row"]')
                if ($rows.Count -eq 0)
                {
                    continue
                }

                $headers = & $readRow $rows[0]
                $columns = @{}
                foreach ($column in $headers.Keys)
                {
                    if ($headers[$column])
                    {
                        $columns[$headers[$column]] = $column
                    }
                }

                if (-not $columns.ContainsKey('Build Number') -or -not $columns.ContainsKey('KB Number') -or
                    -not $columns.ContainsKey('KB URL') -or -not $columns.ContainsKey('Servicing Model'))
                {
                    continue
                }

                $releaseSheetCount++
                for ($rowIndex = 1; $rowIndex -lt $rows.Count; $rowIndex++)
                {
                    $cells = & $readRow $rows[$rowIndex]
                    $buildNumber = $cells[$columns['Build Number']]
                    $kbNumber = $cells[$columns['KB Number']]

                    if ($buildNumber -notmatch '^\d+\.\d+\.\d+\.\d+$' -or $kbNumber -notmatch '^\d{6,8}$')
                    {
                        continue
                    }

                    $version = $null
                    if (-not [System.Version]::TryParse($buildNumber, [ref] $version) -or $version.Major -lt 14)
                    {
                        continue
                    }

                    $updateType = switch ($cells[$columns['Servicing Model']])
                    {
                        'GDR'
                        {
                            'Gdr'
                        }
                        'Cumulative Update'
                        {
                            'CumulativeUpdate'
                        }
                        'Cumulative Update with GDR'
                        {
                            'CumulativeUpdateGdr'
                        }
                    }

                    if ($null -eq $updateType)
                    {
                        continue
                    }

                    $branch = if ($updateType -eq 'Gdr')
                    {
                        'Gdr'
                    }
                    else
                    {
                        'CumulativeUpdate'
                    }
                    $updateLevel = $null
                    if ($columns.ContainsKey('Cumulative Update or Security ID') -and
                        $cells[$columns['Cumulative Update or Security ID']] -match '^(?<Level>CU\d+)')
                    {
                        $updateLevel = $Matches.Level
                    }

                    $kbUrl = $null
                    $referenceUrl = $cells[$columns['KB URL']]
                    if (-not [System.Uri]::TryCreate($referenceUrl, 'Absolute', [ref] $kbUrl) -or
                        $kbUrl.Scheme -ne 'https' -or $kbUrl.Host -notin @('support.microsoft.com', 'learn.microsoft.com'))
                    {
                        $kbUrl = $null
                    }

                    $release = [PSCustomObject] @{
                        Version = $version
                        KB = 'KB' + $kbNumber
                        UpdateType = $updateType
                        ServicingBranch = $branch
                        UpdateLevel = $updateLevel
                        BaselineVersion = $null
                        Architecture = $null
                        FilePath = $null
                        Source = $Source
                        KBUrl = $kbUrl
                    }

                    $releases.Add($release)
                }
            }
        }

        if ($releaseSheetCount -eq 0 -or $releases.Count -eq 0)
        {
            $exception = New-Exception -Message $script:localizedData.Read_SqlServerUpdateBuildReference_InvalidWorkbook
            $errorRecord = New-ErrorRecord -Exception $exception -ErrorId 'RSSUBR0001' -ErrorCategory 'InvalidData' -TargetObject $Source
            $PSCmdlet.ThrowTerminatingError($errorRecord)
        }
    }
    catch [System.IO.InvalidDataException], [System.Xml.XmlException]
    {
        $exception = New-Exception -Message $script:localizedData.Read_SqlServerUpdateBuildReference_InvalidWorkbook -ErrorRecord $_
        $operationError = New-ErrorRecord -Exception $exception -ErrorId 'RSSUBR0001' -ErrorCategory 'InvalidData' -TargetObject $Source
        if ($null -ne $_.ErrorDetails)
        {
            $operationError.ErrorDetails = $_.ErrorDetails
        }
    }
    catch
    {
        $operationError = $_
    }
    finally
    {
        if ($null -ne $archive)
        {
            try
            {
                $archive.Dispose()
            }
            catch
            {
                if ($null -eq $operationError)
                {
                    $operationError = $_
                }
                else
                {
                    $message = $script:localizedData.Read_SqlServerUpdateBuildReference_CleanupFailed -f $operationError, $_
                    $recommendedAction = if ($null -ne $operationError.ErrorDetails)
                    {
                        $operationError.ErrorDetails.RecommendedAction
                    }

                    $operationError.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($message)
                    $operationError.ErrorDetails.RecommendedAction = $recommendedAction
                }
            }
        }
    }

    if ($null -ne $operationError)
    {
        $PSCmdlet.ThrowTerminatingError($operationError)
    }

    $releases | ForEach-Object -Process { $_ }
}
