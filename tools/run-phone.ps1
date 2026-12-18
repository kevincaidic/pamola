param(
    [string]$DeviceId = '',
    [ValidateSet('debug', 'release')][string]$Mode = 'debug',
    [switch]$UseBuiltApk
)
$ErrorActionPreference = 'Stop'
$projectPath = Split-Path $PSScriptRoot -Parent
$properties = Get-Content -LiteralPath (Join-Path $projectPath 'android\local.properties')
$sdkLine = $properties | Where-Object { $_ -like 'sdk.dir=*' } | Select-Object -First 1
if (!$sdkLine) { throw 'Android SDK not configured. Run flutter doctor first.' }
$sdkPath = $sdkLine.Substring(8).Replace('\\', '\').Replace('\:', ':')
$adbPath = Join-Path $sdkPath 'platform-tools\adb.exe'
$deviceLines = & $adbPath devices
if ($LASTEXITCODE -ne 0) { throw 'ADB could not list devices.' }
$physicalDevices = @($deviceLines | ForEach-Object {
    if ($_ -match '^(\S+)\s+device\s*$' -and $Matches[1] -notlike 'emulator-*') { $Matches[1] }
})
if (!$DeviceId) {
    if ($physicalDevices.Count -ne 1) {
        throw 'Connect and unlock one Android phone, allow USB debugging, or specify -DeviceId from adb devices.'
    }
    $DeviceId = $physicalDevices[0]
}
if ($DeviceId -notin $physicalDevices) { throw 'The selected phone is not connected and authorized in ADB.' }
if ($Mode -eq 'debug') {
    $previousErrorPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $logStatus = & $adbPath -s $DeviceId logcat -g 2>&1
        $logExitCode = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previousErrorPreference }
    if ($logExitCode -ne 0) {
        $loggingSwitch = & $adbPath -s $DeviceId shell getprop persist.sys.log.ctrl
        $loggingService = & $adbPath -s $DeviceId shell getprop init.svc.logd
        Write-Output ($logStatus -join [Environment]::NewLine)
        if ($loggingSwitch -eq 'no') { Write-Output 'The vivo system logging switch is disabled.' }
        Write-Output "Android logging service: $loggingService"
        throw 'Phone Logcat is unavailable. Enable system logging on the phone before using Flutter debug/hot reload. For a standalone run use -Mode release.'
    }
}
Push-Location $projectPath
try {
    if ($Mode -eq 'release') {
        $apk = Join-Path $projectPath 'build\app\outputs\flutter-apk\app-release.apk'
        if (!$UseBuiltApk) {
            & flutter build apk --release --no-pub
            if ($LASTEXITCODE -ne 0) { throw 'The release APK build failed.' }
        }
        if (!(Test-Path -LiteralPath $apk)) { throw 'Release APK missing. Run this command without -UseBuiltApk.' }
        & $adbPath -s $DeviceId install -r $apk
        if ($LASTEXITCODE -ne 0) { throw 'Phone installation failed. Check any install approval prompt on the phone.' }
        & $adbPath -s $DeviceId shell am force-stop com.example.paloma
        & $adbPath -s $DeviceId shell am start -n com.example.paloma/.MainActivity
        if ($LASTEXITCODE -ne 0) { throw 'Could not start PALOMA on the phone.' }
        Write-Output 'PALOMA launched in release mode. Debugger and hot reload are unavailable in this mode.'
    } else {
        & flutter run -d $DeviceId --debug --no-pub
        if ($LASTEXITCODE -ne 0) { throw 'Flutter debug launch failed. Check the output above.' }
    }
} finally { Pop-Location }
