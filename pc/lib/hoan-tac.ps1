# HOÀN TÁC: bật lại những gì đã TẮT (tự khởi động, tác vụ, ngủ đông, Edge). Tệp đã xóa và ứng dụng đã gỡ không khôi phục được.
param([string]$File)
. (Join-Path $PSScriptRoot "common.ps1")
if (-not (Test-Admin)) { exit 1 }
$rows = @(Import-Csv -LiteralPath $File -Encoding UTF8)
$cho = @($rows | Where-Object { $_.HoanTac -eq 'CHO' }).Count; $dem = 0
foreach ($r in $rows) {
  if ($r.HoanTac -ne 'CHO') { continue }
  $dem++
  Step ((L "p_undo" $dem $cho) + ": " + (Ten-Muc $r))
  $done = $true
  switch ([string]$r.Loai) {
    "TAT_KHOI_DONG" {
      $hive = if ($r.Phu -like "HKCU*") { "HKCU:" } else { "HKLM:" }
      $sub = if ($r.Phu -like "*WOW6432Node*") { "Run32" } else { "Run" }
      $key = "$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\$sub"
      Set-ItemProperty -Path $key -Name $r.MucTieu -Value ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary
    }
    "TAT_KHOI_DONG_FOLDER" {
      $key = "$($r.Phu):\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"
      Set-ItemProperty -Path $key -Name $r.MucTieu -Value ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary
    }
    "TAT_TAC_VU" { Enable-ScheduledTask -TaskName $r.MucTieu -TaskPath $r.Phu | Out-Null }
    "TAT_HIBERNATE" { & powercfg.exe -h on }
    "TAT_EDGE_NEN" { Remove-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Edge" -Name StartupBoostEnabled, BackgroundModeEnabled }
    default { $done = $false }
  }
  $r.HoanTac = if ($done) { 'DA' } else { '' }
}
$rows | Export-Csv $File -NoTypeInformation -Encoding UTF8
