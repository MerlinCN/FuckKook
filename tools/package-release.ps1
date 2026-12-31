# Package StartKOOK.exe + KookClean/ into a ready-to-extract zip for KOOK root.
# NOTE: keep this file ASCII-only (Windows PowerShell 5.1 reads non-BOM files as ANSI).
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$BuildDir,
    [string]$Configuration = 'Release',
    [string]$PackageName = 'FuckKook-win-x64',
    [string]$OutputDir = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

if ($OutputDir -eq '') {
    $OutputDir = Join-Path $root 'dist'
}

$buildFull = (Resolve-Path -LiteralPath $BuildDir).Path
$configDir = Join-Path $buildFull $Configuration
$binDir = if (Test-Path -LiteralPath $configDir) { $configDir } else { $buildFull }

$dll = Join-Path $binDir 'version.dll'
$launcher = Join-Path $binDir 'StartKOOK.exe'
if (-not (Test-Path -LiteralPath $dll)) { throw "version.dll not found in $binDir" }
if (-not (Test-Path -LiteralPath $launcher)) { throw "StartKOOK.exe not found in $binDir" }

$config = Join-Path $root 'kook-adblock.txt'
if (-not (Test-Path -LiteralPath $config)) {
    $config = Join-Path $PSScriptRoot 'kook-adblock.txt'
}

$outFull = [System.IO.Path]::GetFullPath($OutputDir)
$staging = Join-Path $outFull $PackageName
if (Test-Path -LiteralPath $staging) {
    Remove-Item -LiteralPath $staging -Recurse -Force
}
$kookCleanDir = Join-Path $staging 'KookClean'
New-Item -ItemType Directory -Path $kookCleanDir -Force | Out-Null

Copy-Item -LiteralPath $launcher -Destination (Join-Path $staging 'StartKOOK.exe')
Copy-Item -LiteralPath $dll -Destination (Join-Path $kookCleanDir 'version.dll')
Copy-Item -LiteralPath $config -Destination (Join-Path $kookCleanDir 'kook-adblock.txt')

$zipPath = Join-Path $outFull ($PackageName + '.zip')
if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($staging, $zipPath, [System.IO.Compression.CompressionLevel]::Optimal, $false)
Remove-Item -LiteralPath $staging -Recurse -Force

$sha256 = [System.Security.Cryptography.SHA256]::Create()
try {
    $stream = [System.IO.File]::OpenRead($zipPath)
    try {
        $hashBytes = $sha256.ComputeHash($stream)
    } finally {
        $stream.Dispose()
    }
} finally {
    $sha256.Dispose()
}
$hash = ([System.BitConverter]::ToString($hashBytes)).Replace('-', '').ToLowerInvariant()
$shaPath = $zipPath + '.sha256'
[System.IO.File]::WriteAllText($shaPath, "$hash  $([System.IO.Path]::GetFileName($zipPath))`n", [System.Text.Encoding]::ASCII)

Write-Host "packaged: $zipPath"
Write-Host "sha256:   $hash"
