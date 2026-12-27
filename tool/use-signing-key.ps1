# Signs the app with a key you already have. Run it once, yourself:
#   powershell -ExecutionPolicy Bypass -File tool\use-signing-key.ps1
# For a key in another place, add: -Key C:\path\to\key.jks
# The password is never shown. To make a new key, use make-signing-key.ps1.
param([string]$Key = (Join-Path $PSScriptRoot '..\..\upload-keystore.jks'))
$ErrorActionPreference = 'Stop'

$settings = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\android\key.properties'))

if (Test-Path $settings) {
    Write-Host 'android\key.properties is already there, so signing is set up.' -ForegroundColor Yellow
    Write-Host 'Nothing was changed.'
    exit 1
}
if (-not (Test-Path $Key)) { throw "There is no key here: $Key" }
$Key = (Resolve-Path $Key).Path

$keytool = @(
    (Join-Path $env:ProgramFiles 'Android\Android Studio\jbr\bin\keytool.exe')
    if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin\keytool.exe' }
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $keytool) { throw 'keytool was not found. Install Android Studio first.' }

function Read-Secret([string]$prompt) {
    $secret = Read-Host $prompt -AsSecureString
    (New-Object System.Net.NetworkCredential('', $secret)).Password
}

# Settings files treat some characters in a special way.
function Protect-Value([string]$text) {
    -join ($text.ToCharArray() | ForEach-Object {
        if ($_ -eq '\' -or $_ -eq ' ') { "\$_" }
        elseif ([int]$_ -gt 126) { '\u{0:x4}' -f [int]$_ }
        else { $_ }
    })
}

Write-Host "Key: $Key"
Write-Host 'You will not see the password while you type.'
$env:TIMETAB_STORE_PASSWORD = Read-Secret 'Password of the key file'
try {
    $list = & $keytool '-J-Duser.language=en' -list -keystore $Key '-storepass:env' TIMETAB_STORE_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'The key file did not open. Check the password and run this again.' }

    $names = @($list | Where-Object { $_ -match 'PrivateKeyEntry' } | ForEach-Object { ($_ -split ',')[0] })
    if ($names.Count -eq 0) { throw 'This file has no key for signing in it.' }
    $name = $names[0]
    if ($names.Count -gt 1) {
        Write-Host "This file has more than one key: $($names -join ', ')"
        $name = Read-Host 'Which one is for TimeTab?'
        if ($names -notcontains $name) { throw "There is no key named $name." }
    }

    # Older files can have a second password, for the key inside.
    $env:TIMETAB_KEY_PASSWORD = $env:TIMETAB_STORE_PASSWORD
    $signs = {
        & $keytool -certreq -keystore $Key -alias $name '-storepass:env' TIMETAB_STORE_PASSWORD `
            '-keypass:env' TIMETAB_KEY_PASSWORD | Out-Null
        $LASTEXITCODE -eq 0
    }
    if (-not (& $signs)) {
        $env:TIMETAB_KEY_PASSWORD = Read-Secret "Password of the key named $name"
        if (-not (& $signs)) { throw 'That password did not work. Run this again.' }
    }

    $text = & $keytool -exportcert -rfc -keystore $Key -alias $name '-storepass:env' TIMETAB_STORE_PASSWORD
    $base64 = -join ($text | Where-Object { $_ -and $_ -notmatch '-----' })
    $certificate = New-Object Security.Cryptography.X509Certificates.X509Certificate2 (, [Convert]::FromBase64String($base64))
    if ($certificate.Subject -match 'CN=Android Debug') { throw 'This is the debug key. Google Play refuses it.' }
    if ($certificate.NotAfter -lt [datetime]'2033-10-23') {
        throw "This key ends on $($certificate.NotAfter.ToString('yyyy-MM-dd')). Google Play needs one that lasts past October 22, 2033."
    }

    # Git ignores this file, so it stays on this computer.
    $lines = @(
        "storeFile=$(Protect-Value ($Key -replace '\\', '/'))"
        "storePassword=$(Protect-Value $env:TIMETAB_STORE_PASSWORD)"
        "keyAlias=$(Protect-Value $name)"
        "keyPassword=$(Protect-Value $env:TIMETAB_KEY_PASSWORD)"
    )
    [IO.File]::WriteAllLines($settings, $lines)
}
finally {
    Remove-Item Env:\TIMETAB_STORE_PASSWORD, Env:\TIMETAB_KEY_PASSWORD -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host 'Done. TimeTab will be signed with this key:' -ForegroundColor Green
Write-Host "  Name:  $name"
Write-Host "  Owner: $($certificate.Subject)"
Write-Host "  Lasts until $($certificate.NotAfter.ToString('yyyy-MM-dd'))"
Write-Host 'Keep a copy of the key file and its password in another safe place.'
