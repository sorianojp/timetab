# Makes the key that signs the app for Google Play. Run it once, yourself:
#   powershell -ExecutionPolicy Bypass -File tool\make-signing-key.ps1
# The key goes outside this project and the password is never shown.
$ErrorActionPreference = 'Stop'

$folder = Join-Path $env:USERPROFILE 'app-keys'
$key = Join-Path $folder 'timetab-upload.jks'
$settings = Join-Path $PSScriptRoot '..\android\key.properties'

if (Test-Path $key) {
    Write-Host "You already have a key: $key" -ForegroundColor Yellow
    Write-Host 'Nothing was changed.'
    exit 1
}

if (Test-Path $settings) {
    Write-Host 'android\key.properties is already there, so signing is set up.' -ForegroundColor Yellow
    Write-Host 'Nothing was changed.'
    exit 1
}

$keytool = @(
    (Join-Path $env:ProgramFiles 'Android\Android Studio\jbr\bin\keytool.exe')
    if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin\keytool.exe' }
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $keytool) { throw 'keytool was not found. Install Android Studio first.' }

function Read-Secret([string]$prompt) {
    $secret = Read-Host $prompt -AsSecureString
    (New-Object System.Net.NetworkCredential('', $secret)).Password
}

Write-Host 'Choose a new password. Use 12 or more letters and numbers, with no spaces or symbols.'
Write-Host 'You will not see it while you type.'
$password = Read-Secret 'Password'
if ($password -cnotmatch '^[A-Za-z0-9]{12,}$') { throw 'Use 12 or more letters and numbers only. Run this again.' }
if ($password -cne (Read-Secret 'Type it again')) { throw 'The passwords are different. Run this again.' }

New-Item -ItemType Directory -Force $folder | Out-Null
$env:TIMETAB_KEY_PASSWORD = $password
try {
    & $keytool -genkeypair -keystore $key -storetype PKCS12 -alias upload `
        -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=TimeTab' `
        '-storepass:env' TIMETAB_KEY_PASSWORD '-keypass:env' TIMETAB_KEY_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'The key was not made.' }
}
finally {
    Remove-Item Env:\TIMETAB_KEY_PASSWORD
}

# Git ignores this file, so it stays on this computer.
$lines = @(
    "storeFile=$($key -replace '\\', '/')"
    "storePassword=$password"
    'keyAlias=upload'
    "keyPassword=$password"
)
[IO.File]::WriteAllLines([IO.Path]::GetFullPath($settings), $lines)

Write-Host ''
Write-Host 'Done. Your key is here:' -ForegroundColor Green
Write-Host "  $key"
Write-Host 'Copy this file to a USB drive or another safe place, and write down the password.'
