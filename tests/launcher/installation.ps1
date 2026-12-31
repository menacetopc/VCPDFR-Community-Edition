# Vraies installations dans des dossiers jetables, avec le launcher compile (installer\build-installer.ps1).
# Run: powershell -File tests\launcher\installation.ps1
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$exe = Join-Path $root "VCPDFR-Launcher.exe"
if (-not (Test-Path $exe)) { throw "Compilez d'abord le launcher : installer\build-installer.ps1" }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$base = Join-Path ([IO.Path]::GetTempPath()) ("ld-install-" + [Guid]::NewGuid().ToString("N"))
$version = (Get-Content (Join-Path $root "mods.json") -Raw | ConvertFrom-Json).version
$script:bad = 0
function Is($what, $got, $want) { if ("$got" -ne "$want") { $script:bad++; "ECHEC  $what : '$got' au lieu de '$want'" } else { "ok     $what" } }
function Launch([string]$target) {
    $tmp = Join-Path $base ([Guid]::NewGuid().ToString("N")); New-Item -ItemType Directory $tmp | Out-Null
    $i = New-Object Diagnostics.ProcessStartInfo $exe, "-Target `"$target`""
    $i.UseShellExecute = $false
    $i.EnvironmentVariables["TEMP"] = $tmp; $i.EnvironmentVariables["TMP"] = $tmp
    $i.EnvironmentVariables["PSExecutionPolicyPreference"] = "Restricted" # Windows par defaut
    [pscustomobject]@{ Target = $target; Log = (Join-Path $tmp "vcpdfr-installer.log"); Process = [Diagnostics.Process]::Start($i) }
}
function Done($run) { if (-not $run.Process.WaitForExit(240000)) { $run.Process.Kill(); throw "toujours ouvert : $($run.Target)" }; $run.Process.ExitCode }
$lock = $null; $acl = $null
try {
    # 1. aucun VISE, chemin avec accents et espaces
    $neuf = Join-Path $base "Jeux $([char]0xE9)t$([char]0xE9) (GTA) 6"; New-Item -ItemType Directory $neuf | Out-Null
    [IO.File]::WriteAllText("$neuf\vodka.exe", "MZ")

    # 2. VISE deja la, pose a la main (sans fichier de version), et sa mise a jour impossible : une DLL verrouillee
    $deja = Join-Path $base "deja"
    [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $root "installer\vise-bundle.zip"), (Join-Path $base "zip"))
    Move-Item (Get-ChildItem (Join-Path $base "zip") -Directory)[0].FullName $deja
    [IO.File]::WriteAllText("$deja\vodka.exe", "MZ")
    Remove-Item "$deja\vise-bundle.json", "$deja\Install-VISE.*"
    $accent = "; clavier de L$([char]0xE9)o"
    [IO.File]::WriteAllText("$deja\vise.ini", "[vise]`r`n$accent`r`n", (New-Object Text.UTF8Encoding $false))
    New-Item -ItemType Directory "$deja\scripts\.data" | Out-Null
    [IO.File]::WriteAllText("$deja\scripts\.data\vcpdfr.json", '{"xp":1234,"keyboard_layout":"qwerty"}')
    New-Item -ItemType Directory "$deja\scripts\lib\vcpdfr_custom" -Force | Out-Null
    [IO.File]::WriteAllText("$deja\scripts\lib\vcpdfr_custom\settings.luau", "-- a moi")
    $lock = [IO.File]::Open("$deja\vise_core.dll", "Open", "Read", "Read")

    # 3. la copie du mod s'arrete en route : lib refuse les nouveaux dossiers
    $coupe = Join-Path $base "coupe"; Copy-Item $deja $coupe -Recurse
    [IO.Compression.ZipFile]::OpenRead((Join-Path $root "installer\vise-bundle.zip")) | ForEach-Object {
        $e = $_.Entries | Where-Object { $_.Name -eq "vise-bundle.json" } | Select-Object -First 1
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e, "$coupe\vise-bundle.json"); $_.Dispose() }
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $rule = New-Object Security.AccessControl.FileSystemAccessRule($me, "CreateDirectories", "None", "None", "Deny")
    $acl = Get-Acl "$coupe\scripts\lib"; $acl.AddAccessRule($rule); Set-Acl "$coupe\scripts\lib" $acl

    # 4. Leonida Dispatch est installe : la carriere suit, ses scripts et ses plugins partent
    $ancien = Join-Path $base "ancien"
    New-Item -ItemType Directory "$ancien\scripts\.data", "$ancien\scripts\lib\leonida_dispatch", "$ancien\plugins" | Out-Null
    [IO.File]::WriteAllText("$ancien\vodka.exe", "MZ")
    [IO.File]::WriteAllText("$ancien\scripts\leonida_dispatch.luau", "-- ancien")
    [IO.File]::WriteAllText("$ancien\scripts\.data\leonida_dispatch.json", '{"xp":4321}')
    foreach ($n in "leonida_native", "leonida_rs", "leonida_fr_swat", "leonida_ui", "autre_mod") { [IO.File]::WriteAllText("$ancien\plugins\$n.asi", "MZ") }

    $a = Launch $neuf; $b = Launch $deja; $c = Launch $coupe; $d = Launch $ancien
    Is "sans VISE, Windows par defaut : installe" (Done $a) 0
    Is "sans VISE : chargeur en place" (Test-Path "$neuf\xinput1_4.dll") $true
    Is "sans VISE : version ecrite" (Get-Content "$neuf\scripts\vcpdfr\vcpdfr-version.txt" -ErrorAction SilentlyContinue) $version
    Is "sans VISE : modules" (Test-Path "$neuf\scripts\lib\vcpdfr\technique\store.luau") $true
    Is "VISE deja la, mise a jour impossible : mod installe quand meme" (Done $b) 0
    Is "VISE deja la : version ecrite" (Get-Content "$deja\scripts\vcpdfr\vcpdfr-version.txt" -ErrorAction SilentlyContinue) $version
    Is "vise.ini : accents gardes" ([IO.File]::ReadAllText("$deja\vise.ini").Contains($accent)) $true
    Is "carriere gardee" ([IO.File]::ReadAllText("$deja\scripts\.data\vcpdfr.json") -match '"xp":\s*1234') $true
    Is "installation coupee : echec annonce" (Done $c) 1
    Is "installation coupee : pas de version" (Test-Path "$coupe\scripts\vcpdfr\vcpdfr-version.txt") $false
    Is "Leonida Dispatch : installe" (Done $d) 0
    Is "Leonida Dispatch : carriere reprise" ([IO.File]::ReadAllText("$ancien\scripts\.data\vcpdfr.json") -match '"xp":\s*4321') $true
    Is "Leonida Dispatch : ancien script parti" ((Test-Path "$ancien\scripts\leonida_dispatch.luau") -or (Test-Path "$ancien\scripts\lib\leonida_dispatch")) $false
    Is "Leonida Dispatch : anciens plugins partis" (@(Get-ChildItem "$ancien\plugins\leonida_*.asi").Count) 0
    Is "reglages personnels crees" (Test-Path "$ancien\scripts\lib\vcpdfr_custom\settings.luau") $true
    Is "dossier des plugins cree" (Test-Path "$ancien\scripts\lib\vcpdfr_plugins") $true
    Is "reglages personnels gardes" ([IO.File]::ReadAllText("$deja\scripts\lib\vcpdfr_custom\settings.luau")) "-- a moi"
    Is "nouveaux plugins" (@(Get-ChildItem "$ancien\plugins\vcpdfr_*.asi").Count) 3
    Is "plugin d'un autre mod garde" (Test-Path "$ancien\plugins\autre_mod.asi") $true
    if ($script:bad) { foreach ($r in $a, $b, $c, $d) { "--- $($r.Target)"; Get-Content $r.Log -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -Last 15 } }
}
finally {
    if ($lock) { $lock.Dispose() }
    if ($acl) { [void]$acl.RemoveAccessRule($rule); Set-Acl "$coupe\scripts\lib" $acl }
    if (Test-Path $base) { Remove-Item -LiteralPath $base -Recurse -Force }
}
if ($script:bad) { "$script:bad echec(s)"; exit 1 }
"installations bien verifiees"
