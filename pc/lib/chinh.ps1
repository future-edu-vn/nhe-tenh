# Ghi các thay đổi người dùng đã duyệt ở trang "Tăng tốc và riêng tư" và "Khởi động cùng Windows".
# Yêu cầu nằm ở du-lieu\yeu-cau.json; mã lạ không có trong danh mục sẽ bị bỏ qua.
param([ValidateSet("Chinh", "TraHet", "KhoiDong", "DiemKhoiPhuc")][string]$Viec)
. (Join-Path $PSScriptRoot "common.ps1")
if (-not (Test-Admin)) { exit 1 }
. (Join-Path $PSScriptRoot "danh-muc.ps1")
$ErrorActionPreference = "Stop"
$Data = Join-Path $Root "du-lieu"
New-Item -ItemType Directory -Force -Path $Data | Out-Null
$KetQua = @{ xong = 0; loi = @() }

function Save-Goc($h) {
  # Ghi tệp tạm rồi thay, để mất điện giữa chừng cũng không hỏng giá trị gốc
  $tam = "$script:TepGoc.tam"
  [IO.File]::WriteAllText($tam, ($h | ConvertTo-Json -Depth 6), [Text.Encoding]::UTF8)
  Move-Item -LiteralPath $tam $script:TepGoc -Force
}
function Set-GiaTri([string]$k, [string]$ten, $gt, [string]$kieu) {
  $o = Open-Khoa $k $true
  try { $o.SetValue($ten, $gt, [Microsoft.Win32.RegistryValueKind]$kieu) } finally { $o.Close() }
}
function Remove-GiaTri([string]$k, [string]$ten) {
  $o = Open-Khoa $k
  if (-not $o) { return }
  $o.Close(); $o = Open-Khoa $k $true
  try { $o.DeleteValue($ten, $false) } finally { $o.Close() }
}
# Khóa cha cao nhất chưa tồn tại: khóa do Nhẹ Tênh tạo ra, trả lại thì dọn
function Get-KhoaMoi([string]$k) {
  $moi = ""
  while ($k.Length -gt 3) { $o = Open-Khoa $k; if ($o) { $o.Close(); break }; $moi = $k; $k = $k.Substring(0, $k.LastIndexOf("\")) }
  $moi
}
function Remove-KhoaRong([string]$k, [string]$tan) {
  while ($tan -and $k.Length -ge $tan.Length) {
    $o = Open-Khoa $k
    if ($o) { $rong = ($o.ValueCount -eq 0 -and $o.SubKeyCount -eq 0); $o.Close(); if (-not $rong) { return }; $g = Get-GocKhoa $k; $g[0].DeleteSubKey($g[1], $false) }
    $k = $k.Substring(0, $k.LastIndexOf("\"))
  }
}
function Sync-DichVu([string]$ten, [bool]$chay) {
  if ($chay) { Start-Service $ten -ErrorAction SilentlyContinue } else { StopSvc $ten }
}
function Set-Muc($m, [bool]$bat) {
  $goc = Read-Goc
  $cu = $goc[$m.ma]
  if ($m.dien) {
    if ($bat) { if (-not $cu) { $goc[$m.ma] = @(@{ dien = [string](Get-CheDoDien) }); Save-Goc $goc }; & powercfg.exe /setactive $HieuNang }
    else { $ve = if ($cu) { [string]@($cu)[0].dien } else { $CanBang }; & powercfg.exe /setactive $ve; $goc.Remove($m.ma); Save-Goc $goc }
    return
  }
  if ($bat) {
    if (-not $cu) {
      # Lưu giá trị gốc TRƯỚC khi ghi
      $goc[$m.ma] = @($m.v | ForEach-Object { $c = Read-GiaTri $_.khoa $_.ten; @{ khoa = $_.khoa; ten = $_.ten; co = $c.co; kieu = $c.kieu; gt = $(if ($c.gt -is [byte[]]) { [Convert]::ToBase64String($c.gt) } else { $c.gt }); moi = (Get-KhoaMoi $_.khoa) } })
      Save-Goc $goc
    }
    foreach ($x in $m.v) { Set-GiaTri $x.khoa $x.ten $x.bat $(if ($x.bat -is [string]) { "String" } else { "DWord" }) }
  } elseif ($cu) {
    foreach ($x in @($cu)) {
      if ($x.co) {
        $gt = switch ([string]$x.kieu) { "DWord" { [int]$x.gt } "QWord" { [long]$x.gt } "Binary" { , [Convert]::FromBase64String($x.gt) } "MultiString" { , [string[]]@($x.gt) } default { [string]$x.gt } }
        Set-GiaTri $x.khoa $x.ten $gt $x.kieu
      } else { Remove-GiaTri $x.khoa $x.ten; Remove-KhoaRong $x.khoa $x.moi }
    }
    $goc.Remove($m.ma); Save-Goc $goc
  } else {
    # Người dùng đã bật từ trước bằng cách khác: đưa về mặc định của Windows
    foreach ($x in $m.v) { if ($null -eq $x.tat) { Remove-GiaTri $x.khoa $x.ten } else { Set-GiaTri $x.khoa $x.ten $x.tat $(if ($x.tat -is [string]) { "String" } else { "DWord" }) } }
    if ($m.xoaKhoa) { $g = Get-GocKhoa $m.xoaKhoa; $g[0].DeleteSubKeyTree($g[1], $false) }
  }
  if ($m.dv) { Sync-DichVu $m.dv (-not $bat) }
}

if ($Viec -in "Chinh", "TraHet") {
  $xin = @()
  if ($Viec -eq "Chinh") { $xin = @((Get-Content (Join-Path $Data "yeu-cau.json") -Raw -Encoding UTF8 | ConvertFrom-Json).muc) }
  else { $xin = @((Read-Goc).Keys | ForEach-Object { [pscustomobject]@{ id = $_; bat = $false } }) }
  $i = 0
  foreach ($y in $xin) {
    $i++
    $m = $DanhMuc | Where-Object { $_.ma -eq $y.id } | Select-Object -First 1
    if (-not $m) { continue }
    $ten = L $m.ma
    Step ((L "p_apply" $i $xin.Count) + ": " + $ten)
    try {
      Set-Muc $m ([bool]$y.bat)
      # Đọc lại máy, không tin là đã ghi được. Trả về giá trị gốc thì chỉ cần không báo lỗi
      if ($y.bat -and -not (Test-Bat $m)) { throw "Windows khong nhan thay doi" }
      $KetQua.xong++
    } catch { Write-Host "$($m.ma): $($_.Exception.Message)"; $KetQua.loi += $ten }
  }
  # Báo cho Windows đọc lại thiết lập giao diện
  try {
    Add-Type -Namespace Nt -Name Bao -MemberDefinition '[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, string l, uint f, uint t, out IntPtr r);'
    $r = [IntPtr]::Zero
    foreach ($s in "ImmersiveColorSet", "TraySettings") { [void][Nt.Bao]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [IntPtr]::Zero, $s, 2, 1000, [ref]$r) }
  } catch {}
}
if ($Viec -eq "KhoiDong") {
  $xin = @((Get-Content (Join-Path $Data "yeu-cau.json") -Raw -Encoding UTF8 | ConvertFrom-Json).muc)
  $ds = Get-KhoiDong; $i = 0
  foreach ($y in $xin) {
    $i++
    $x = $ds | Where-Object { $_.id -eq $y.id } | Select-Object -First 1
    if (-not $x) { continue }
    Step ((L "p_apply" $i $xin.Count) + ": " + $x.ten)
    try { Set-GiaTri $x.khoa $x.gt ([byte[]]($(if ($y.bat) { 2 } else { 3 }), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) "Binary"; $KetQua.xong++ } catch { $KetQua.loi += $x.ten }
  }
}
if ($Viec -eq "DiemKhoiPhuc") {
  Step (L "rp_busy")
  # Windows bỏ qua lệnh nếu đã tạo trong 24 giờ, nên so số thứ tự trước và sau
  function So { try { [int](Get-ComputerRestorePoint -ErrorAction Stop | Measure-Object SequenceNumber -Maximum).Maximum } catch { 0 } }
  $truoc = So
  try { Checkpoint-Computer -Description "Nhe Tenh PC" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction SilentlyContinue } catch { Write-Host $_.Exception.Message }
  $gan = try { Get-ComputerRestorePoint -ErrorAction Stop | Where-Object { [Management.ManagementDateTimeConverter]::ToDateTime($_.CreationTime) -gt (Get-Date).AddHours(-24) } } catch { $null }
  if ((So) -gt $truoc -or $gan) { $KetQua.xong = 1 }
}
[IO.File]::WriteAllText((Join-Path $Data "ket-qua.json"), ($KetQua | ConvertTo-Json), [Text.Encoding]::UTF8)
