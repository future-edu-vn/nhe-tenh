# QUÉT (CHỈ ĐỌC). Tạo danh-sach-duyet.csv, giao diện hiện lên để người dùng tick.
. (Join-Path $PSScriptRoot "common.ps1")
$Out = Join-Path $Root "ketqua\$PC-$Stamp"
New-Item -ItemType Directory -Force -Path $Out | Out-Null
Start-Transcript -Path (Join-Path $Root "log\quet-$PC-$Stamp.txt") -Force | Out-Null
if (-not (Test-Admin)) { Write-Host "Can chay bang quyen Quan tri ." -ForegroundColor Red; Stop-Transcript | Out-Null; exit 1 }

$rows = New-Object System.Collections.ArrayList
$script:id = 0
function Row([string]$duyet, [string]$loai, [string]$nhom, [string]$muc, $mb, [string]$ghichu, [string]$muctieu, [string]$phu) {
  $script:id++
  [void]$rows.Add([pscustomobject]@{ Duyet = $duyet; Id = $script:id; Loai = $loai; Nhom = $nhom; Muc = $muc; MB = $mb; GhiChu = $ghichu; MucTieu = $muctieu; Phu = $phu })
}
$rep = New-Object System.Collections.ArrayList
function Say([string]$t) { [void]$rep.Add($t); Write-Host $t }

Step ("1/6 " + (L "q1"))
$vol = Get-Volume -DriveLetter C
$os = Get-CimInstance Win32_OperatingSystem
Say ("May: $PC | Windows: $($os.Caption) $($os.Version) | Nguoi dung: $env:USERNAME")
Say ("O C: {0} GB, con trong {1} GB" -f ([math]::Round($vol.Size/1GB,1)), ([math]::Round($vol.SizeRemaining/1GB,1)))
Say (RamLine)
Say ("Khoi dong lan cuoi: $($os.LastBootUpTime)  (so ngay chay lien tuc: $([math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays,1)))")
$phys = Get-PhysicalDisk | Select-Object -First 1
Say ("O cung: $($phys.FriendlyName) $($phys.MediaType) $($phys.HealthStatus)")

Step ("2/6 " + (L "q2"))
$safe = @(
  @($env:TEMP, (L "f_tmp")), @("C:\Windows\Temp", (L "f_wtmp")), @("C:\Windows\Logs", (L "f_log")),
  @("$env:LOCALAPPDATA\D3DSCache", (L "f_shader")), @("$env:LOCALAPPDATA\NVIDIA\DXCache", (L "f_shader")), @("$env:LOCALAPPDATA\AMD\DxCache", (L "f_shader")),
  @("C:\Windows\LiveKernelReports", (L "f_dump")), @("C:\Windows\Minidump", (L "f_dump")),
  @("C:\ProgramData\Microsoft\Windows\WER", (L "f_wer")), @("$env:LOCALAPPDATA\Microsoft\Windows\WER", (L "f_wer")),
  @("$env:LOCALAPPDATA\CrashDumps", (L "f_adump")),
  @("C:\Windows\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache", (L "f_do")),
  @("C:\Windows\SoftwareDistribution\Download", (L "f_wu")),
  @("$env:LOCALAPPDATA\pip\Cache", (L "f_cache" "pip")), @("$env:LOCALAPPDATA\npm-cache", (L "f_cache" "npm"))
)
foreach ($s in $safe) { $sz = DirSize $s[0]; if ($sz -ge 1MB) { Row "X" "XOA_NOI_DUNG" "RAC AN TOAN" $s[1] (MB $sz) (L "d_auto") $s[0] "" } }
$brow = @("$env:LOCALAPPDATA\Google\Chrome\User Data", "$env:LOCALAPPDATA\Microsoft\Edge\User Data", "$env:LOCALAPPDATA\CocCoc\Browser\User Data", "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data")
foreach ($b in $brow) {
  foreach ($d in (Get-ChildItem -LiteralPath $b -Directory -Recurse -Depth 3 -Force | Where-Object { @("Cache", "Code Cache", "GPUCache") -contains $_.Name })) {
    $sz = DirSize $d.FullName
    if ($sz -ge 5MB) { Row "X" "XOA_NOI_DUNG" "RAC AN TOAN" (L "f_web") (MB $sz) (L "d_web") $d.FullName "" }
  }
}
$th = (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" -Filter "thumbcache_*.db" -Force | Measure-Object -Property Length -Sum).Sum
if ($th -ge 5MB) { Row "X" "XOA_THUMBCACHE" "RAC AN TOAN" (L "f_thumb") (MB $th) (L "d_auto") "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" "" }

Step ("3/6 " + (L "q3"))
$review = New-Object System.Collections.ArrayList
foreach ($c in (Get-ChildItem "$env:USERPROFILE\.cache" -Directory -Force)) { [void]$review.Add(@($c.FullName, (L "f_cache" $c.Name), (L "d_slow"))) }
[void]$review.Add(@("$env:USERPROFILE\.gradle\caches", (L "f_cache" "Gradle"), (L "d_slow")))
[void]$review.Add(@("$env:USERPROFILE\.lmstudio", (L "f_ai" "LM Studio"), (L "d_ai")))
[void]$review.Add(@("$env:USERPROFILE\.android\cache", (L "f_cache" "Android SDK"), (L "d_re")))
foreach ($b in @("$env:LOCALAPPDATA\Google\Chrome\User Data", "$env:LOCALAPPDATA\Microsoft\Edge\User Data", "$env:LOCALAPPDATA\CocCoc\Browser\User Data")) {
  [void]$review.Add(@((Join-Path $b "OptGuideOnDeviceModel"), (L "f_ai" (Split-Path (Split-Path $b) -Leaf)), (L "d_auto")))
}
foreach ($d in (Get-ChildItem "$env:LOCALAPPDATA" -Directory -Force | Where-Object { $_.Name -match '(?i)updater$' })) {
  if (Get-ChildItem $d.FullName -Filter *.exe -Recurse -Depth 1 -Force -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 50MB }) {
    [void]$review.Add(@($d.FullName, (L "f_inst" $d.Name), (L "d_inst")))
  }
}
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$rac = DirSize "C:\`$Recycle.Bin\$sid"
if ($rac -ge 1MB) { Row "" "THUNG_RAC" "CAN XEM" (L "f_bin") (MB $rac) (L "d_bin") "C:" "" }
if (Test-Path "C:\Windows.old") { Row "" "WINDOWS_CU" "CAN XEM" (L "f_old") (MB (DirSize "C:\Windows.old")) (L "d_old") "cleanmgr" "" }
foreach ($r in $review) {
  $sz = DirSize $r[0]
  if ($sz -ge 20MB) { Row "" "XOA_THU_MUC" "CAN XEM" $r[1] (MB $sz) $r[2] $r[0] "" }
}

