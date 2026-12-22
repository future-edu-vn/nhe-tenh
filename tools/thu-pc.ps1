# Thử trên máy GitHub: chữ ký gói cập nhật, cài vào Program Files, gỡ cài đặt.
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\..\pc\lib\chu-ky.ps1"
function Can($dk, $ten) { if (-not $dk) { throw "KHONG DAT: $ten" }; Write-Host "Dat: $ten" }
$t = Join-Path $env:TEMP "thu-ky"; New-Item -ItemType Directory -Force $t | Out-Null
$c = New-SelfSignedCertificate -Subject "CN=Thu" -CertStoreLocation Cert:\CurrentUser\My -KeyExportPolicy Exportable -Provider "Microsoft Enhanced RSA and AES Cryptographic Provider"
Export-Certificate -Cert $c -FilePath "$t\thu.cer" | Out-Null
[IO.File]::WriteAllText("$t\goi.bin", "noi dung goi")
$k = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($c)
$sig = [Convert]::ToBase64String($k.SignData([IO.File]::ReadAllBytes("$t\goi.bin"), [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1))
Can (Test-ChuKy "$t\goi.bin" $sig "$t\thu.cer") "goi dung chu ky duoc nhan"
Can (-not (Test-ChuKy "$t\goi.bin" $sig)) "goi do nguoi khac ky bi tu choi"
Can (-not (Test-ChuKy "$t\goi.bin" "")) "goi khong chu ky bi tu choi"
[IO.File]::AppendAllText("$t\goi.bin", "x")
Can (-not (Test-ChuKy "$t\goi.bin" $sig "$t\thu.cer")) "goi bi sua bi tu choi"

$mo = "$PSScriptRoot\..\pc\lib\mo.ps1"; $d = "$env:ProgramFiles\NheTenhPC"
powershell -NoProfile -ExecutionPolicy Bypass -File $mo -ChiCai
Can (Test-Path "$d\lib\nhetenh.cer") "da cai vao Program Files"
Can (@(Get-ChildItem ([Environment]::GetFolderPath("CommonDesktopDirectory")) -Filter "Nh*PC.lnk").Count -eq 1) "co loi tat tren Desktop"
$acl = (Get-Acl "$d\NheTenhPC.ps1").Access | Where-Object { $_.IdentityReference -match "Users$" -and $_.FileSystemRights -match "Write|Modify|FullControl" }
Can (-not $acl) "nguoi dung thuong khong sua duoc ma"
powershell -NoProfile -ExecutionPolicy Bypass -File "$d\lib\mo.ps1" -GoBo
Start-Sleep 2
Can (-not (Test-Path $d)) "go cai dat sach"
