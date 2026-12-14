$ErrorActionPreference = 'Stop'
$mockState = Join-Path (Split-Path -Parent $PSScriptRoot) '.local'
New-Item -ItemType Directory -Force $mockState | Out-Null
$mockOpenSsl = (Get-Command openssl -ErrorAction SilentlyContinue).Source
if (!$mockOpenSsl) { $mockOpenSsl = Join-Path $env:ProgramFiles 'Git\usr\bin\openssl.exe' }
& $mockOpenSsl req -x509 -newkey rsa:2048 -nodes -days 3 -subj '/CN=2FAuth Development Fixture' -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' -keyout (Join-Path $mockState 'mock-key.pem') -out (Join-Path $mockState 'mock-cert.pem')
if ($LASTEXITCODE) { throw 'Could not generate local fixture certificate.' }
