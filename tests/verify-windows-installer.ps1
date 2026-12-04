#requires -Version 5.1
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo = Split-Path $PSScriptRoot -Parent
$tempRoot = Join-Path $env:RUNNER_TEMP 'cli authenticator smoke test'
$null = New-Item -ItemType Directory -Path $tempRoot
$originalPath = $env:Path
$originalAppData = $env:LOCALAPPDATA
$key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
$oldUserPath = $key.GetValue('Path', $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
$oldPathKind = if ($null -ne $oldUserPath) { $key.GetValueKind('Path') }

function Download-VerifiedFile {
    param([string]$Url, [string]$Path, [string]$Hash)
    Microsoft.PowerShell.Utility\Invoke-WebRequest -Uri $Url -UseBasicParsing -OutFile $Path -TimeoutSec 120
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ine $Hash) {
        throw 'Downloaded test dependency failed SHA-256 verification.'
    }
}

# For a pre-publication run, substitute only the transport of the final ZIP.
function Invoke-WebRequest {
    param([string]$Uri, [string]$OutFile, [int]$TimeoutSec, [switch]$UseBasicParsing)
    if ($candidateZip -and $Uri -ceq $candidateAsset) {
        Copy-Item -LiteralPath $candidateZip -Destination $OutFile
    } else {
        Microsoft.PowerShell.Utility\Invoke-WebRequest -Uri $Uri -OutFile $OutFile -TimeoutSec $TimeoutSec -UseBasicParsing
    }
}

function Set-TestProfile {
    param([string]$Name)
    $env:Path = $originalPath
    $env:LOCALAPPDATA = Join-Path $tempRoot $Name
    $null = New-Item -ItemType Directory -Path $env:LOCALAPPDATA
    return (Join-Path $env:LOCALAPPDATA 'Programs\CLIAuthenticator')
}

function Invoke-TestInstall {
    param([string]$Script, [string]$Root, [string]$Version)
    & $Script
    $expectedCommand = Join-Path $Root 'bin\otp.cmd'
    if ((Get-Command otp -ErrorAction Stop).Source -ine $expectedCommand) { throw 'otp is not on PATH.' }
    if ((Get-Content -LiteralPath $expectedCommand -Raw) -notlike "*..\$Version\runtime\python.exe*") {
        throw 'otp did not select the expected version.'
    }
    otp --help | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'otp --help failed.' }
}

