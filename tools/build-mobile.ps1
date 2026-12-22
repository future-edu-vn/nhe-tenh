# Build Nhẹ Tênh Mobile trên máy Windows bằng JDK/SDK trong thư mục toolchain (bên cạnh thư mục dự án).
param([switch]$CaiVaoMay)
$Dev = Split-Path -Parent $PSScriptRoot
$Tools = Join-Path (Split-Path -Parent $Dev) "toolchain"
$Log = Join-Path $Dev "log"; New-Item -ItemType Directory -Force -Path $Log | Out-Null
$env:JAVA_HOME = (Get-ChildItem $Tools -Directory -Filter "jdk-17*" | Select-Object -First 1).FullName
$env:ANDROID_HOME = Join-Path $Tools "android-sdk"
$env:GRADLE_USER_HOME = Join-Path $Tools "gradle-home"
$jks = Join-Path $Dev "khoa\nhetenh.jks"
if (Test-Path $jks) { $env:NT_KEYSTORE = $jks; $env:NT_KEYSTORE_PASS = (Get-Content (Join-Path $Dev "khoa\mat-khau.txt") -TotalCount 1).Trim() }
Push-Location (Join-Path $Dev "mobile")
& cmd.exe /c "gradlew.bat assembleRelease --no-daemon --console=plain > `"$Log\build.txt`" 2>&1"
Pop-Location
$apk = Join-Path $Dev "mobile\app\build\outputs\apk\release\app-release.apk"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $apk)) { Write-Host "BUILD LỖI. Báo Claude đọc log\build.txt" -ForegroundColor Red; exit 1 }
Copy-Item $apk (Join-Path $Dev "NheTenh.apk") -Force
Write-Host "BUILD XONG: NheTenh.apk" -ForegroundColor Green
if ($CaiVaoMay) { & (Join-Path $env:ANDROID_HOME "platform-tools\adb.exe") install -r (Join-Path $Dev "NheTenh.apk") }
