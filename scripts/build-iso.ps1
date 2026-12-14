<#
.SYNOPSIS
    Build or test the YoruOS Neo-Tokyo Hyprland ISO from Windows.
.DESCRIPTION
    Supports building inside Docker Desktop (recommended on Windows without an Arch WSL distro)
    or inside a WSL2 Arch Linux distribution, plus launching QEMU for VM testing.
#>
[CmdletBinding()]
param(
    [ValidateSet("auto", "docker", "wsl")]
    [string]$Mode = "auto",
    [string]$WslDistro = "",
    [switch]$TestQemu,
    [switch]$Clean
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$OutDir = Join-Path $RepoRoot "out"

if ($Clean) {
    Write-Host "[YORU-WIN] Removing build output folder: $OutDir" -ForegroundColor Cyan
    if (Test-Path $OutDir) { Remove-Item -Recurse -Force $OutDir }
}

if ($TestQemu) {
    $iso = Get-ChildItem -Path $OutDir -Filter "yoruos-*.iso" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $iso) {
        throw "No yoruos-*.iso found in $OutDir. Build the ISO first."
    }
    $qemu = Get-Command "qemu-system-x86_64" -ErrorAction SilentlyContinue
    if (-not $qemu) {
        throw "qemu-system-x86_64 was not found in PATH. Install QEMU for Windows or use VirtualBox/VMware with $($iso.FullName)."
    }
    Write-Host "[YORU-WIN] Launching QEMU with $($iso.FullName)..." -ForegroundColor Cyan
    & $qemu.Source -m 4096 -smp 4 -cdrom $iso.FullName -boot d -vga virtio -display sdl,gl=on
    exit $LASTEXITCODE
}

if ($Mode -eq "auto") {
    if (Get-Command "docker" -ErrorAction SilentlyContinue) {
        $Mode = "docker"
    } elseif (Get-Command "wsl" -ErrorAction SilentlyContinue) {
        $Mode = "wsl"
    } else {
        throw "Neither Docker Desktop nor WSL2 was detected. Install Docker Desktop or WSL2 with Arch Linux to build the ISO."
    }
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if ($Mode -eq "docker") {
    Write-Host "[YORU-WIN] Building YoruOS ISO via Docker archiso builder..." -ForegroundColor Cyan
    docker build -t yoruos-builder -f (Join-Path $RepoRoot "docker\Dockerfile.builder") $RepoRoot
    if ($LASTEXITCODE -ne 0) { throw "Docker builder image failed." }

    docker run --rm --privileged `
        -v "${RepoRoot}:/workspace" `
        yoruos-builder
    if ($LASTEXITCODE -ne 0) { throw "mkarchiso container build failed." }
}
elseif ($Mode -eq "wsl") {
    if ($WslDistro -eq "") {
        $installedDistros = (wsl --list --quiet 2>$null) -replace "`0", "" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
        if ($installedDistros -contains "yoruos-arch") {
            $WslDistro = "yoruos-arch"
        } elseif ($installedDistros -contains "archlinux") {
            $WslDistro = "archlinux"
        }
    }
    $wslPath = ($RepoRoot -replace '\\', '/') -replace '^([A-Za-z]):', { '/mnt/' + $_.Groups[1].Value.ToLower() }
    Write-Host "[YORU-WIN] Building YoruOS ISO via WSL ($WslDistro @ $wslPath)..." -ForegroundColor Cyan
    $cmd = "cd '$wslPath' && chmod +x scripts/build-iso.sh && sudo ./scripts/build-iso.sh"
    if ($WslDistro -ne "") {
        wsl -d $WslDistro -u root -- bash -lc "cd '$wslPath' && chmod +x scripts/build-iso.sh && ./scripts/build-iso.sh"
    } else {
        wsl -e bash -lc $cmd
    }
    if ($LASTEXITCODE -ne 0) { throw "WSL build failed. Ensure you are targeting an Arch Linux WSL distro (or pass -WslDistro <name>)." }
}

$built = Get-ChildItem -Path $OutDir -Filter "yoruos-*.iso" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($built) {
    Write-Host ""
    Write-Host "YoruOS ISO ready: $($built.FullName)" -ForegroundColor Green
}
