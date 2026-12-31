# Builds the three plugins from plugins-source\ and runs their tests.
#
#   .\tools\build-plugins.ps1                      into build\plugins
#   .\tools\build-plugins.ps1 -Plugin gear         only one: core, gear or ui
#   .\tools\build-plugins.ps1 -Installer           copies the result to plugins\ as well, where the launcher takes it from
#
# Needs Visual Studio Build Tools (C++), Rust and the VISE developer SDK (-Sdk <folder with include\>, or VCPDFR_VISE_SDK).
param(
    [ValidateSet("core", "gear", "ui", "all")][string]$Plugin = "all",
    [switch]$Installer,
    [string]$Sdk = $env:VCPDFR_VISE_SDK
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "build\plugins"
New-Item -ItemType Directory -Path $out -Force | Out-Null

function Import-VcVars {
    if (Get-Command cl.exe -ErrorAction SilentlyContinue) { return }
    $bat = @(Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\*\VC\Auxiliary\Build\vcvars64.bat",
        "$env:ProgramFiles\Microsoft Visual Studio\*\*\VC\Auxiliary\Build\vcvars64.bat" -ErrorAction SilentlyContinue) | Select-Object -Last 1
    if (-not $bat) { throw "Visual Studio Build Tools (C++) not found" }
    cmd.exe /d /c "`"$($bat.FullName)`" >nul 2>nul && set" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') { Set-Item -LiteralPath "env:$($Matches[1])" -Value $Matches[2] }
    }
}

function Save-Result([string]$built, [string]$name) {
    $target = Join-Path $out $name
    Copy-Item -LiteralPath $built $target -Force
    # the name of the Windows account must not leave in a public file
    $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($target))
    if ($text.IndexOf("\Users\$env:USERNAME", [StringComparison]::OrdinalIgnoreCase) -ge 0) { throw "$name holds the path of your user folder: do not share it" }
    if ($Installer) {
        New-Item -ItemType Directory -Path (Join-Path $root "plugins") -Force | Out-Null
        Copy-Item -LiteralPath $target (Join-Path $root "plugins\$name") -Force
    }
    "{0}  {1:N0} bytes  sha256 {2}" -f $name, (Get-Item $target).Length, (Get-FileHash $target -Algorithm SHA256).Hash.ToLower()
}

function Invoke-Tool([string]$what, [scriptblock]$run) {
    $ErrorActionPreference = "Continue" # cl and cargo talk on stderr
    & $run 2>&1 | ForEach-Object { "$_" } | Write-Host
    if ($LASTEXITCODE -ne 0) { throw "$what failed" }
}

if ($Plugin -in "gear", "all") {
    if (-not $Sdk -or -not (Test-Path (Join-Path $Sdk "include\vise.hpp"))) { throw "VISE SDK not found: '$Sdk'" }
    Import-VcVars
    $obj = Join-Path $root "build\obj-gear"
    New-Item -ItemType Directory -Path $obj -Force | Out-Null
    $src = Join-Path $root "plugins-source\vcpdfr_gear"
    $flags = "/nologo", "/std:c++20", "/EHsc", "/O2", "/MT", "/W4", "/permissive-", "/utf-8", "/I", "$Sdk\include"
    Push-Location $obj # cl hands paths with spaces badly to the linker
    try {
        Invoke-Tool "vcpdfr_gear" { cl.exe @flags /LD "$src\src\main.cpp" "$src\src\game.cpp" /link /OUT:vcpdfr_gear.asi }
        Invoke-Tool "the build of message_test" { cl.exe @flags "$src\tests\message_test.cpp" /Fe:message_test.exe }
        Invoke-Tool "message_test" { .\message_test.exe }
        Invoke-Tool "the build of own_body_test" { cl.exe @flags "$src\tests\own_body_test.cpp" "$src\src\game.cpp" /Fe:own_body_test.exe }
        Invoke-Tool "own_body_test" { .\own_body_test.exe }
    } finally { Pop-Location }
    Save-Result "$obj\vcpdfr_gear.asi" "vcpdfr_gear.asi"
}

foreach ($p in @("core", "ui") | Where-Object { $Plugin -in $_, "all" }) {
    if (-not (Get-Command cargo.exe -ErrorAction SilentlyContinue)) { throw "Rust not found (https://rustup.rs)" }
    $env:RUSTFLAGS = "-C target-feature=+crt-static --remap-path-prefix=$env:USERPROFILE=u"
    $env:CARGO_TARGET_DIR = Join-Path $root "build\cargo-$p"
    $manifest = Join-Path $root "plugins-source\vcpdfr_$p\Cargo.toml"
    if ($p -eq "core") { Invoke-Tool "the tests of vcpdfr_core" { cargo.exe test --release --locked --manifest-path $manifest } }
    Invoke-Tool "vcpdfr_$p" { cargo.exe build --release --locked --manifest-path $manifest }
    Save-Result (Join-Path $env:CARGO_TARGET_DIR "release\vcpdfr_$p.dll") "vcpdfr_$p.asi"
}
