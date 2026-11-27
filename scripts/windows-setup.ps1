# JM Capture: one-time Windows 11 setup for building the desktop app.
# Run from an elevated PowerShell in the repo root:
#   Set-ExecutionPolicy -Scope Process Bypass; .\scripts\windows-setup.ps1
# Re-running is safe; winget skips packages that are already installed.
param(
	[switch]$WithVcpkg,
	[string]$VcpkgRoot = "C:\vcpkg"
)
$ErrorActionPreference = "Stop"

function Install-Winget([string]$Id, [string]$Override = "") {
	Write-Host "==> $Id"
	$wingetArgs = @("install", "--id", $Id, "-e", "--accept-source-agreements", "--accept-package-agreements", "--silent")
	if ($Override) { $wingetArgs += @("--override", $Override) }
	winget @wingetArgs
	if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) {
		throw "winget install $Id failed ($LASTEXITCODE)"
	}
}

Install-Winget "Git.Git"
Install-Winget "Microsoft.VisualStudio.2022.BuildTools" "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
Install-Winget "LLVM.LLVM"
Install-Winget "Kitware.CMake"
Install-Winget "Rustlang.Rustup"
Install-Winget "OpenJS.NodeJS"
Install-Winget "Oven-sh.Bun"

$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")

$llvmBin = "C:\Program Files\LLVM\bin"
if (Test-Path $llvmBin) {
	[Environment]::SetEnvironmentVariable("LIBCLANG_PATH", $llvmBin, "User")
	$env:LIBCLANG_PATH = $llvmBin
}

rustup toolchain install 1.88.0 --profile minimal
rustup toolchain install stable --profile minimal --component rustfmt,clippy
rustup default 1.88.0

$bunVersion = (Get-Content package.json | ConvertFrom-Json).packageManager -replace "^bun@", ""
$installedBun = (bun --version)
if ($bunVersion -and $installedBun -ne $bunVersion) {
	Write-Host "==> Bun $installedBun installed; repo pins $bunVersion. Running bun upgrade."
	bun upgrade
}

# Upstream's CONTRIBUTING.md lists vcpkg, but no build script currently uses it
# (FFmpeg comes from scripts/setup.js). Kept behind a flag in case that changes.
if ($WithVcpkg) {
	if (-not (Test-Path $VcpkgRoot)) {
		git clone https://github.com/microsoft/vcpkg.git $VcpkgRoot
	}
	& "$VcpkgRoot\bootstrap-vcpkg.bat" -disableMetrics
	[Environment]::SetEnvironmentVariable("VCPKG_ROOT", $VcpkgRoot, "User")
	$env:VCPKG_ROOT = $VcpkgRoot
}

if (-not (Test-Path .env)) {
	@(
		"NODE_ENV=development",
		"RUST_BACKTRACE=1",
		"RUST_TARGET_TRIPLE=x86_64-pc-windows-msvc"
	) | Set-Content .env
}

bun install
bun run cap-setup

Write-Host ""
Write-Host "Setup done. Open a NEW terminal (so PATH and LIBCLANG_PATH apply), then run:"
Write-Host "  bun run dev:desktop"
