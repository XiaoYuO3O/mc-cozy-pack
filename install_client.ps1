<#
.SYNOPSIS
  Cozy Farmer's Delight 1.20.1 one-shot client installer (Windows PowerShell 5.1+ / PowerShell 7).

.DESCRIPTION
  1. Checks the official Minecraft Launcher has been opened once (.minecraft\launcher_profiles.json).
  2. Downloads every mod listed in mods.lock.json from the official Modrinth CDN (fork jars ship in .\mods)
     and verifies each SHA-1 BEFORE touching the player's existing mods.
  3. Installs Forge 1.20.1-47.4.28 (skipped if already installed). Any Java works for the Forge installer:
     the launcher's bundled Java is reused, a portable JRE 17 is downloaded only as a last resort.
  4. Backs up old .minecraft\mods\*.jar to mods_backup_<time>, then installs the new set
     (automatic rollback if anything fails half-way).
  5. Gives the 'forge' launcher profile a RAM setting that fits this PC and (optionally) adds the server
     to the multiplayer list.

.PARAMETER ServerAddress
  Host:port (or IP) of the Cozy server, e.g. 192.168.1.23 or 192.168.1.23:25565. Optional.
.PARAMETER MinecraftDir
  Defaults to %APPDATA%\.minecraft.
.PARAMETER JavaPath
  Optional explicit java executable used to run the Forge installer.
.PARAMETER SkipForge
  Skip the Forge installer step (testing only).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install_client.ps1 -ServerAddress 192.168.1.23
#>
[CmdletBinding()]
param(
  [string]$ServerAddress = "",
  [string]$MinecraftDir = "",
  [string]$JavaPath = "",
  [switch]$SkipForge
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is ~10x faster without the progress bar on 5.1
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $MinecraftDir) { $MinecraftDir = Join-Path $env:APPDATA ".minecraft" }
$mcDir = $MinecraftDir
$modsDest = Join-Path $mcDir "mods"
$cacheDir = Join-Path $repoRoot ".cache"
$cacheMods = Join-Path $cacheDir "mods"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Get-Sha1([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA1).Hash.ToLowerInvariant()
}

function Save-Download([string]$Url, [string]$OutFile) {
  $tmp = "$OutFile.part"
  for ($i = 1; $i -le 3; $i++) {
    try {
      Invoke-WebRequest -Uri $Url -OutFile $tmp -UseBasicParsing -TimeoutSec 120
      Move-Item -LiteralPath $tmp -Destination $OutFile -Force
      return
    } catch {
      if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
      if ($i -eq 3) { throw "Download failed after 3 tries: $Url ($($_.Exception.Message))" }
      Start-Sleep -Seconds (2 * $i)
    }
  }
}

# ---------------------------------------------------------------------------
Write-Host "=== 1. Checking Minecraft Launcher data ===" -ForegroundColor Cyan
if (-not (Test-Path -LiteralPath (Join-Path $mcDir "launcher_profiles.json"))) {
  throw "launcher_profiles.json not found in $mcDir. Open the official Minecraft Launcher once, log in, then run this again."
}

$lockPath = Join-Path $repoRoot "mods.lock.json"
$lock = [System.IO.File]::ReadAllText($lockPath, $utf8NoBom) | ConvertFrom-Json
$forgeVer = $lock.forge_full_version
$forgeProfileId = "$($lock.minecraft_version)-forge-$($lock.forge_version)"
if (-not $ServerAddress -and $lock.server_address) { $ServerAddress = [string]$lock.server_address }

# ---------------------------------------------------------------------------
Write-Host "=== 2. Downloading & verifying $(@($lock.mods).Count) mods (old mods NOT touched yet) ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $cacheMods | Out-Null
$staged = @()
foreach ($m in $lock.mods) {
  if ($m.local) {
    $src = Join-Path $repoRoot $m.local
  } else {
    $src = Join-Path $cacheMods $m.file
    if (-not ((Test-Path -LiteralPath $src) -and ((Get-Sha1 $src) -eq $m.sha1))) {
      Write-Host "  downloading $($m.file)"
      Save-Download -Url $m.url -OutFile $src
    }
  }
  if (-not (Test-Path -LiteralPath $src)) { throw "Missing mod file: $src" }
  $actual = Get-Sha1 $src
  if ($actual -ne $m.sha1) {
    Remove-Item -LiteralPath $src -Force -ErrorAction SilentlyContinue
    throw "SHA-1 mismatch for $($m.file) (expected $($m.sha1), got $actual). Re-run the installer."
  }
  $staged += Get-Item -LiteralPath $src
}
if ($staged.Count -eq 0) { throw "mods.lock.json lists no mods - refusing to touch your existing mods." }
Write-Host "All $($staged.Count) mods verified." -ForegroundColor Green

