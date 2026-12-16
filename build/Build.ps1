#!/usr/bin/env pwsh
# SPDX-License-Identifier: MIT OR LGPL-2.1-or-later OR GPL-2.0-or-later
<#
.SYNOPSIS
Builds the module into out/ExponentialCMS: the script files of src/ExponentialCMS, the license texts, and in lib/
the .NET client ExponentialCMS.Client (the version in CLIENT_VERSION, from nuget.org) with its netstandard2.0
dependencies. Needs the .NET SDK (8 or later). Runs in GitHub Actions.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Path $PSScriptRoot -Parent
$out = Join-Path -Path $root -ChildPath 'out'
$module = Join-Path -Path $out -ChildPath 'ExponentialCMS'
$deps = Join-Path -Path $out -ChildPath 'deps'

$version = (Get-Content -Path (Join-Path -Path $root -ChildPath 'VERSION') -Raw).Trim()
$manifest = Import-PowerShellDataFile -Path (Join-Path -Path $root -ChildPath 'src/ExponentialCMS/ExponentialCMS.psd1')
if ($manifest.ModuleVersion -ne $version) {
    throw "ModuleVersion $($manifest.ModuleVersion) of the manifest is not VERSION $version."
}

if (Test-Path -Path $out) {
    Remove-Item -Path $out -Recurse -Force
}
& dotnet build (Join-Path -Path $PSScriptRoot -ChildPath 'ModuleDeps') -c Release -o $deps
if ($LASTEXITCODE -ne 0) {
    throw "dotnet build failed ($LASTEXITCODE)."
}

Copy-Item -Path (Join-Path -Path $root -ChildPath 'src/ExponentialCMS') -Destination $module -Recurse
$lib = New-Item -Path (Join-Path -Path $module -ChildPath 'lib') -ItemType Directory
Get-ChildItem -Path $deps -Filter '*.dll' | Where-Object { $_.Name -ne 'ModuleDeps.dll' } | Copy-Item -Destination $lib
foreach ($file in @('LICENSING.md', 'LICENSE-MIT', 'LICENSE-LGPL-2.1-or-later', 'LICENSE-GPL-2.0-or-later', 'README.md', 'CHANGELOG.md')) {
    Copy-Item -Path (Join-Path -Path $root -ChildPath $file) -Destination $module
}

Get-ChildItem -Path $module -Recurse -File | ForEach-Object { $_.FullName.Substring($module.Length + 1) } | Sort-Object
Write-Output "PASS built ExponentialCMS $version in $module"
