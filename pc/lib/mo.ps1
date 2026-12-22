# Mở Nhẹ Tênh PC. Lần đầu: chép vào Program Files rồi mở từ đó.
# Ứng dụng chạy bằng quyền Quản trị nên mã phải nằm ở nơi phần mềm thường không sửa được.
param([switch]$GoBo, [switch]$ChiCai)
$Nguon = Split-Path -Parent $PSScriptRoot
$Dich = Join-Path $env:ProgramFiles "NheTenhPC"
$Reg = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\NheTenhPC"
# Tên không dấu: máy Windows tiếng Anh không tạo được lối tắt có dấu
$Tat = @((Join-Path ([Environment]::GetFolderPath("CommonDesktopDirectory")) "Nhe Tenh PC.lnk"), (Join-Path ([Environment]::GetFolderPath("CommonPrograms")) "Nhe Tenh PC.lnk"))
$PS = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"

if ($GoBo) {
  if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process $PS -Verb RunAs -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -GoBo"; exit 0
  }
  Remove-Item $Tat -Force -ErrorAction SilentlyContinue
  Remove-Item $Reg -Recurse -Force -ErrorAction SilentlyContinue
  Set-Location $env:SystemRoot
  Remove-Item $Dich -Recurse -Force -ErrorAction SilentlyContinue
  exit 0
}
$ver = (Get-Content (Join-Path $Nguon "VERSION") -TotalCount 1).Trim()
if ($Nguon -ne $Dich) {
  $cu = if (Test-Path (Join-Path $Dich "VERSION")) { [version](Get-Content (Join-Path $Dich "VERSION") -TotalCount 1).Trim() } else { [version]"0.0" }
  if ([version]$ver -ge $cu) {
    New-Item -ItemType Directory -Force -Path (Join-Path $Dich "lib") | Out-Null
    foreach ($f in "NheTenhPC.ps1", "Nhe Tenh PC.bat", "VERSION", "GHI-CHU.txt", "icon.png", "icon.ico") { Copy-Item (Join-Path $Nguon $f) $Dich -Force }
    Copy-Item (Join-Path $Nguon "lib\*") (Join-Path $Dich "lib") -Force
    Get-ChildItem $Dich -Recurse -File | Unblock-File
  }
  $sh = New-Object -ComObject WScript.Shell
  foreach ($t in $Tat) { $l = $sh.CreateShortcut($t); $l.TargetPath = Join-Path $Dich "Nhe Tenh PC.bat"; $l.WorkingDirectory = $Dich; $l.IconLocation = Join-Path $Dich "icon.ico"; $l.WindowStyle = 7; $l.Save() }
  if (-not (Test-Path $Reg)) { New-Item $Reg -Force | Out-Null }
  @{ DisplayName = "Nhẹ Tênh PC"; Publisher = "Sơn (github.com/future-edu-vn)"; DisplayIcon = "$Dich\icon.ico"; InstallLocation = $Dich; URLInfoAbout = "https://github.com/future-edu-vn/nhe-tenh"; UninstallString = "`"$PS`" -NoProfile -ExecutionPolicy Bypass -File `"$Dich\lib\mo.ps1`" -GoBo" }.GetEnumerator() | ForEach-Object { Set-ItemProperty $Reg -Name $_.Key -Value $_.Value }
}
$dang = (Get-Content (Join-Path $Dich "VERSION") -TotalCount 1).Trim()
Set-ItemProperty $Reg -Name DisplayVersion -Value $dang -ErrorAction SilentlyContinue
if ($ChiCai) { exit 0 }
Start-Process $PS -WindowStyle Hidden -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -File `"$Dich\NheTenhPC.ps1`""
