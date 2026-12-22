# Tạo khóa ký MỘT LẦN. Mất khóa là không phát hành được bản cập nhật cho người đang dùng.
$Dev = Split-Path -Parent $PSScriptRoot
$K = Join-Path $Dev "khoa"; $jks = Join-Path $K "nhetenh.jks"
if (Test-Path $jks) { Write-Host "Đã có khóa, không tạo lại." -ForegroundColor Yellow; exit 0 }
New-Item -ItemType Directory -Force -Path $K | Out-Null
$jdk = (Get-ChildItem (Join-Path (Split-Path -Parent $Dev) "toolchain") -Directory -Filter "jdk-17*" | Select-Object -First 1).FullName
$b = New-Object byte[] 24; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
$pw = [Convert]::ToBase64String($b) -replace '[^A-Za-z0-9]', 'x'
& (Join-Path $jdk "bin\keytool.exe") -genkeypair -keystore $jks -storetype PKCS12 -alias nhetenh -keyalg RSA -keysize 4096 -validity 10950 -storepass $pw -dname "CN=Nhe Tenh"
if (-not (Test-Path $jks)) { Write-Host "Chưa tạo được khóa." -ForegroundColor Red; exit 1 }
[IO.File]::WriteAllText((Join-Path $K "mat-khau.txt"), $pw)
[IO.File]::WriteAllText((Join-Path $K "NT_KEYSTORE_B64.txt"), [Convert]::ToBase64String([IO.File]::ReadAllBytes($jks)))
Write-Host "XONG. Thư mục 'khoa' vừa tạo: hãy chép ra USB hoặc ổ đĩa riêng, KHÔNG gửi cho ai." -ForegroundColor Green
Write-Host "Dán vào GitHub > kho nhe-tenh > Settings > Secrets and variables > Actions:"
Write-Host "  NT_KEYSTORE_B64  = nội dung tệp NT_KEYSTORE_B64.txt"
Write-Host "  NT_KEYSTORE_PASS = nội dung tệp mat-khau.txt"
Start-Process explorer.exe $K
