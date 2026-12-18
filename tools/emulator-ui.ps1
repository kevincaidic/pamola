param(
    [ValidateSet('dump','tap','capture','swipe')][string]$Action = 'dump',
    [string]$Text = '',
    [string]$Description = '',
    [string]$Name = 'screen'
)
$ErrorActionPreference = 'Continue'
$adbPath = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
$projectPath = Split-Path $PSScriptRoot -Parent
$capturePath = Join-Path $projectPath 'screenshots'
New-Item -ItemType Directory -Path $capturePath -Force | Out-Null
if ($Action -eq 'swipe') {
    $sizeOutput = (& $adbPath -s emulator-5554 shell wm size | Select-Object -Last 1)
    $dimensions = [regex]::Match($sizeOutput, '(\d+)x(\d+)')
    $centerX = [int]([int]$dimensions.Groups[1].Value / 2)
    $startY = [int]([int]$dimensions.Groups[2].Value * .78)
    $endY = [int]([int]$dimensions.Groups[2].Value * .28)
    & $adbPath -s emulator-5554 shell input swipe $centerX $startY $centerX $endY 500
    exit $LASTEXITCODE
}
for ($attempt = 0; $attempt -lt 5; $attempt++) {
    Start-Sleep -Milliseconds 500
    $dumpOutput = & $adbPath -s emulator-5554 shell uiautomator dump /data/local/tmp/paloma-ui.xml 2>&1
    if (($dumpOutput -join '') -match 'dumped to') { break }
}
if (($dumpOutput -join '') -notmatch 'dumped to') { throw 'Unable to inspect the emulator screen.' }
& $adbPath -s emulator-5554 pull /data/local/tmp/paloma-ui.xml (Join-Path $capturePath 'ui.xml') 2>$null | Out-Null
[xml]$uiTree = Get-Content -LiteralPath (Join-Path $capturePath 'ui.xml') -Raw -Encoding UTF8
$nodes = $uiTree.SelectNodes('//node')
if ($Action -eq 'tap') {
    $target = $nodes | Where-Object { ($Text -ne '' -and $_.text -eq $Text) -or ($Description -ne '' -and $_.'content-desc' -eq $Description) } | Select-Object -First 1
    if (!$target) { throw "No visible target found: $Text $Description" }
    $bounds = [regex]::Matches($target.bounds, '\d+') | ForEach-Object { [int]$_.Value }
    $tapX = [int](($bounds[0] + $bounds[2]) / 2)
    $tapY = [int](($bounds[1] + $bounds[3]) / 2)
    & $adbPath -s emulator-5554 shell input tap $tapX $tapY
    Write-Output "Tapped: $Text $Description"
} elseif ($Action -eq 'capture') {
    & $adbPath -s emulator-5554 shell screencap -p /data/local/tmp/paloma-check.png 2>$null
    & $adbPath -s emulator-5554 pull /data/local/tmp/paloma-check.png (Join-Path $capturePath "$Name.png") 2>$null | Out-Null
    Write-Output "Saved screenshots/$Name.png"
} else {
    $nodes | Where-Object { $_.text -ne '' -or $_.'content-desc' -ne '' } | ForEach-Object { '{0} | {1} | {2}' -f $_.text, $_.'content-desc', $_.bounds }
}
