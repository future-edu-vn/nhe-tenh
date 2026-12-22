# Hàm dùng chung cho Nhẹ Tênh PC (PowerShell 5.1, tệp phải lưu UTF-8 có BOM)
$ErrorActionPreference = "SilentlyContinue"
$ProgressPreference = "SilentlyContinue"
$script:Root = Split-Path -Parent $PSScriptRoot
$script:PC = $env:COMPUTERNAME
$script:Stamp = Get-Date -Format "yyyyMMdd-HHmm"
New-Item -ItemType Directory -Force -Path (Join-Path $Root "ketqua"), (Join-Path $Root "log"), (Join-Path $Root "sao-luu") | Out-Null

. (Join-Path $PSScriptRoot "ngon-ngu.ps1")
Set-Ngu $env:NT_LANG

function Test-Admin { ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
function MB($b) { [math]::Round(([double]$b) / 1MB, 0) }
function FreeGB { [math]::Round((Get-Volume -DriveLetter C).SizeRemaining / 1GB, 2) }
# Giao diện đọc tệp này để hiện tiến độ
function Step($t) {
  Write-Host "`n=== $t ===" -ForegroundColor Cyan
  if ($env:NT_PROGRESS) { try { [IO.File]::WriteAllText($env:NT_PROGRESS, [string]$t, [Text.Encoding]::UTF8) } catch {} }
}
# New-Item -Force trên khóa registry đã có sẽ XÓA mọi giá trị cũ, nên chỉ tạo khi chưa có
function EnsureKey([string]$k) { if (-not (Test-Path -LiteralPath $k)) { New-Item -Path $k -Force | Out-Null } }
function RamLine {
  $os = Get-CimInstance Win32_OperatingSystem
  "RAM con trong: {0} / {1} GB" -f ([math]::Round($os.FreePhysicalMemory / 1MB, 1)), ([math]::Round($os.TotalVisibleMemorySize / 1MB, 1))
}
function DirSize([string]$p) {
  if (-not (Test-Path -LiteralPath $p)) { return [int64]0 }
  $o = & robocopy.exe $p "$env:TEMP\__nul_scan" /L /E /NFL /NDL /NJH /BYTES /NP /XJ /R:0 /W:0 2>$null
  $n = 0
  foreach ($l in $o) {
    if ($l -match '^\s*[^:\d]+:\s*(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s*$') { $n++; if ($n -eq 3) { return [int64]$Matches[1] } }
  }
  return [int64]0
}
function StopSvc([string]$n) {
  & sc.exe stop $n 2>&1 | Out-Null
  for ($i = 0; $i -lt 15; $i++) {
    $sv = Get-Service -Name $n
    if (-not $sv -or $sv.Status -eq 'Stopped') { return }
    Start-Sleep -Seconds 1
  }
}
function RunMsi([string]$guid) {
  $p = Start-Process -FilePath "msiexec.exe" -ArgumentList "/x", $guid, "/qn", "/norestart" -PassThru
  if (-not $p.WaitForExit(240000)) { Stop-Process -Id $p.Id -Force }
}
function RunCmd([string]$cmdline) {
  $p = Start-Process -FilePath "cmd.exe" -ArgumentList "/c", "`"$cmdline`"" -PassThru -WindowStyle Hidden
  if (-not $p.WaitForExit(600000)) { Stop-Process -Id $p.Id -Force }
}

$script:RegKeys = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
# Ung dung KHONG bao gio de xuat/go: runtime, driver, bao mat, Office, thanh phan he thong
$script:ProtectedAppRx = '(?i)^(Nhẹ Tênh|Microsoft Visual C\+\+|Microsoft \.NET|Microsoft Windows Desktop Runtime|Microsoft ASP\.NET|Microsoft Edge( WebView2.*)?$|Microsoft Update Health|Microsoft Office|Microsoft 365|Microsoft OneDrive|Update for|Security Update|Hotfix|Windows (Driver|Subsystem|Defender|Security|PC Health)|Intel|Realtek|NVIDIA|AMD |Qualcomm|Synaptics|Google Chrome$|Mozilla Firefox|ESET|Kaspersky|Bitdefender|McAfee (Total|LiveSafe)|Norton|Avast|Avira|Malwarebytes)'
$script:ProtectedPubRx = '(?i)(Intel|NVIDIA|Advanced Micro Devices|Realtek|Qualcomm)'
function IsProtectedApp($name, $pub) { ($name -match $script:ProtectedAppRx) -or ($pub -match $script:ProtectedPubRx) }

function Get-Apps([bool]$withSize = $true) {
  Get-ItemProperty $script:RegKeys | Where-Object { $_.DisplayName -and -not $_.SystemComponent -and -not $_.ParentKeyName -and $_.UninstallString } | ForEach-Object {
    $loc = [string]$_.InstallLocation
    $sz = [int64]0
    if ($withSize) {
      if ($loc -and $loc.TrimEnd('\').Length -gt 3 -and (Test-Path -LiteralPath $loc)) { $sz = DirSize $loc }
      elseif ($_.EstimatedSize) { $sz = [int64]$_.EstimatedSize * 1KB }
    }
    [pscustomobject]@{ Name = [string]$_.DisplayName; Version = [string]$_.DisplayVersion; Publisher = [string]$_.Publisher; InstallDate = [string]$_.InstallDate; Location = $loc; Uninstall = [string]$_.UninstallString; Quiet = [string]$_.QuietUninstallString; SizeMB = (MB $sz) }
  }
}
function FindAppExact([string]$name) { Get-ItemProperty $script:RegKeys | Where-Object { $_.DisplayName -eq $name -and $_.UninstallString } }

# Go 1 ung dung theo ten chinh xac. Tra ve $true neu da go xong.
function Remove-AppByName([string]$name) {
  $apps = @(FindAppExact $name)
  if ($apps.Count -eq 0) { Write-Host "  (khong thay) $name"; return $true }
  $ok = $true
  foreach ($a in $apps) {
    $us = [string]$a.UninstallString
    Write-Host "  Dang go: $name ..." -NoNewline
    if ($us -match '(?i)msiexec.*(\{[0-9A-Fa-f\-]{36}\})') { RunMsi $Matches[1] }
    elseif ($us -match '(?i)Setup\.exe.*/P\s*(\{[0-9A-Fa-f\-]{36}\})') { RunMsi $Matches[1] }
    elseif ($a.QuietUninstallString) { RunCmd ([string]$a.QuietUninstallString) }
    elseif ($us -match '(?i)Visual Studio\\Installer\\setup\.exe"?\s+uninstall') { RunCmd "$us --quiet --norestart" }
    elseif ($us -match '(?i)/uninstall\s*$') { RunCmd "$us /quiet /norestart" }
    else { RunCmd "$us /S" }
    $gone = $false
    for ($w = 0; $w -lt 45; $w++) {
      Start-Sleep -Seconds 2
      $still = @(Get-ItemProperty $script:RegKeys | Where-Object { $_.DisplayName -eq $name -and $_.UninstallString -eq $us })
      if ($still.Count -eq 0) { $gone = $true; break }
    }
    if ($gone) { Write-Host " XONG" -ForegroundColor Green } else { Write-Host " CHUA GO DUOC - go tay: Settings > Apps" -ForegroundColor Red; $ok = $false }
  }
  return $ok
}

# UserAssist: lan chay cuoi cua cac chuong trinh (de goi y ung dung it dung)
function Rot13([string]$s) {
  $sb = New-Object System.Text.StringBuilder
  foreach ($ch in $s.ToCharArray()) {
    $c = [int]$ch
    if ($c -ge 65 -and $c -le 90) { [void]$sb.Append([char]((($c - 65 + 13) % 26) + 65)) }
    elseif ($c -ge 97 -and $c -le 122) { [void]$sb.Append([char]((($c - 97 + 13) % 26) + 97)) }
    else { [void]$sb.Append($ch) }
  }
  $sb.ToString()
}
function Get-UserAssist {
  $list = New-Object System.Collections.ArrayList
  foreach ($g in (Get-ChildItem "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\UserAssist")) {
    $cnt = Get-Item -LiteralPath ($g.PSPath + "\Count")
    foreach ($n in $cnt.GetValueNames()) {
      $b = $cnt.GetValue($n)
      if ($b -is [byte[]] -and $b.Length -ge 68) {
        $ft = [BitConverter]::ToInt64($b, 60); $last = $null
        if ($ft -gt 0) { try { $last = [DateTime]::FromFileTime($ft) } catch {} }
        [void]$list.Add([pscustomobject]@{ LastRun = $last; App = (Rot13 $n) })
      }
    }
  }
  $list
}
