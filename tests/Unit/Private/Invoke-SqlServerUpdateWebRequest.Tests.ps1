[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Invoke-SqlServerUpdateWebRequest' {
    BeforeAll {
        if ($PSVersionTable.PSEdition -eq 'Desktop')
        {
            Add-Type -AssemblyName 'System.Net.Http' -ErrorAction 'Stop'
            $mockTypeParameters = @{ ReferencedAssemblies = 'System.Net.Http' }
        }
        else
        {
            $mockTypeParameters = @{}
        }

        if (-not ('SqlServerDscTests.UpdateHttpHandler' -as [System.Type]))
        {
            Add-Type @mockTypeParameters -ErrorAction 'Stop' -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;

namespace SqlServerDscTests
{
    public sealed class UpdateHttpHandler : HttpMessageHandler
    {
        public readonly Queue<HttpResponseMessage> Responses = new Queue<HttpResponseMessage>();
        public readonly List<Uri> Uris = new List<Uri>();
        public readonly List<string> Methods = new List<string>();
        public readonly List<string> Bodies = new List<string>();

        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            Uris.Add(request.RequestUri);
            Methods.Add(request.Method.Method);
            Bodies.Add(request.Content == null ? null : request.Content.ReadAsStringAsync().GetAwaiter().GetResult());
            if (Responses.Count == 0)
            {
                throw new HttpRequestException("Request failed for " + request.RequestUri);
            }

            return Task.FromResult(Responses.Dequeue());
        }
    }
}
'@
        }

        Mock -CommandName 'New-SqlServerUpdateHttpClient' -MockWith {
            [System.Net.Http.HttpClient]::new($mockHandler)
        }
    }

    BeforeEach {
        $mockHandler = [SqlServerDscTests.UpdateHttpHandler]::new()
    }

    Context 'When Windows PowerShell cannot load System.Net.Http' -Skip:($PSEdition -ne 'Desktop') {
        BeforeAll {
            Mock -CommandName Add-Type -ParameterFilter {
                $AssemblyName -contains 'System.Net.Http'
            } -MockWith {
                throw [System.IO.FileNotFoundException]::new('System.Net.Http assembly unavailable')
            }
        }

        It 'Should report a request failure before creating the HTTP client' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = {
                    Invoke-SqlServerUpdateWebRequest -Uri 'https://download.microsoft.com/package.exe'
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISSUWR0001,Invoke-SqlServerUpdateWebRequest'
            }

            Should-NotInvoke -CommandName 'New-SqlServerUpdateHttpClient'
        }
    }

    Context 'When requesting servicing data' {
        BeforeEach {
            $mockResponse = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::OK)
            $mockResponse.Content = [System.Net.Http.StringContent]::new('Microsoft release data')
            $mockHandler.Responses.Enqueue($mockResponse)
        }

        It 'Should pass through the response to a read request' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-SqlServerUpdateWebRequest -Uri 'https://www.catalog.update.microsoft.com/Search.aspx'

                $mockResult.Content | Should-Be 'Microsoft release data'
                $mockResult.RawContentStream.Position | Should-Be 0
                $mockResult.RawContentStream.Dispose()
            }

            $mockHandler.Methods | Should-BeCollection -Expected @('GET')
        }

        It 'Should send the supplied form data as a POST request' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-SqlServerUpdateWebRequest -Uri 'https://www.catalog.update.microsoft.com/DownloadDialog.aspx' -Body @{
                    updateIDs = 'fixture-id'
                }

                $mockResult.RawContentStream.Dispose()
            }

            $mockHandler.Methods | Should-BeCollection -Expected @('POST')
            $mockHandler.Bodies | Should-BeCollection -Expected @('updateIDs=fixture-id')
        }

        It 'Should skip writing an output file in a preview with Force' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'test-update.exe'
            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Invoke-SqlServerUpdateWebRequest -Uri 'https://download.microsoft.com/test-update.exe' -OutFile $MockFilePath -Force -WhatIf |
                    Should-BeNull
            }

            Should-NotInvoke -CommandName 'New-SqlServerUpdateHttpClient'
            Test-Path -LiteralPath $mockFilePath | Should-BeFalse
        }
    }

    Context 'When HTTPS redirects to another HTTPS endpoint' {
        It 'Should follow relative and absolute redirects and preserve the applicable request method' {
            $mockFirst = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::TemporaryRedirect)
            $mockFirst.Headers.Location = [System.Uri]::new('/second', [System.UriKind]::Relative)
            $mockHandler.Responses.Enqueue($mockFirst)
            $mockSecond = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::SeeOther)
            $mockSecond.Headers.Location = [System.Uri] 'https://downloads.example.com/final'
            $mockHandler.Responses.Enqueue($mockSecond)
            $mockFinal = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::OK)
            $mockFinal.Content = [System.Net.Http.StringContent]::new('Microsoft release data')
            $mockHandler.Responses.Enqueue($mockFinal)

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockResult = Invoke-SqlServerUpdateWebRequest -Uri 'https://example.com/start' -Body @{ updateIDs = 'fixture-id' }

                $mockResult.Content | Should-Be 'Microsoft release data'
                $mockResult.RawContentStream.Dispose()
            }

            $mockHandler.Uris.AbsoluteUri | Should-BeCollection -Expected @(
                'https://example.com/start'
                'https://example.com/second'
                'https://downloads.example.com/final'
            )
            $mockHandler.Methods | Should-BeCollection -Expected @('POST', 'POST', 'GET')
            $mockHandler.Bodies[1] | Should-Be 'updateIDs=fixture-id'
        }

        It 'Should write only the final response body to the output file' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'update.exe'
            $mockRedirect = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::Found)
            $mockRedirect.Headers.Location = [System.Uri] 'https://downloads.example.com/final'
            $mockRedirect.Content = [System.Net.Http.StringContent]::new('Redirect body')
            $mockHandler.Responses.Enqueue($mockRedirect)
            $mockFinal = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::OK)
            $mockFinal.Content = [System.Net.Http.ByteArrayContent]::new([System.Byte[]] @(4, 0, 3, 255))
            $mockHandler.Responses.Enqueue($mockFinal)

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Invoke-SqlServerUpdateWebRequest -Uri 'https://example.com/start' -OutFile $MockFilePath -Force |
                    Should-BeNull
            }

            [System.IO.File]::ReadAllBytes($mockFilePath) | Should-BeCollection -Expected @(4, 0, 3, 255)
        }
    }

    Context 'When a redirect chain ends in an HTTP destination' {
        It 'Should stop at the last HTTPS response without writing a file' {
            $mockFilePath = Join-Path -Path $TestDrive -ChildPath 'update.exe'
            $mockFirst = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::Found)
            $mockFirst.Headers.Location = [System.Uri] 'https://downloads.example.com/second'
            $mockHandler.Responses.Enqueue($mockFirst)
            $mockSecond = [System.Net.Http.HttpResponseMessage]::new([System.Net.HttpStatusCode]::Found)
            $mockSecond.Headers.Location = [System.Uri] 'http://downloads.example.com/final'
            $mockHandler.Responses.Enqueue($mockSecond)

            InModuleScope -Parameters @{ MockFilePath = $mockFilePath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = {
                    Invoke-SqlServerUpdateWebRequest -Uri 'https://example.com/start' -OutFile $MockFilePath -Force
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISSUWR0001,Invoke-SqlServerUpdateWebRequest'
            }

            $mockHandler.Uris.AbsoluteUri | Should-BeCollection -Expected @('https://example.com/start', 'https://downloads.example.com/second')
            Test-Path -LiteralPath $mockFilePath | Should-BeFalse
        }
    }

    Context 'When a request fails with a signed query in its error' {
        It 'Should report the host without exposing the signed query' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $mockError = {
                    Invoke-SqlServerUpdateWebRequest -Uri 'https://download.microsoft.com/package.exe?signature=do-not-log'
                } | Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'ISSUWR0001,Invoke-SqlServerUpdateWebRequest'

                $mockError.TargetObject | Should-Be 'download.microsoft.com'
                ($mockError.ToString() -like '*do-not-log*') | Should-BeFalse
            }
        }
    }
}
