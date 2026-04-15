param(
    [string]$VendorKernelGit = "",
    [string]$DestDir = ""
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
$workspaceRoot = Split-Path -Parent (Split-Path -Parent $repoRoot)

if (-not $VendorKernelGit) {
    $VendorKernelGit = Join-Path $workspaceRoot "work\\third_party\\linux_5.10"
}

if (-not $DestDir) {
    $DestDir = Join-Path $workspaceRoot "work\\ports\\linux-6.18-cv1812h\\legacy-deps"
}

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )

    $directory = Split-Path -Parent $Path
    if ($directory) {
        New-Item -ItemType Directory -Force -Path $directory | Out-Null
    }

    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

if (-not (Test-Path (Join-Path $VendorKernelGit ".git"))) {
    throw "vendor kernel git metadata not found: $VendorKernelGit"
}

$paths = @(
    "drivers/staging/android/ion/Makefile",
    "drivers/staging/android/ion/Kconfig",
    "drivers/staging/android/ion/ion.c",
    "drivers/staging/android/ion/ion.h",
    "drivers/staging/android/ion/ion_heap.c",
    "drivers/staging/android/ion/ion_page_pool.c",
    "drivers/staging/android/ion/ion_carveout_heap.c",
    "drivers/staging/android/ion/cvitek/Makefile",
    "drivers/staging/android/ion/cvitek/cvitek_ion.c",
    "drivers/staging/android/ion/cvitek/cvitek_ion_alloc.c",
    "drivers/staging/android/ion/cvitek/cvitek_ion_alloc.h",
    "drivers/staging/android/ion/cvitek/cvitek_ion_debugfs.c",
    "drivers/staging/android/uapi/ion.h",
    "drivers/staging/android/uapi/ion_cvitek.h",
    "drivers/tee/tee_cv_private.c",
    "drivers/tee/tee_cv_private.h"
)

foreach ($relativePath in $paths) {
    $content = git -C $VendorKernelGit show "HEAD:$relativePath"
    if ($LASTEXITCODE -ne 0) {
        throw "git show failed for $relativePath"
    }

    $target = Join-Path $DestDir $relativePath
    Write-Utf8NoBom -Path $target -Content ($content -join "`n")
}

Write-Host "[export_vendor_5_10_npu_deps] exported vendor ion/tee dependencies to $DestDir"