# ---------------------------------------------------------------------------
Write-Host "=== 3. Installing Forge $forgeVer ===" -ForegroundColor Cyan
$forgeJson = Join-Path $mcDir "versions\$forgeProfileId\$forgeProfileId.json"
if ($SkipForge) {
  Write-Host "Skipped (-SkipForge)."
} elseif (Test-Path -LiteralPath $forgeJson) {
  Write-Host "Forge $forgeVer already installed - skipping."
} else {
  $java = $JavaPath
  if (-not $java) {
    # Any Java 8+ can run the Forge installer. Reuse the launcher's bundled runtime when possible.
    $runtimeRoots = @(
      (Join-Path $mcDir "runtime"),
      (Join-Path ${env:ProgramFiles(x86)} "Minecraft Launcher\runtime"),
      (Join-Path $env:ProgramFiles "Minecraft Launcher\runtime"),
      (Join-Path $env:LOCALAPPDATA "Packages\Microsoft.4297127D64EC6_8wekyb3d8bbwe\LocalCache\Local\runtime"),
      (Join-Path $cacheDir "jre17")
    )
    foreach ($root in $runtimeRoots) {
      if ($root -and (Test-Path -LiteralPath $root)) {
        $hit = Get-ChildItem -LiteralPath $root -Recurse -Filter "java.exe" -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { $java = $hit.FullName; break }
      }
    }
  }
  if (-not $java) {
    $sysJava = Get-Command java -ErrorAction SilentlyContinue
    if ($sysJava) { $java = $sysJava.Source }
  }
  if (-not $java) {
    Write-Host "No Java found - downloading portable Temurin JRE 17 (~45 MB)..."
    $jreZip = Join-Path $cacheDir "jre17.zip"
    Save-Download -Url "https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jre/hotspot/normal/eclipse" -OutFile $jreZip
    Expand-Archive -LiteralPath $jreZip -DestinationPath (Join-Path $cacheDir "jre17") -Force
    Remove-Item -LiteralPath $jreZip -Force
    $java = (Get-ChildItem -LiteralPath (Join-Path $cacheDir "jre17") -Recurse -Filter "java.exe" -File | Select-Object -First 1).FullName
  }
  Write-Host "Using Java: $java"

  $installerPath = Join-Path $cacheDir "forge-$forgeVer-installer.jar"
  if (-not (Test-Path -LiteralPath $installerPath)) {
    Save-Download -Url "https://maven.minecraftforge.net/net/minecraftforge/forge/$forgeVer/forge-$forgeVer-installer.jar" -OutFile $installerPath
  }
  # stdout only (no 2>&1): on Windows PowerShell 5.1 redirected stderr + 'Stop' would abort on harmless warnings.
  & $java -jar $installerPath --installClient $mcDir | Select-Object -Last 3 | ForEach-Object { Write-Host "  $_" }
  if ($LASTEXITCODE -ne 0) {
    Remove-Item -LiteralPath $installerPath -Force -ErrorAction SilentlyContinue   # may be a broken download
    throw "Forge installer failed (exit code $LASTEXITCODE). Your old mods were NOT touched."
  }
  if (-not (Test-Path -LiteralPath $forgeJson)) {
    throw "Forge installer finished but $forgeJson is missing. Your old mods were NOT touched."
  }
}

# ---------------------------------------------------------------------------
Write-Host "=== 4. Backing up & cleaning old mods (prevents duplicate-version crashes) ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $modsDest | Out-Null
$backupDir = $null
# -Force also lists hidden jars, so nothing stale is left behind for Forge to load.
$existingJars = @(Get-ChildItem -LiteralPath $modsDest -Filter "*.jar" -File -Force -ErrorAction SilentlyContinue)
if ($existingJars.Count -gt 0) {
  $backupDir = Join-Path $mcDir ("mods_backup_" + (Get-Date -Format "yyyyMMdd_HHmmss_fff"))
  New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
  try {
    $existingJars | Move-Item -Destination $backupDir -Force
  } catch {
    $err = $_.Exception.Message
    Write-Warning "Backup failed (is Minecraft still running?). Old mods are being restored from: $backupDir"
    Get-ChildItem -LiteralPath $backupDir -Filter "*.jar" -File -Force | Move-Item -Destination $modsDest -Force
    throw "Failed to back up old mods: $err"
  }
  Write-Host "Backed up $($existingJars.Count) old mod(s) to $backupDir" -ForegroundColor Yellow
} else {
  Write-Host "No old mods found in $modsDest."
}