try {
    $baseline = Join-Path $tempRoot 'baseline.ps1'
    Download-VerifiedFile 'https://raw.githubusercontent.com/ttr1563/cli-authenticator/e7e034ff0ccae6c6806707e96ebd7d6030b3e4d8/docs/install.ps1' $baseline '3810979eaa9a8b2d45b1b3ee2940629da4764a1da905a1dd24de4b67a195bce7'

    $candidate = Join-Path $repo 'docs\install.ps1'
    if ($env:WINDOWS_VERIFY_PUBLISHED -eq 'true') {
        $candidate = Join-Path $tempRoot 'published.ps1'
        Microsoft.PowerShell.Utility\Invoke-WebRequest -Uri 'https://ttr1563.github.io/cli-authenticator/install.ps1' -UseBasicParsing -OutFile $candidate -TimeoutSec 60
        $expected = (Get-Content -LiteralPath (Join-Path $repo 'docs\install.ps1') -Raw).Replace("`r`n", "`n")
        if ((Get-Content -LiteralPath $candidate -Raw).Replace("`r`n", "`n") -cne $expected) {
            throw 'The published PowerShell installer did not match this commit.'
        }
    }

    $installerText = Get-Content -LiteralPath $candidate -Raw
    $version = [regex]::Match($installerText, '\$version = ''([0-9.]+)''').Groups[1].Value
    $candidateAsset = [regex]::Match($installerText, '\$archiveUrl = ''([^'']+)''').Groups[1].Value
    $expectedHash = [regex]::Match($installerText, '\$expectedHash = ''([0-9a-f]{64})''').Groups[1].Value
    if (-not $version -or -not $candidateAsset -or -not $expectedHash) { throw 'Installer metadata is missing.' }
    $candidateZip = $env:RELEASE_CANDIDATE_FILE
    if ($candidateZip -and (Get-FileHash -LiteralPath $candidateZip -Algorithm SHA256).Hash -ine $expectedHash) {
        throw 'Draft release asset failed SHA-256 verification.'
    }
    if (-not $candidateZip -and $env:WINDOWS_CANDIDATE_URL) {
        $candidateZip = Join-Path $tempRoot 'candidate.zip'
        Download-VerifiedFile $env:WINDOWS_CANDIDATE_URL $candidateZip $expectedHash
    }

    $wheel = Join-Path $tempRoot 'pywinpty.zip'
    $pty = Join-Path $tempRoot 'terminal'
    Download-VerifiedFile 'https://files.pythonhosted.org/packages/7c/d4/aeb5e1784d2c5bff6e189138a9ca91a090117459cea0c30378e1f2db3d54/pywinpty-3.0.3-cp312-cp312-win_amd64.whl' $wheel 'c9081df0e49ffa86d15db4a6ba61530630e48707f987df42c9d3313537e81fc0'
    Expand-Archive -LiteralPath $wheel -DestinationPath $pty
    $test = Join-Path $PSScriptRoot 'verify-windows-passphrase.py'
    $qr = Join-Path $tempRoot 'synthetic.png'

    $fresh = Set-TestProfile 'fresh profile'
    Invoke-TestInstall $candidate $fresh $version
    $freshApp = Join-Path $fresh $version
    if ($env:UPDATE_TEST_APP_FILE) {
        $updateTest = Join-Path $PSScriptRoot 'verify-update-release.py'
        & (Join-Path $freshApp 'runtime\python.exe') -I -B $updateTest $freshApp (Join-Path $fresh 'bin\otp.cmd') 'windows-x64' $pty
        if ($LASTEXITCODE -ne 0) { throw 'The native update scenario failed.' }
    }
    & (Join-Path $freshApp 'runtime\python.exe') -I -B $test fresh $freshApp $pty $qr
    if ($LASTEXITCODE -ne 0) { throw 'Fresh installation, terminal or security checks failed.' }

    $upgrade = Set-TestProfile 'upgrade profile'
    Invoke-TestInstall $baseline $upgrade '1.5.0'
    $baselineApp = Join-Path $upgrade '1.5.0'
    & (Join-Path $baselineApp 'runtime\python.exe') -I -B $test seed-legacy $baselineApp $pty $qr
    if ($LASTEXITCODE -ne 0) { throw 'Installing and registering on the old version failed.' }
    $accountFolder = Join-Path $env:LOCALAPPDATA 'AuthenticatorCLI'
    $db = Join-Path $accountFolder 'accounts.db'
    $backup = Join-Path $tempRoot 'before-upgrade.db'
    Copy-Item -LiteralPath $db -Destination $backup
    $before = (Get-FileHash -LiteralPath $db -Algorithm SHA256).Hash
    Invoke-TestInstall $candidate $upgrade $version
    Invoke-TestInstall $candidate $upgrade $version
    if ((Get-FileHash -LiteralPath $db -Algorithm SHA256).Hash -ine $before) {
        throw 'The installer modified encrypted account data.'
    }

    $upgradeApp = Join-Path $upgrade $version
    & (Join-Path $upgradeApp 'runtime\python.exe') -I -B $test upgrade $upgradeApp $pty $qr
    if ($LASTEXITCODE -ne 0) { throw 'Installed upgrade did not preserve registration.' }

    $null = Set-TestProfile 'restored old profile'
    $restoredVault = Join-Path $env:LOCALAPPDATA 'AuthenticatorCLI'
    $null = New-Item -ItemType Directory -Path $restoredVault
    Copy-Item -LiteralPath $backup -Destination (Join-Path $restoredVault 'accounts.db')
    $env:Path = "$baselineApp;$env:Path"
    & (Join-Path $baselineApp 'runtime\python.exe') -I -B $test verify-legacy $baselineApp $pty $qr
    if ($LASTEXITCODE -ne 0) {
        throw 'The pre-upgrade database could not be restored.'
    }
    Write-Host 'PASS: PowerShell fresh install, upgrade, reinstall and same-user vault restore'
} finally {
    $env:Path = $originalPath
    $env:LOCALAPPDATA = $originalAppData
    try {
        if ($null -eq $oldUserPath) { $key.DeleteValue('Path', $false) } else { $key.SetValue('Path', $oldUserPath, $oldPathKind) }
    } finally {
        $key.Dispose()
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