Step ("4/6 " + (L "q4"))
# Ứng dụng Windows cài sẵn mà nhiều người không dùng. Cài lại được từ Store. Không có mục nào thuộc phần lõi.
$sanCo = "Clipchamp.Clipchamp", "Microsoft.549981C3F5F10", "Microsoft.BingNews", "Microsoft.BingSearch", "Microsoft.BingWeather", "Microsoft.Copilot", "Microsoft.GetHelp", "Microsoft.Getstarted", "Microsoft.Microsoft3DViewer", "Microsoft.MicrosoftOfficeHub", "Microsoft.MicrosoftSolitaireCollection", "Microsoft.MixedReality.Portal", "Microsoft.People", "Microsoft.PowerAutomateDesktop", "Microsoft.SkypeApp", "Microsoft.Todos", "Microsoft.WindowsFeedbackHub", "Microsoft.WindowsMaps", "Microsoft.YourPhone", "Microsoft.ZuneVideo", "Microsoft.Windows.DevHome", "MicrosoftCorporationII.MicrosoftFamily", "MicrosoftTeams"
$ua = @(Get-UserAssist)
$sus = '(?i)bright ?(vpn|data)|supportassist|techhub|toolbar|driver ?booster|ccleaner|conduit|opera ?gx|pc ?accelerat|speedup|registry ?clean'
$apps = Get-Apps $true | Sort-Object SizeMB -Descending
foreach ($a in $apps) {
  if (IsProtectedApp $a.Name $a.Publisher) { continue }
  $tok = ($a.Name -split '[^A-Za-z0-9]' | Where-Object { $_.Length -ge 4 } | Select-Object -First 1)
  $last = $null
  if ($tok) { $last = ($ua | Where-Object { $_.LastRun -and $_.App -like "*$tok*" } | Sort-Object LastRun -Descending | Select-Object -First 1).LastRun }
  $when = if ($last) { L "last" ([int][math]::Floor(((Get-Date) - $last).TotalDays)) } else { L "a_none" }
  $flag = if ($a.Name -match $sus) { (L "a_bg") + ". " } else { "" }
  Row "" "GO_UNG_DUNG" "UNG DUNG" $a.Name $a.SizeMB ($flag + $when + ". " + $a.Publisher) $a.Name ""
}
foreach ($p in (Get-AppxPackage -AllUsers | Where-Object { -not $_.IsFramework -and $_.SignatureKind -ne "System" -and $_.Publisher -notmatch 'Microsoft' -and $_.Name -notmatch '(?i)Microsoft|Windows|NVIDIA|Intel|Realtek|AppUp|Store|Defender' })) {
  $sz = DirSize $p.InstallLocation
  Row "" "GO_APPX" "UNG DUNG (Store)" $p.Name (MB $sz) (L "a_store" $p.Version) $p.Name ""
}

foreach ($p in (Get-AppxPackage | Where-Object { $sanCo -contains $_.Name -and -not $_.NonRemovable })) {
  $tenApp = [string](Get-AppxPackageManifest $p).Package.Properties.DisplayName
  if (-not $tenApp -or $tenApp -like "ms-resource:*") { $tenApp = ($p.Name -replace '^Microsoft(CorporationII)?\.', '') }
  Row "" "GO_APPX" "UNG DUNG CO SAN" $tenApp (MB (DirSize $p.InstallLocation)) (L "d_store") $p.Name ""
}

