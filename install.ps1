# Piton CLI + Local CAD Workbench installer for Windows (PowerShell).
# Usage:
#   irm https://github.com/berryhill/piton-beta/releases/latest/download/install.ps1 | iex
# Options (env):
#   $env:PITON_VERSION = 'v0.1.0'
#   $env:PITON_INSTALL_DIR = "$env:LOCALAPPDATA\Piton"
#   $env:PITON_REPO = 'berryhill/piton-beta'
$ErrorActionPreference = 'Stop'

$Repo = if ($env:PITON_REPO) { $env:PITON_REPO } else { 'berryhill/piton-beta' }
$InstallDir = if ($env:PITON_INSTALL_DIR) { $env:PITON_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA 'Piton' }
$Version = if ($env:PITON_VERSION) { $env:PITON_VERSION } else { 'latest' }
$Target = 'win32-x64'

$Headers = @{}
if ($env:PITON_GITHUB_TOKEN) {
  $Headers['Authorization'] = "Bearer $($env:PITON_GITHUB_TOKEN)"
}

$ReleaseMeta = $null
if ($Version -eq 'latest') {
  $ReleaseMeta = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $Headers
  $Version = $ReleaseMeta.tag_name
  if (-not $Version) {
    throw "Failed to resolve latest Piton release tag from $Repo."
  }
}
if (-not $Version.StartsWith('v')) {
  $Version = "v$Version"
}

$Bundle = "piton-$Version-$Target"
$Archive = "$Bundle.zip"
$BaseUrl = "https://github.com/$Repo/releases/download/$Version"

function Download-ReleaseAsset {
  param([string]$AssetName, [string]$OutFile)
  if ($env:PITON_GITHUB_TOKEN) {
    if (-not $script:ReleaseMeta) {
      $script:ReleaseMeta = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/tags/$Version" -Headers $Headers
    }
    $Asset = $script:ReleaseMeta.assets | Where-Object { $_.name -eq $AssetName } | Select-Object -First 1
    if (-not $Asset) {
      throw "Asset $AssetName not found in release $Version."
    }
    $DlHeaders = @{
      Authorization = "Bearer $($env:PITON_GITHUB_TOKEN)"
      Accept = 'application/octet-stream'
    }
    Invoke-WebRequest -Uri $Asset.url -OutFile $OutFile -Headers $DlHeaders
  } else {
    Invoke-WebRequest -Uri "$BaseUrl/$AssetName" -OutFile $OutFile
  }
}

