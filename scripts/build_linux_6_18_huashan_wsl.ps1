param(
    [string]$WslDistribution = ""
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
$scriptPath = Join-Path $repoRoot "scripts/build_linux_6_18_huashan_wsl.sh"
$scriptDrive = $scriptPath.Substring(0, 1).ToLowerInvariant()
$scriptTail = $scriptPath.Substring(2) -replace '\\', '/'
$wslScript = "/mnt/$scriptDrive$scriptTail"

if ($WslDistribution) {
    wsl -d $WslDistribution -e bash -lc "'$wslScript'"
} else {
    wsl -e bash -lc "'$wslScript'"
}