# ---------------------------------------------------------------------------
Write-Host "=== 5. Installing Cozy mods ===" -ForegroundColor Cyan
try {
  $staged | Copy-Item -Destination $modsDest -Force
} catch {
  $err = $_.Exception.Message
  if ($backupDir) { Write-Warning "Copy failed. Rolling back; your old mods are in: $backupDir" }
  foreach ($jar in $staged) {
    $copied = Join-Path $modsDest $jar.Name
    if (Test-Path -LiteralPath $copied -PathType Leaf) { Remove-Item -LiteralPath $copied -Force }
  }
  if ($backupDir) {
    Get-ChildItem -LiteralPath $backupDir -Filter "*.jar" -File -Force | Move-Item -Destination $modsDest -Force
  }
  throw "Failed to install new mods: $err"
}
$installedCount = @(Get-ChildItem -LiteralPath $modsDest -Filter '*.jar' -File).Count
Write-Host "Installed $installedCount mods to $modsDest" -ForegroundColor Green

# ---------------------------------------------------------------------------
# Cosmetic extras: failures here only warn - the game and server connection still work without them.
Write-Host "=== 5b. Resource packs (seamless glass, zh_tw strings) & default settings ===" -ForegroundColor Cyan
try {
  $rpDir = Join-Path $mcDir "resourcepacks"
  New-Item -ItemType Directory -Force -Path $rpDir | Out-Null
  $enable = @()
  foreach ($rp in @($lock.resource_packs)) {
    if (-not $rp) { continue }
    $dest = Join-Path $rpDir $rp.file
    if ($rp.local) {
      $src = Join-Path $repoRoot $rp.local
    } else {
      $src = Join-Path $cacheDir $rp.file
      if (-not ((Test-Path -LiteralPath $src) -and ((Get-Sha1 $src) -eq $rp.sha1))) {
        Write-Host "  downloading $($rp.file)"
        Save-Download -Url $rp.url -OutFile $src
      }
    }
    if ((Get-Sha1 $src) -ne $rp.sha1) { throw "SHA-1 mismatch for resource pack $($rp.file)" }
    Copy-Item -LiteralPath $src -Destination $dest -Force
    if ($rp.enable) { $enable += "file/$($rp.file)" }
    Write-Host "  $($rp.name) -> $dest"
  }

  # Turn the packs on in options.txt (keeps every other setting and the player's own packs).
  if ($enable.Count -gt 0) {
    $optPath = Join-Path $mcDir "options.txt"
    $lines = @()
    if (Test-Path -LiteralPath $optPath) {
      $lines = @([System.IO.File]::ReadAllLines($optPath, $utf8NoBom))
      Copy-Item -LiteralPath $optPath -Destination "$optPath.cozy.bak" -Force
    }
    $packs = @("vanilla", "mod_resources")
    $idx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
      if ($lines[$i].StartsWith("resourcePacks:")) {
        $idx = $i
        # PowerShell 5.1 emits a JSON array as ONE object; re-pipe it so it is enumerated on 5.1 and 7.
        try { $packs = @(($lines[$i].Substring(14) | ConvertFrom-Json) | ForEach-Object { [string]$_ }) } catch { }
      }
    }
    foreach ($p in $enable) { if ($packs -notcontains $p) { $packs += $p } }
    $quoted = $packs | ForEach-Object { '"' + ($_ -replace '\\', '\\' -replace '"', '\"') + '"' }
    $newLine = "resourcePacks:[" + ($quoted -join ",") + "]"
    if ($idx -ge 0) { $lines[$idx] = $newLine } else { $lines += $newLine }
    # Unbind Oculus/Iris shader reload key (default 'R') so it never clashes with JEI / Ore Excavation.
    $irisIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
      if ($lines[$i].StartsWith("key_iris.keybind.reload:")) { $irisIdx = $i; break }
    }
    if ($irisIdx -ge 0) {
      if ($lines[$irisIdx] -eq "key_iris.keybind.reload:key.keyboard.r") {
        $lines[$irisIdx] = "key_iris.keybind.reload:key.keyboard.unknown"
      }
    } else {
      $lines += "key_iris.keybind.reload:key.keyboard.unknown"
    }
    [System.IO.File]::WriteAllLines($optPath, [string[]]$lines, $utf8NoBom)
    Write-Host "  Enabled $($enable.Count) resource pack(s) in options.txt"
  }

  # First-install defaults only: a player's existing config is never overwritten.
  foreach ($c in @($lock.client_configs)) {
    if (-not $c) { continue }
    $dest = Join-Path $mcDir $c.file
    if (Test-Path -LiteralPath $dest) {
      Write-Host "  $($c.file) already exists - keeping your settings."
    } else {
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
      Copy-Item -LiteralPath (Join-Path $repoRoot $c.local) -Destination $dest
      Write-Host "  Default settings -> $($c.file)"
    }
  }
} catch {
  Write-Warning "Resource packs / default settings skipped ($($_.Exception.Message)). The game still works; glass may show seams."
}

