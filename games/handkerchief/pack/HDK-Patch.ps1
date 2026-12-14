<#
  Handkerchief Compatibility Pack - patcher / installer
  https://github.com/<your-account>/handkerchief-compat   (no game files are distributed)

  What it does (all reversible with -Uninstall):
    1. Verifies HDKWIN.EXE by byte signature (retail v1.0.0.1).
    2. Backs up HDKWIN.EXE -> HDKWIN.EXE.bak (once; never overwritten).
    3. Flips one byte to skip the "will not run on Windows NT" refusal
       (file offset 0x57810: 75 -> EB).
    4. Rewrites 20 asset-path strings from '../Hdkwin/...' to './...' so the game runs
       from a folder with any name (retail EXE only works from a folder named HDKWIN).
       Parts already applied are skipped; all checks pass before anything is written.
    5. Copies cnc-ddraw (ddraw.dll) and the tuned ddraw.ini next to the EXE.

  Usage:  powershell -ExecutionPolicy Bypass -File HDK-Patch.ps1 -GameDir "C:\Games\HDKWIN"
          add -Uninstall to revert, -SkipWrapper to only apply the EXE fix.
#>
[CmdletBinding()]
param(
    [string]$GameDir = (Get-Location).Path,
    [switch]$Uninstall,
    [switch]$SkipWrapper
)
$ErrorActionPreference = 'Stop'
# Defensive: strip stray quotes/trailing slashes from the path argument
$GameDir = $GameDir.Trim().Trim('"').TrimEnd('\','/')
$PackDir = $PSScriptRoot
$Exe     = Join-Path $GameDir 'HDKWIN.EXE'
$Backup  = "$Exe.bak"
$LogFile = Join-Path $GameDir 'hdk-compat.log'

function Log($msg) {
    $line = "{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Write-Host $line
    Add-Content -Path $LogFile -Value $line -Encoding UTF8
}

# --- patch definition -------------------------------------------------------
$PatchOffset = 0x57810
$SigOffset   = 0x57805
# cmp [ebp-4],2 / pop ecx / pop ecx / mov esi,4AA398h / (jne|jmp) +0C / push 6Ch / mov ecx,esi
$Signature   = [byte[]](0x83,0x7D,0xFC,0x02,0x59,0x59,0xBE,0x98,0xA3,0x4A,0x00,0x00,0x0C,0x6A,0x6C,0x8B,0xCE)
$WildcardIdx = 11          # the byte we patch
$Stock       = 0x75        # jne
$Patched     = 0xEB        # jmp
$WrapperFiles = @('ddraw.dll','ddraw.ini')

# --- path fix: original retail EXE loads assets from '../Hdkwin/...' so it only runs from a folder named HDKWIN.
# Rewrites those 20 path strings to './...' (same slot length, NUL-padded). Result verified byte-identical to a known-good EXE.
$PathFix = @(
    @(0x7AC80, '25732f48646b77696e2f557365722f5573657225302e32642e48444b00', '25732f557365722f5573657225302e32642e48444b0000000000000000'),
    @(0x7ACAC, '25732f48646b77696e2f53797374656d2f252e38732e48444b00', '25732f53797374656d2f252e38732e48444b0000000000000000'),
    @(0x7ACCC, '2e2e00', '2e0000'),
    @(0x7ACF0, '2e2e2f48646b77696e2f6269746d61702f48646b534b59253032642e424d5000', '2e2f6269746d61702f48646b534b59253032642e424d50000000000000000000'),
    @(0x88A20, '2e2e2f48646b77696e2f6269746d61702f48646b43485264302e424d5000', '2e2f6269746d61702f48646b43485264302e424d50000000000000000000'),
    @(0x88A44, '2e2e2f48646b77696e2f6269746d61702f48646b43485263302e424d5000', '2e2f6269746d61702f48646b43485263302e424d50000000000000000000'),
    @(0x88A68, '2e2e2f48646b77696e2f6269746d61702f48646b43485262302e424d5000', '2e2f6269746d61702f48646b43485262302e424d50000000000000000000'),
    @(0x88A8C, '2e2e2f48646b77696e2f6269746d61702f48646b43485261302e424d5000', '2e2f6269746d61702f48646b43485261302e424d50000000000000000000'),
    @(0x88AB0, '2e2e2f48646b77696e2f6269746d61702f48646b45464630302e424d5000', '2e2f6269746d61702f48646b45464630302e424d50000000000000000000'),
    @(0x88AD4, '2e2e2f48646b77696e2f6269746d61702f48646b4d415062302e424d5000', '2e2f6269746d61702f48646b4d415062302e424d50000000000000000000'),
    @(0x88AF8, '2e2e2f48646b77696e2f6269746d61702f48646b4d415061302e424d5000', '2e2f6269746d61702f48646b4d415061302e424d50000000000000000000'),
    @(0x88B1C, '2e2e2f48646b77696e2f6269746d61702f48646b4d504530302e424d5000', '2e2f6269746d61702f48646b4d504530302e424d50000000000000000000'),
    @(0x88B40, '2e2e2f48646b77696e2f6269746d61702f48646b53595330302e424d5000', '2e2f6269746d61702f48646b53595330302e424d50000000000000000000'),
    @(0x88B64, '2e2e2f48646b77696e2f6269746d61702f48646b434f4e30302e424d5000', '2e2f6269746d61702f48646b434f4e30302e424d50000000000000000000'),
    @(0x88B9C, '2e2e2f48646b77696e2f6269746d61702f48646b41534b2e424d5000', '2e2f6269746d61702f48646b41534b2e424d50000000000000000000'),
    @(0x88BC0, '2e2e2f48646b77696e2f6269746d61702f48646b4f5055532e424d5000', '2e2f6269746d61702f48646b4f5055532e424d50000000000000000000'),
    @(0x88BE4, '2e2e2f48646b77696e2f6269746d61702f48646b585349562e424d5000', '2e2f6269746d61702f48646b585349562e424d50000000000000000000'),
    @(0x88C08, '2e2e2f48646b77696e2f6269746d61702f48646b5449544c452e424d5000', '2e2f6269746d61702f48646b5449544c452e424d50000000000000000000'),
    @(0xA5220, '2e2e2f68646b77696e2f7761762f386269742f25732e77617600', '2e2f7761762f386269742f25732e776176000000000000000000'),
    @(0xA5240, '2e2e2f68646b77696e2f7761762f25732e77617600', '2e2f7761762f25732e776176000000000000000000')
)
function HexToBytes([string]$h) { $b = New-Object byte[] ($h.Length/2); for ($i=0; $i -lt $b.Length; $i++) { $b[$i] = [Convert]::ToByte($h.Substring($i*2,2),16) }; return ,$b }
function SliceEq([byte[]]$buf, [int]$off, [byte[]]$want) { for ($i=0; $i -lt $want.Length; $i++) { if ($buf[$off+$i] -ne $want[$i]) { return $false } }; return $true }

if (-not (Test-Path $Exe)) { throw "HDKWIN.EXE not found in '$GameDir'. Pass -GameDir pointing at your HDKWIN folder." }
Log "=== Handkerchief Compatibility Pack: $(if($Uninstall){'UNINSTALL'}else{'INSTALL'}) in $GameDir ==="

# --- uninstall --------------------------------------------------------------
if ($Uninstall) {
    if (Test-Path $Backup) {
        Copy-Item $Backup $Exe -Force
        Log "Restored HDKWIN.EXE from backup (backup kept: $Backup)"
    } else { Log "No backup found; EXE left unchanged" }
    foreach ($f in $WrapperFiles) {
        $p = Join-Path $GameDir $f
        if (Test-Path $p) { Remove-Item $p -Force; Log "Removed $f" }
    }
    $sh = Join-Path $GameDir 'Shaders'
    if (Test-Path (Join-Path $sh '.hdk-compat')) { Remove-Item $sh -Recurse -Force; Log "Removed Shaders\" }
    Log "Uninstall complete."
    return
}

# --- verify + patch EXE -----------------------------------------------------
$bytes = [System.IO.File]::ReadAllBytes($Exe)
Log ("HDKWIN.EXE size {0} bytes, SHA-256 {1}" -f $bytes.Length, (Get-FileHash $Exe -Algorithm SHA256).Hash)
if ($bytes.Length -ne 803328) { throw "Unexpected EXE size ($($bytes.Length)). Only retail v1.0.0.1 (803,328 bytes) is supported." }
for ($i = 0; $i -lt $Signature.Length; $i++) {
    if ($i -eq $WildcardIdx) { continue }
    if ($bytes[$SigOffset + $i] -ne $Signature[$i]) {
        throw ("Signature mismatch at 0x{0:X}. This EXE is a different version; nothing was changed." -f ($SigOffset + $i))
    }
}
# Plan every change first; write only if all checks pass.
$changes = @()
$cur = $bytes[$PatchOffset]
if ($cur -eq $Patched) { Log "NT check already disabled (byte 0xEB)" }
elseif ($cur -eq $Stock) { $changes += ,@($PatchOffset, [byte[]]@($Stock), [byte[]]@($Patched), 'NT check 75 -> EB') }
else { throw ("Unexpected byte 0x{0:X2} at 0x{1:X}; nothing was changed." -f $cur, $PatchOffset) }

$pfDone = 0; $pfTodo = 0
foreach ($e in $PathFix) {
    $off = [int]$e[0]; $old = HexToBytes $e[1]; $new = HexToBytes $e[2]
    if (SliceEq $bytes $off $new) { $pfDone++ }
    elseif (SliceEq $bytes $off $old) { $pfTodo++; $changes += ,@($off, $old, $new, ('path string at 0x{0:X}' -f $off)) }
    else { throw ("Path string at 0x{0:X} doesn't match the known original or fixed bytes; nothing was changed." -f $off) }
}
if ($pfTodo -eq 0) { Log "Asset paths already folder-independent ($pfDone/$($PathFix.Count))" }

if ($changes.Count -eq 0) {
    Log "EXE already fully patched; not modified"
} else {
    if (-not (Test-Path $Backup)) { Copy-Item $Exe $Backup; Log "Backup written: $Backup" }
    foreach ($c in $changes) { $n = $c[2]; for ($i = 0; $i -lt $n.Length; $i++) { $bytes[$c[0] + $i] = $n[$i] } }
    [System.IO.File]::WriteAllBytes($Exe, $bytes)
    if ($cur -eq $Stock) { Log ("Patched offset 0x{0:X}: 75 -> EB (skip Windows NT refusal)" -f $PatchOffset) }
    if ($pfTodo -gt 0) { Log "Rewrote $pfTodo asset-path strings '../Hdkwin/' -> './' (game now runs from any folder name)" }
    Log ("Patched EXE SHA-256 {0}" -f (Get-FileHash $Exe -Algorithm SHA256).Hash)
}

# --- DirectDraw wrapper -----------------------------------------------------
$SameDir = ((Resolve-Path $PackDir).Path.TrimEnd('\') -ieq (Resolve-Path $GameDir).Path.TrimEnd('\'))
if (-not $SkipWrapper -and $SameDir) {
    # Pack was copied straight into the game folder: files are already in place.
    foreach ($f in $WrapperFiles) {
        if (-not (Test-Path (Join-Path $GameDir $f))) { throw "$f missing from the game folder." }
        Log "$f already in game folder"
    }
} elseif (-not $SkipWrapper) {
    foreach ($f in $WrapperFiles) {
        $dst = Join-Path $GameDir $f
        if ((Test-Path $dst) -and $f -eq 'ddraw.ini') {
            Copy-Item $dst "$dst.old" -Force; Log "Existing ddraw.ini saved as ddraw.ini.old"
        }
        Copy-Item (Join-Path $PackDir $f) $dst -Force
        Log "Installed $f"
    }
}
# Shaders are not shipped (GDI renderer ignores them; GPU renderers black-screen with this game).
# Uninstall still removes a Shaders\ folder that an older pack version installed (marker file).

# --- Windows 98 compatibility flag is NOT needed (byte patch covers it); keep HKCU clean.
Log "Install complete. Launch HDKWIN.EXE from the game folder."
