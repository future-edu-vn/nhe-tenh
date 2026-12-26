# THỰC HIỆN: chỉ làm các dòng có dấu X ở cột Duyet trong danh-sach-duyet.csv
param([switch]$DryRun, [string]$File = "")
. (Join-Path $PSScriptRoot "common.ps1")
Start-Transcript -Path (Join-Path $Root "log\don-$PC-$Stamp.txt") -Force | Out-Null
if (-not (Test-Admin)) { Write-Host "Can chay bang quyen Quan tri ." -ForegroundColor Red; Stop-Transcript | Out-Null; exit 1 }

# Tim file danh sach
if (-not $File) {
  $latest = Get-ChildItem (Join-Path $Root "ketqua") -Directory | Where-Object { $_.Name -like "$PC-*" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($latest) { $File = Join-Path $latest.FullName "danh-sach-duyet.csv" }
}
if (-not $File -or -not (Test-Path -LiteralPath $File)) { Write-Host "Chua co danh-sach-duyet.csv cua may $PC. Hay chay QUET truoc." -ForegroundColor Red; Stop-Transcript | Out-Null; exit 1 }
Write-Host "Dung danh sach: $File"
$first = (Get-Content -LiteralPath $File -TotalCount 1)
$delim = if ($first -match '^.?"?Duyet"?;') { ';' } else { ',' }
$all = @(Import-Csv -LiteralPath $File -Delimiter $delim -Encoding UTF8)
$todo = @($all | Where-Object { ([string]$_.Duyet).Trim() -match '^(?i)(x|y|1|co|yes)$' })
Write-Host "Tong so dong: $($all.Count) | Dong duoc duyet: $($todo.Count)"
if ($todo.Count -eq 0) { Write-Host "Khong co dong nao duoc danh dau X. Khong lam gi." -ForegroundColor Yellow; Stop-Transcript | Out-Null; exit 0 }
if ($DryRun) { Write-Host "`n*** CHE DO XEM TRUOC: KHONG THAY DOI GI ***" -ForegroundColor Yellow }

# Quy tac an toan khi xoa thu muc
$allowRoots = @($env:LOCALAPPDATA, $env:APPDATA, $env:TEMP, $env:USERPROFILE, "C:\Windows\Temp", "C:\Windows\Logs", "C:\Windows\LiveKernelReports", "C:\Windows\Minidump", "C:\Windows\SoftwareDistribution\Download", "C:\ProgramData", "C:\Windows\ServiceProfiles") | ForEach-Object { $_.TrimEnd('\').ToLower() }
$denyRx = '(?i)\\(Documents|Desktop|Downloads|Pictures|Videos|Music|OneDrive|\.ssh|Claude|Claude-Data|cleanyourtv-vhga|TOI-UU-PC|NheTenhPC|Nhe-Tenh-PC)(\\|$)'
# Các thư mục hệ thống được phép dọn NỘI DUNG (giữ lại thư mục)
$allowExact = 'c:\windows\temp', 'c:\windows\logs', 'c:\windows\livekernelreports', 'c:\windows\minidump', 'c:\windows\softwaredistribution\download'
function PathAllowed([string]$p, [bool]$noiDung = $false) {
  $full = [IO.Path]::GetFullPath($p).TrimEnd('\')
  if ($noiDung -and $allowExact -contains $full.ToLower()) { return $true }
  if ($full.Length -lt 20) { return $false }
  if ($full -match $denyRx) { return $false }
  foreach ($r in $allowRoots) { if ($full.ToLower().StartsWith($r + "\") -and $full.ToLower() -ne $r) { return $true } }
  return $false
}
$Report = New-Object System.Collections.ArrayList
# MucTieu và Phu được ghi lại để hoan-tac.ps1 dùng
function Rec($id, $loai, $muc, $kq) { [void]$Report.Add([pscustomobject]@{ Id = $id; Loai = $loai; Muc = $muc; KetQua = $kq; MucTieu = $tgt; Phu = $phu; HoanTac = $(if ($kq -eq 'da tat') { 'CHO' } else { '' }) }) }

$before = FreeGB
"Truoc: o C con trong $before GB | $(RamLine)" | Out-Host
$failed = 0
$dem = 0

# Dung cac dich vu truoc khi don cache
if (-not $DryRun -and ($todo | Where-Object { $_.MucTieu -like "*DeliveryOptimization*" })) { StopSvc 'dosvc' }
$wu = $todo | Where-Object { $_.MucTieu -like "*SoftwareDistribution*" }
if (-not $DryRun -and $wu) { StopSvc 'wuauserv'; StopSvc 'bits' }

# Go ung dung: uu tien thu tu AutoCAD/Autodesk cuoi (thanh phan truoc)
$ord = $todo | Sort-Object @{ e = { if ($_.Loai -eq 'GO_UNG_DUNG') { if ($_.Muc -match '(?i)AutoCAD') { 2 } else { 1 } } else { 0 } } }

foreach ($r in $ord) {
  $id = $r.Id; $loai = [string]$r.Loai; $muc = [string]$r.Muc; $tgt = [string]$r.MucTieu; $phu = [string]$r.Phu
  $dem++
  Step ((L "p_apply" $dem $todo.Count) + ": " + (Ten-Muc $r))
  switch ($loai) {
    "XOA_NOI_DUNG" {
      if (-not (PathAllowed $tgt $true)) { Write-Host "  TU CHOI (duong dan khong nam trong vung an toan): $tgt" -ForegroundColor Red; Rec $id $loai $muc "TU CHOI"; $failed++; break }
      if ($DryRun) { Write-Host "  [xem truoc] se xoa noi dung: $tgt ($(MB (DirSize $tgt)) MB)"; break }
      $b = DirSize $tgt
      Get-ChildItem -LiteralPath $tgt -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
      $f = MB ($b - (DirSize $tgt)); Write-Host "  Giai phong $f MB"; Rec $id $loai $muc "giai phong $f MB"
    }
    "XOA_THU_MUC" {
      if (-not (PathAllowed $tgt)) { Write-Host "  TU CHOI (duong dan khong nam trong vung an toan): $tgt" -ForegroundColor Red; Rec $id $loai $muc "TU CHOI"; $failed++; break }
      if ($DryRun) { Write-Host "  [xem truoc] se xoa thu muc: $tgt ($(MB (DirSize $tgt)) MB)"; break }
      $b = DirSize $tgt
      Remove-Item -LiteralPath $tgt -Recurse -Force -ErrorAction SilentlyContinue
      $left = MB (DirSize $tgt); $f = MB ($b - (DirSize $tgt))
      if ($left -gt 0) { Write-Host "  Giai phong $f MB, con lai $left MB (file dang dung - chay lai sau khi khoi dong may)" -ForegroundColor Yellow } else { Write-Host "  Giai phong $f MB" }
      Rec $id $loai $muc "giai phong $f MB, con $left MB"
    }
    "XOA_THUMBCACHE" {
      if ($DryRun) { Write-Host "  [xem truoc] se xoa thumbcache_*.db"; break }
      Get-ChildItem -LiteralPath $tgt -Filter "thumbcache_*.db" -Force | Remove-Item -Force -ErrorAction SilentlyContinue; Rec $id $loai $muc "da xoa"
    }
    "THUNG_RAC" {
      if ($DryRun) { Write-Host "  [xem truoc] se don Thung rac o C"; break }
      Clear-RecycleBin -DriveLetter C -Force -ErrorAction SilentlyContinue; Rec $id $loai $muc "da xoa"
    }
    "WINDOWS_CU" {
      if ($DryRun) { Write-Host "  [xem truoc] se xoa C:\Windows.old bang Disk Cleanup"; break }
      # Dùng chính công cụ của Windows, không tự giành quyền thư mục hệ thống
      $vc = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Previous Installations"
      if (Test-Path $vc) {
        Set-ItemProperty $vc -Name StateFlags0088 -Value 2 -Type DWord
        $p = Start-Process cleanmgr.exe -ArgumentList "/sagerun:88" -PassThru
        if (-not $p.WaitForExit(1800000)) { Stop-Process -Id $p.Id -Force }
        Remove-ItemProperty $vc -Name StateFlags0088
      }
      if (Test-Path "C:\Windows.old") { Rec $id $loai $muc "CHUA XOA DUOC"; $failed++ } else { Rec $id $loai $muc "da xoa" }
    }
    "DON_THANH_PHAN" {
      if ($DryRun) { Write-Host "  [xem truoc] se chay DISM StartComponentCleanup"; break }
      $p = Start-Process dism.exe -ArgumentList "/Online /Cleanup-Image /StartComponentCleanup /Quiet /NoRestart" -PassThru -WindowStyle Hidden
      [void]$p.Handle   # giữ để đọc được mã thoát
      $p.WaitForExit()  # không ngắt giữa chừng
      if ($p.ExitCode -in 0, 3010) { Rec $id $loai $muc "da don" } else { Rec $id $loai $muc "CHUA DON DUOC ($($p.ExitCode))"; $failed++ }
    }
    "GO_UNG_DUNG" {
      $ap = Get-Apps $false | Where-Object { $_.Name -eq $tgt } | Select-Object -First 1
      if ($ap -and (IsProtectedApp $ap.Name $ap.Publisher)) { Write-Host "  TU CHOI (ung dung thuoc nhom duoc bao ve)" -ForegroundColor Red; Rec $id $loai $muc "TU CHOI"; $failed++; break }
      if ($DryRun) { Write-Host "  [xem truoc] se go: $tgt"; break }
      if ($ap) { "`"$($ap.Name)`",`"$($ap.Version)`",`"$($ap.Uninstall -replace '"','""')`"" | Add-Content (Join-Path $Root "sao-luu\go-$PC-$Stamp.csv") -Encoding UTF8 }
      Get-Process | Where-Object { $_.Path -and $ap.Location -and $ap.Location.Length -gt 5 -and $_.Path -like "$($ap.Location)*" } | Stop-Process -Force
      $ok = Remove-AppByName $tgt
      if ($ok) { Rec $id $loai $muc "da go" } else { Rec $id $loai $muc "CHUA GO DUOC"; $failed++ }
    }
    "GO_APPX" {
      if ($DryRun) { Write-Host "  [xem truoc] se go Appx: $tgt"; break }
      Get-AppxPackage -AllUsers | Where-Object { $_.Name -eq $tgt } | ForEach-Object { Remove-AppxPackage -Package $_.PackageFullName -AllUsers }
      $still = @(Get-AppxPackage -AllUsers | Where-Object { $_.Name -eq $tgt }).Count
      if ($still -eq 0) { Write-Host "  XONG" -ForegroundColor Green; Rec $id $loai $muc "da go" } else { Write-Host "  CHUA GO DUOC" -ForegroundColor Red; Rec $id $loai $muc "CHUA GO DUOC"; $failed++ }
    }
    "TAT_KHOI_DONG" {
      if ($DryRun) { Write-Host "  [xem truoc] se tat khoi dong: $tgt ($phu)"; break }
      $hive = if ($phu -like "HKCU*") { "HKCU:" } else { "HKLM:" }
      $sub = if ($phu -like "*WOW6432Node*") { "Run32" } else { "Run" }
      $key = "$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\$sub"
      EnsureKey $key
      Set-ItemProperty -Path $key -Name $tgt -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary
      Write-Host "  Da tat khoi dong cung Windows (bat lai trong Task Manager > Startup)"; Rec $id $loai $muc "da tat"
    }
    "TAT_KHOI_DONG_FOLDER" {
      if ($DryRun) { Write-Host "  [xem truoc] se tat khoi dong: $tgt"; break }
      $key = "$phu`:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"
      EnsureKey $key
      Set-ItemProperty -Path $key -Name $tgt -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary
      Write-Host "  Da tat"; Rec $id $loai $muc "da tat"
    }
    "TAT_TAC_VU" {
      if ($DryRun) { Write-Host "  [xem truoc] se tat tac vu: $tgt"; break }
      Disable-ScheduledTask -TaskName $tgt -TaskPath $phu | Out-Null; Write-Host "  Da tat (bat lai bang Task Scheduler)"; Rec $id $loai $muc "da tat"
    }
    "TAT_HIBERNATE" {
      if ($DryRun) { Write-Host "  [xem truoc] se chay powercfg -h off"; break }
      & powercfg.exe -h off; Write-Host "  Da tat Hibernate (bat lai: powercfg -h on)"; Rec $id $loai $muc "da tat"
    }
    "TAT_EDGE_NEN" {
      if ($DryRun) { Write-Host "  [xem truoc] se dat chinh sach Edge: StartupBoost=0, BackgroundMode=0"; break }
      $pol = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
      EnsureKey $pol
      Set-ItemProperty -Path $pol -Name "StartupBoostEnabled" -Value 0 -Type DWord
      Set-ItemProperty -Path $pol -Name "BackgroundModeEnabled" -Value 0 -Type DWord
      Write-Host "  Da tat (hoan tac: xoa khoa HKLM\SOFTWARE\Policies\Microsoft\Edge)"; Rec $id $loai $muc "da tat"
    }
    default { Write-Host "  Loai khong ho tro: $loai" -ForegroundColor Red; Rec $id $loai $muc "BO QUA" }
  }
}
if (-not $DryRun -and $wu) { Start-Service wuauserv }

Step (L "done")
if ($DryRun) {
  Write-Host "Day la che do xem truoc. Khong co thay doi nao. Neu dong y, chay lai va chon muc THUC HIEN." -ForegroundColor Yellow
} else {
  $after = FreeGB
  "O C con trong: $before GB -> $after GB (tang $([math]::Round($after - $before, 2)) GB)" | Out-Host
  RamLine | Out-Host
  $Report | Export-Csv (Join-Path $Root "sao-luu\da-lam-$PC-$Stamp.csv") -NoTypeInformation -Encoding UTF8
  if ($failed -gt 0) { Write-Host "$failed muc chua xong/bi tu choi - xem log." -ForegroundColor Red } else { Write-Host "Tat ca muc da duyet deu xong." -ForegroundColor Green }
  Write-Host "Khoi dong lai may de ap dung day du (RAM, file bi khoa). Nhat ky: sao-luu\da-lam-$PC-$Stamp.csv" -ForegroundColor Green
}
Stop-Transcript | Out-Null