$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("piton-install-" + [System.Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

try {
  Write-Host "Installing Piton $Version ($Target)..."
  $ArchivePath = Join-Path $TempDir $Archive
  $SumsPath = Join-Path $TempDir 'SHA256SUMS.txt'
  Download-ReleaseAsset -AssetName $Archive -OutFile $ArchivePath
  Download-ReleaseAsset -AssetName 'SHA256SUMS.txt' -OutFile $SumsPath

  $ExpectedLine = Get-Content $SumsPath | Where-Object { $_ -match ("  " + [regex]::Escape($Archive) + "$") } | Select-Object -First 1
  if (-not $ExpectedLine) {
    throw "Checksum entry for $Archive missing in SHA256SUMS.txt."
  }
  $ExpectedHash = ($ExpectedLine -split '\s+')[0].ToLowerInvariant()
  $ActualHash = (Get-FileHash -Path $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($ExpectedHash -ne $ActualHash) {
    throw "SHA-256 mismatch for $Archive (expected $ExpectedHash, got $ActualHash)."
  }

  $ExtractDir = Join-Path $TempDir 'extract'
  Expand-Archive -Path $ArchivePath -DestinationPath $ExtractDir -Force

  $ReleasesDir = Join-Path $InstallDir 'releases'
  $DestDir = Join-Path $ReleasesDir $Version
  $BinDir = Join-Path $InstallDir 'bin'
  New-Item -ItemType Directory -Path $ReleasesDir -Force | Out-Null
  New-Item -ItemType Directory -Path $BinDir -Force | Out-Null

  if (Test-Path $DestDir) {
    Remove-Item -Path $DestDir -Recurse -Force
  }
  Move-Item -Path (Join-Path $ExtractDir $Bundle) -Destination $DestDir

  $PitonShim = "@echo off`r`n`"$DestDir\bin\piton.cmd`" %*`r`nexit /b %ERRORLEVEL%`r`n"
  $McpShim = "@echo off`r`n`"$DestDir\bin\piton-mcp.cmd`" %*`r`nexit /b %ERRORLEVEL%`r`n"
  Set-Content -Path (Join-Path $BinDir 'piton.cmd') -Value $PitonShim -Encoding ASCII -NoNewline
  Set-Content -Path (Join-Path $BinDir 'piton-mcp.cmd') -Value $McpShim -Encoding ASCII -NoNewline

  # Prune older releases beyond active version + 2 rollback backups
  Get-ChildItem -Path $ReleasesDir -Directory -Filter 'v*' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -ne $DestDir } |
    Sort-Object LastWriteTime -Descending |
    Select-Object -Skip 2 |
    ForEach-Object { Remove-Item -Path $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }

  $SkillSource = Join-Path $DestDir 'skills\piton'
  if (($env:PITON_SKIP_SKILL_SYNC -ne '1') -and (Test-Path $SkillSource)) {
    $CurrentSkillDir = Join-Path $InstallDir 'current\skills\piton'
    New-Item -ItemType Directory -Path (Split-Path $CurrentSkillDir -Parent) -Force | Out-Null
    if (Test-Path $CurrentSkillDir) { Remove-Item -Path $CurrentSkillDir -Recurse -Force }
    Copy-Item -Path $SkillSource -Destination $CurrentSkillDir -Recurse -Force

    $SkillTargets = @((Join-Path $env:USERPROFILE '.agents\skills\piton'))
    foreach ($HarnessRoot in @(
      (Join-Path $env:USERPROFILE '.claude'),
      (Join-Path $env:USERPROFILE '.codex'),
      (Join-Path $env:USERPROFILE '.config\opencode'),
      (Join-Path $env:USERPROFILE '.openclaw')
    )) {
      if (Test-Path $HarnessRoot) {
        $SkillTargets += (Join-Path $HarnessRoot 'skills\piton')
      }
    }
    foreach ($SkillTarget in $SkillTargets) {
      $SafeToReplace = $true
      if (Test-Path $SkillTarget) {
        $SkillMd = Join-Path $SkillTarget 'SKILL.md'
        if (-not ((Test-Path $SkillMd) -and ((Get-Content $SkillMd -Raw) -match '(?m)^name:\s*piton\b'))) {
          $SafeToReplace = $false
        }
      }
      if ($SafeToReplace) {
        New-Item -ItemType Directory -Path (Split-Path $SkillTarget -Parent) -Force | Out-Null
        if (Test-Path $SkillTarget) { Remove-Item -Path $SkillTarget -Recurse -Force }
        Copy-Item -Path $SkillSource -Destination $SkillTarget -Recurse -Force
      }
    }
  }

  $UserPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  $Parts = if ($UserPath) { $UserPath -split ';' | Where-Object { $_ } } else { @() }
  if (-not ($Parts | Where-Object { $_.TrimEnd('\') -ieq $BinDir.TrimEnd('\') })) {
    $NewPath = if ($UserPath) { "$UserPath;$BinDir" } else { $BinDir }
    [Environment]::SetEnvironmentVariable('Path', $NewPath, 'User')
    $env:Path = "$env:Path;$BinDir"
    Write-Host "Added $BinDir to your user PATH."
  }

  Write-Host "`nInstalled Piton $Version to $DestDir"
  & (Join-Path $BinDir 'piton.cmd') doctor
  Write-Host "`nGet started (open a new terminal if PATH was updated):"
  Write-Host "  piton start --open"
} finally {
  Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue
}
