#requires -Version 5.1
param([string]$UpdateVersion, [string]$UpdateSha256, [string]$CurrentVersion)

$ErrorActionPreference = 'Stop'

function Get-UpdatedPath {
    param([string]$Current, [string]$Directory)

    foreach ($entry in ($Current -split ';')) {
        $expanded = [Environment]::ExpandEnvironmentVariables($entry.Trim().Trim('"'))
        if ($expanded.TrimEnd('\') -ieq $Directory.TrimEnd('\')) {
            return $Current
        }
    }
    if (-not $Current) {
        return $Directory
    }
    if ($Current.EndsWith(';')) {
        return $Current + $Directory
    }
    return $Current + ';' + $Directory
}

function Update-UserPath {
    param([string]$Directory)

    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    $changed = $false
    try {
        $current = $key.GetValue('Path', $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        $updated = Get-UpdatedPath $current $Directory
        if ($updated -cne $current) {
            $kind = if ($null -eq $current) { [Microsoft.Win32.RegistryValueKind]::String } else { $key.GetValueKind('Path') }
            $key.SetValue('Path', $updated, $kind)
            $changed = $true
        }
    } finally {
        $key.Dispose()
    }

    $env:Path = Get-UpdatedPath $env:Path $Directory
    if ($changed) {
        try {
            if (-not ('CliAuthenticator.NativeMethods' -as [type])) {
                Add-Type -Namespace CliAuthenticator -Name NativeMethods -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(
    IntPtr window, uint message, IntPtr wParam, string lParam,
    uint flags, uint timeout, out IntPtr result);
'@
            }
            $result = [IntPtr]::Zero
            $notification = [CliAuthenticator.NativeMethods]::SendMessageTimeout(
                [IntPtr]0xffff, 0x001a, [IntPtr]::Zero, 'Environment', 2, 1000, [ref]$result)
            if ($notification -eq [IntPtr]::Zero) {
                throw 'Windows could not notify other processes.'
            }
        } catch {
            Write-Warning 'PATH is available in this PowerShell window. Sign out and back in if other windows use the old PATH.'
        }
    }
}

function Confirm-OtpLaunch {
    param([string]$Folder, [string]$ExpectedVersion)

    $launcher = Join-Path $Folder 'otp.cmd'
    & $launcher --help | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw 'The bundled CLI could not start on this computer.'
    }
    if ($ExpectedVersion) {
        $actual = & $launcher --version
        if ($LASTEXITCODE -ne 0 -or $actual -cne "CLI Authenticator $ExpectedVersion") {
            throw 'The bundled CLI version did not match.'
        }
    }
}

function Install-PortableOtp {
    param([string]$Root, [string]$TargetVersion, [string]$TargetSha256, [string]$FromVersion)

    $version = '1.7.3'
    $archiveUrl = 'https://github.com/ttr1563/cli-authenticator/releases/download/v1.7.3/cli-authenticator-windows-x64.zip'
    $expectedHash = '06ffb9403ca06c5e63559d90e2986fcd82dab0398ed05d98f8a39c62f04da070'
    if ($FromVersion) {
        $version = $TargetVersion
        $expectedHash = $TargetSha256
        $archiveUrl = "https://github.com/ttr1563/cli-authenticator/releases/download/v$version/cli-authenticator-windows-x64.zip"
    }
    $destination = Join-Path $Root $version
    $bin = Join-Path $Root 'bin'
    $shim = Join-Path $bin 'otp.cmd'
    $marker = 'rem Managed by CLI Authenticator'
    if ((Test-Path -LiteralPath $shim) -and
        -not (Select-String -LiteralPath $shim -SimpleMatch $marker -Quiet)) {
        throw "An existing file already uses $shim."
    }

    $null = [IO.Directory]::CreateDirectory($Root)
    try {
        $lock = [IO.File]::Open((Join-Path $Root '.install.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    } catch [IO.IOException] {
        throw 'Another CLI Authenticator installation may be in progress.'
    }
    $scratch = Join-Path $Root ('.tmp-' + [IO.Path]::GetRandomFileName())
    $pendingShim = Join-Path $bin ('.otp-' + [Guid]::NewGuid().ToString('N') + '.cmd')
    try {
        if ($FromVersion) {
            $expected = '"%~dp0..\{0}\runtime\python.exe" -I -B "%~dp0..\{0}\otp.pyz" %*' -f $FromVersion
            if (-not (Test-Path -LiteralPath $shim -PathType Leaf)) {
                throw 'The active installation changed. Run otp update again from the active launcher.'
            }
            $active = Get-Content -LiteralPath $shim
            if ($active -cnotcontains $marker -or $active -cnotcontains $expected) {
                throw 'The active installation changed. Run otp update again from the active launcher.'
            }
        }
        if (Test-Path -LiteralPath $destination) {
            $record = Join-Path $destination '.archive-sha256'
            if (-not (Test-Path -LiteralPath $record -PathType Leaf) -or
                (Get-Content -LiteralPath $record -Raw).Trim() -ine $expectedHash) {
                throw "Existing installation at $destination could not be verified."
            }
            Confirm-OtpLaunch $destination $TargetVersion
        } else {
            $null = [IO.Directory]::CreateDirectory($scratch)
            $archive = Join-Path $scratch 'cli-authenticator.zip'
            Invoke-WebRequest -UseBasicParsing -Uri $archiveUrl -OutFile $archive -TimeoutSec 120
            if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ine $expectedHash) {
                throw 'Download checksum did not match.'
            }
            $expanded = Join-Path $scratch 'expanded'
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [IO.Compression.ZipFile]::ExtractToDirectory($archive, $expanded)
            $application = Join-Path $expanded 'cli-authenticator'
            Confirm-OtpLaunch $application $TargetVersion
            [IO.File]::WriteAllText((Join-Path $application '.archive-sha256'), $expectedHash)
            [IO.Directory]::Move($application, $destination)
        }

        $null = [IO.Directory]::CreateDirectory($bin)
        $lines = @(
            '@echo off'
            'setlocal DisableDelayedExpansion'
            $marker
            ('"%~dp0..\{0}\runtime\python.exe" -I -B "%~dp0..\{0}\otp.pyz" %*' -f $version)
            'exit /b %ERRORLEVEL%'
        )
        [IO.File]::WriteAllText($pendingShim, (($lines -join "`r`n") + "`r`n"), [Text.Encoding]::ASCII)
        if (Test-Path -LiteralPath $shim) {
            [IO.File]::Replace($pendingShim, $shim, [NullString]::Value)
        } else {
            [IO.File]::Move($pendingShim, $shim)
        }
        return $bin
    } finally {
        $lock.Dispose()
        if (Test-Path -LiteralPath $pendingShim) {
            Remove-Item -LiteralPath $pendingShim -Force
        }
        if (Test-Path -LiteralPath $scratch) {
            Remove-Item -LiteralPath $scratch -Recurse -Force
        }
    }
}

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or
    (@($env:PROCESSOR_ARCHITECTURE, $env:PROCESSOR_ARCHITEW6432) -notcontains 'AMD64')) {
    throw 'This installer runs on Windows x64.'
}
if (-not $env:LOCALAPPDATA) {
    throw 'Run this installer in your Windows user session.'
}

$root = Join-Path $env:LOCALAPPDATA 'Programs\CLIAuthenticator'
if ($PSBoundParameters.Count -gt 0) {
    $pattern = '\A(?:0|[1-9][0-9]{0,5})(?:\.(?:0|[1-9][0-9]{0,5})){2}\z'
    if ($UpdateVersion -notmatch $pattern -or $CurrentVersion -notmatch $pattern -or
        [version]$UpdateVersion -le [version]$CurrentVersion -or $UpdateSha256 -cnotmatch '\A[0-9a-f]{64}\z') {
        throw 'An update requires a newer stable version and its SHA-256 checksum.'
    }
    $null = Install-PortableOtp $root $UpdateVersion $UpdateSha256 $CurrentVersion
    return
}

$existing = Get-Command otp -ErrorAction SilentlyContinue
if ($existing -and ($existing.CommandType -ne 'Application' -or
    $existing.Source -ine (Join-Path $root 'bin\otp.cmd'))) {
    throw 'The command otp is already provided by another application, alias or function.'
}

$bin = Install-PortableOtp $root
Update-UserPath $bin
Write-Host "Installed CLI Authenticator in $root"
Write-Host 'Run otp import to register accounts or otp list to view them.'
