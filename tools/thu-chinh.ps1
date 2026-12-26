# Thử trên máy GitHub: bật toàn bộ danh mục, trả lại, và registry phải giống hệt lúc đầu.
$ErrorActionPreference = "Stop"
$lib = "$PSScriptRoot\..\pc\lib"; $data = "$PSScriptRoot\..\pc\du-lieu"
. "$lib\ngon-ngu.ps1"; Set-Ngu "vi"
. "$lib\danh-muc.ps1"
function Can($dk, $ten) { if (-not $dk) { throw "KHONG DAT: $ten" }; Write-Host "Dat: $ten" }
function Goi([string]$viec, $muc = $null) {
  if ($muc) { [IO.File]::WriteAllText("$data\yeu-cau.json", (@{ muc = @($muc) } | ConvertTo-Json -Depth 4), [Text.Encoding]::UTF8) }
  Remove-Item "$data\ket-qua.json" -ErrorAction SilentlyContinue
  powershell -NoProfile -ExecutionPolicy Bypass -File "$lib\chinh.ps1" -Viec $viec | Out-Host
  Get-Content "$data\ket-qua.json" -Raw -Encoding UTF8 | ConvertFrom-Json
}
function Chup {
  $o = @{}
  foreach ($m in $DanhMuc) { foreach ($x in $m.v) {
    $c = Read-GiaTri $x.khoa $x.ten; $k = Open-Khoa $x.khoa; $co = [bool]$k; if ($k) { $k.Close() }
    $o["$($x.khoa)|$($x.ten)"] = "$co/$($c.co)/$($c.kieu)/$($c.gt)" } }
  $o["dien"] = Get-CheDoDien
  $o
}
New-Item -ItemType Directory -Force $data | Out-Null
# Máy có thiết lập riêng khác mặc định: phải được giữ nguyên khi trả lại
$d = Open-Khoa "U\Control Panel\Desktop" $true; $d.SetValue("MenuShowDelay", "250"); $d.Close()
$d = Open-Khoa $NC $true; $d.SetValue("HideFileExt", 0, "DWord"); $d.Close()   # người dùng đã bật sẵn
$hop = @($DanhMuc | Where-Object { Test-Hop $_ })
Write-Host "Windows $BanWin, $($hop.Count)/$($DanhMuc.Count) muc hop may nay"
Can ($hop.Count -ge 25) "du muc de thu"
$truoc = Chup
Can (Test-Bat ($hop | Where-Object { $_.ma -eq "c_ext" })) "nhan ra muc nguoi dung da bat san"
$xin = @($hop | Where-Object { -not (Test-Bat $_) } | ForEach-Object { @{ id = $_.ma; bat = $true } })
$k = Goi "Chinh" ($xin + @{ id = "muc_la; calc"; bat = $true })
Can ($k.xong -eq $xin.Count -and -not @($k.loi).Count) "bat $($xin.Count) muc, loi: $(@($k.loi) -join ', ')"
foreach ($m in $hop) { if (-not (Test-Bat $m)) { throw "KHONG DAT: chua bat $($m.ma)" } }
Can ((Read-Goc).Count -eq $xin.Count) "luu du gia tri goc"
$k = Goi "TraHet"
$sau = Chup
$lech = @($truoc.Keys | Where-Object { $truoc[$_] -ne $sau[$_] } | ForEach-Object { "$_ : $($truoc[$_]) -> $($sau[$_])" })
$lech | ForEach-Object { Write-Host "LECH $_" }
Can (-not $lech.Count -and -not @($k.loi).Count) "registry giong het luc dau"
Can ((Read-Goc).Count -eq 0) "het gia tri goc"
$k = Goi "Chinh" @{ id = "c_ext"; bat = $false }
Can ((Read-GiaTri $NC "HideFileExt").gt -eq 1) "bo tick muc bat san thi ve mac dinh Windows"

$r = Open-Khoa "U\Software\Microsoft\Windows\CurrentVersion\Run" $true; $r.SetValue("NtThu", "notepad.exe"); $r.Close()
function Thu { Get-KhoiDong | ForEach-Object { $_ } | Where-Object { $_.ten -eq "NtThu" } }
Can ((Thu).bat) "thay muc khoi dong"
[void](Goi "KhoiDong" @{ id = (Thu).id; bat = $false }); Can (-not (Thu).bat) "tat khoi dong"
[void](Goi "KhoiDong" @{ id = (Thu).id; bat = $true }); Can ((Thu).bat) "bat lai khoi dong"
$r = Open-Khoa "U\Software\Microsoft\Windows\CurrentVersion\Run" $true; $r.DeleteValue("NtThu"); $r.Close()

$t = Measure-Command { powershell -NoProfile -ExecutionPolicy Bypass -File "$lib\ram.ps1" | Out-Null }
$j = Get-Content "$data\ram.json" -Raw -Encoding UTF8 | ConvertFrom-Json
Can (@($j.app).Count -gt 0 -and $j.win -gt 0 -and $j.may.cpu) "do RAM $([int]$t.TotalSeconds) giay: $(@($j.app | Select-Object -First 4 | ForEach-Object { "$($_.ten) $($_.mb) MB" }) -join '; ') | $($j.may.cpu) | o $($j.may.o)"
$k = Goi "DiemKhoiPhuc"; Write-Host "Diem khoi phuc (may chu Windows khong ho tro): $($k.xong)"