# ---------------------------------------------------------------------------
Write-Host "=== 6. Setting launcher profile RAM ===" -ForegroundColor Cyan
$ramGb = 0
try { $ramGb = [math]::Floor((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB) } catch { }
if ($ramGb -ge 14) { $xmx = "6G" } elseif ($ramGb -ge 10) { $xmx = "5G" } else { $xmx = "4G" }
$javaArgs = "-Xmx$xmx -XX:+UseG1GC -XX:+UnlockExperimentalVMOptions -XX:G1NewSizePercent=20 -XX:G1ReservePercent=20 -XX:MaxGCPauseMillis=50 -XX:G1HeapRegionSize=32M"
try {
  $lpPath = Join-Path $mcDir "launcher_profiles.json"
  $lp = [System.IO.File]::ReadAllText($lpPath, $utf8NoBom) | ConvertFrom-Json
  $forgeProfile = $null
  foreach ($p in $lp.profiles.PSObject.Properties) {
    if ($p.Value.lastVersionId -eq $forgeProfileId) { $forgeProfile = $p.Value; break }
  }
  if ($forgeProfile) {
    $forgeProfile | Add-Member -MemberType NoteProperty -Name "javaArgs" -Value $javaArgs -Force
    $forgeProfile | Add-Member -MemberType NoteProperty -Name "name" -Value "Cozy Farmer's Delight" -Force
    # Write to a temp file, then atomically swap it in and keep the previous file as .cozy.bak
    $tmpLp = "$lpPath.cozy.tmp"
    [System.IO.File]::WriteAllText($tmpLp, ($lp | ConvertTo-Json -Depth 32), $utf8NoBom)
    [System.IO.File]::Replace($tmpLp, $lpPath, "$lpPath.cozy.bak")
    $ramNote = if ($ramGb -gt 0) { " (PC has ~${ramGb} GB)" } else { "" }
    Write-Host "Profile 'Cozy Farmer's Delight' -> $forgeProfileId, RAM $xmx$ramNote."
  } else {
    Write-Warning "Forge profile not found in launcher_profiles.json; pick '$forgeProfileId' manually in the launcher."
  }
} catch {
  Write-Warning "Could not update launcher profile RAM ($($_.Exception.Message)). The game still works with launcher defaults."
}

# ---------------------------------------------------------------------------
function Write-NbtString([System.IO.BinaryWriter]$w, [string]$s) {
  $b = [System.Text.Encoding]::UTF8.GetBytes($s)
  $w.Write([byte](($b.Length -shr 8) -band 0xFF)); $w.Write([byte]($b.Length -band 0xFF)); $w.Write($b)
}
$serversDat = Join-Path $mcDir "servers.dat"
if ($ServerAddress) {
  Write-Host "=== 7. Adding server to multiplayer list ===" -ForegroundColor Cyan
  if (Test-Path -LiteralPath $serversDat) {
    Write-Host "servers.dat already exists - not overwriting your list. Add '$ServerAddress' via Multiplayer -> Add Server."
  } else {
    # Uncompressed NBT: Compound("") { List "servers" [ Compound { String name, String ip } ] }
    $ms = New-Object System.IO.MemoryStream
    $w = New-Object System.IO.BinaryWriter($ms)
    $w.Write([byte]10); Write-NbtString $w ""
    $w.Write([byte]9); Write-NbtString $w "servers"; $w.Write([byte]10); $w.Write([byte[]](0, 0, 0, 1))
    $w.Write([byte]8); Write-NbtString $w "name"; Write-NbtString $w "Cozy Farmer's Delight"
    $w.Write([byte]8); Write-NbtString $w "ip"; Write-NbtString $w $ServerAddress
    $w.Write([byte]0)   # end of server compound
    $w.Write([byte]0)   # end of root compound
    $w.Flush()
    [System.IO.File]::WriteAllBytes($serversDat, $ms.ToArray())
    Write-Host "Added 'Cozy Farmer's Delight' ($ServerAddress) to the multiplayer list."
  }
}

Write-Host ""
Write-Host "=== Setup Complete! ===" -ForegroundColor Green
Write-Host "1. Open Minecraft Launcher, choose the 'Cozy Farmer's Delight' (forge $forgeProfileId) profile, press Play."
if ($ServerAddress) {
  Write-Host "2. Multiplayer -> 'Cozy Farmer's Delight' ($ServerAddress)."
} else {
  Write-Host "2. Multiplayer -> Add Server -> enter the address the host gives you."
}