Step ("5/6 " + (L "q5"))
$procs = Get-Process | Group-Object Name | ForEach-Object { [pscustomobject]@{ MB = [math]::Round(($_.Group | Measure-Object -Property WorkingSet64 -Sum).Sum / 1MB); Count = $_.Count; Name = $_.Name } } | Sort-Object MB -Descending
Say "`nTop 15 tien trinh dung RAM:"
$procs | Select-Object -First 15 | ForEach-Object { Say ("  {0,6} MB  x{1,-3} {2}" -f $_.MB, $_.Count, $_.Name) }
$protStart = '(?i)SecurityHealth|Realtek|RtkAud|Waves|Intel|igfx|IGCC|NVIDIA|Synaptics|Defender|Antivir'
$runKeys = @(
  @{ Run = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" },
  @{ Run = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" },
  @{ Run = "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" }
)
foreach ($k in $runKeys) {
  if (-not (Test-Path $k.Run)) { continue }
  $item = Get-Item $k.Run
  foreach ($n in $item.GetValueNames()) {
    if (-not $n -or $n -match $protStart) { continue }
    $cmd = [string]$item.GetValue($n)
    $exe = [IO.Path]::GetFileNameWithoutExtension(($cmd -replace '^"?([^"]*?\.exe).*$', '$1'))
    $ram = ($procs | Where-Object { $_.Name -eq $exe } | Select-Object -First 1).MB
    $note = if ($ram) { (L "s_ram" $ram) + ". " } else { "" }
    Row "" "TAT_KHOI_DONG" "KHOI DONG" $n $ram ($note + (L "s_only")) $n $k.Run
  }
}
foreach ($f in (Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup" -Force -Filter *.lnk)) {
  if ($f.Name -match $protStart) { continue }
  $hive = if ($f.FullName -like "$env:ProgramData*") { "HKLM" } else { "HKCU" }
  Row "" "TAT_KHOI_DONG_FOLDER" "KHOI DONG" $f.BaseName "" (L "s_only") $f.Name $hive
}
foreach ($t in (Get-ScheduledTask | Where-Object { $_.TaskPath -notlike "\Microsoft\*" -and $_.State -ne "Disabled" })) {
  $act = ($t.Actions | ForEach-Object { $_.Execute }) -join "; "
  Row "" "TAT_TAC_VU" "TAC VU DINH KY" $t.TaskName "" (L "t_run" $act) $t.TaskName $t.TaskPath
}

Step ("6/6 " + (L "q6"))
$hib = Get-Item "C:\hiberfil.sys" -Force
if ($hib) { Row "" "TAT_HIBERNATE" "HE THONG" (L "h_name") (MB $hib.Length) (L "h_d") "powercfg -h off" "" }
Row "" "DON_THANH_PHAN" "HE THONG" (L "f_comp") "" (L "d_comp") "dism" ""
Row "" "TAT_EDGE_NEN" "HE THONG" (L "e_name") "" (L "e_d") "Edge policy" ""

# Bao cao
Say "`nFile lon (tu 500 MB, chi de tham khao - KHONG tu xoa):"
$mask = 0x1000 -bor 0x40000 -bor 0x400000
$big = New-Object System.Collections.ArrayList
foreach ($r in @("C:\Users", "C:\ProgramData", "C:\Program Files", "C:\Program Files (x86)")) {
  Get-ChildItem -LiteralPath $r -Recurse -File -Force | Where-Object { $_.Length -ge 500MB -and (([int]$_.Attributes -band $mask) -eq 0) } | ForEach-Object { [void]$big.Add([pscustomobject]@{ MB = (MB $_.Length); Path = $_.FullName; LastWrite = $_.LastWriteTime.ToString("dd/MM/yyyy") }) }
}
$big | Sort-Object MB -Descending | Select-Object -First 30 | ForEach-Object { Say ("  {0,6} MB  {1}  ({2})" -f $_.MB, $_.Path, $_.LastWrite) }

# Xuat CSV (UTF-8 co BOM, mo duoc bang Excel)
$csv = Join-Path $Out "danh-sach-duyet.csv"
$rows | Export-Csv $csv -NoTypeInformation -Encoding UTF8
$rep | Out-File (Join-Path $Out "bao-cao.txt") -Encoding UTF8
$tot = ($rows | Where-Object { $_.Duyet -eq "X" } | Measure-Object -Property MB -Sum).Sum
Write-Host "`nHOAN TAT QUET (khong thay doi gi tren may)." -ForegroundColor Green
Write-Host "Danh sach duyet: $csv" -ForegroundColor Green
Write-Host "Da tick san 'X' cho nhom RAC AN TOAN (~$tot MB). Cac nhom khac de trong." -ForegroundColor Green
Stop-Transcript | Out-Null
