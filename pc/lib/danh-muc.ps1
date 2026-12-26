# Danh mục "Tăng tốc và riêng tư" và "Khởi động cùng Windows". Chỉ khai báo và đọc; chinh.ps1 mới ghi.
# Mỗi mục tắt đi là trả về đúng giá trị trước khi Nhẹ Tênh chạm vào (lưu trong sao-luu\goc-windows.json).

# Ứng dụng chạy bằng quyền Quản trị, có thể là tài khoản khác. Thiết lập cá nhân phải ghi cho người đang ngồi máy.
function Get-SidNguoiDung {
  try {
    $phien = (Get-Process -Id $PID).SessionId
    $e = Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" | Where-Object { $_.SessionId -eq $phien } | Select-Object -First 1
    if ($e) {
      $s = [string](Invoke-CimMethod -InputObject $e -MethodName GetOwnerSid).Sid
      $k = if ($s) { [Microsoft.Win32.Registry]::Users.OpenSubKey($s) }
      if ($k) { $k.Close(); return $s }
    }
  } catch {}
  [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
}
$script:SidND = Get-SidNguoiDung
$script:BanWin = [Environment]::OSVersion.Version.Build

# Khóa viết gọn: U\ = người dùng, M\ = cả máy, D\ = màn hình đăng nhập
function Get-GocKhoa([string]$k) {
  $con = $k.Substring(2)
  switch ($k.Substring(0, 2)) {
    "U\" { , @([Microsoft.Win32.Registry]::Users, "$script:SidND\$con") }
    "D\" { , @([Microsoft.Win32.Registry]::Users, ".DEFAULT\$con") }
    "M\" { , @([Microsoft.Win32.Registry]::LocalMachine, $con) }
    default { throw "Khoa la: $k" }
  }
}
function Open-Khoa([string]$k, [bool]$ghi = $false) {
  $g = Get-GocKhoa $k
  if ($ghi) { $g[0].CreateSubKey($g[1]) } else { $g[0].OpenSubKey($g[1]) }
}
function Read-GiaTri([string]$k, [string]$ten) {
  $o = Open-Khoa $k
  if (-not $o) { return @{ co = $false; kieu = ""; gt = $null } }
  try {
    if (@($o.GetValueNames()) -notcontains $ten) { return @{ co = $false; kieu = ""; gt = $null } }
    @{ co = $true; kieu = [string]$o.GetValueKind($ten); gt = $o.GetValue($ten, $null, "DoNotExpandEnvironmentNames") }
  } finally { $o.Close() }
}
# V khóa tên giá-trị-khi-bật giá-trị-khi-tắt. Bỏ trống giá trị tắt = xóa đi, Windows dùng mặc định
function V([string]$k, [string]$ten, $bat, $tat = $null) { @{ khoa = $k; ten = $ten; bat = $bat; tat = $tat } }

$NC = "U\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
$CDM = "U\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
$CV = "U\Software\Microsoft\Windows\CurrentVersion"
$CS = "M\SOFTWARE\Policies\Microsoft\Windows"
$HieuNang = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
$CanBang = "381b4222-f694-41f0-9685-ff5bb260df2e"
# ma: khóa tên trong tệp ngôn ngữ; mota: khóa mô tả; khuyen: nằm trong "Chọn mục khuyên dùng"; can: cần cân nhắc; tu/den: bản Windows
$DanhMuc = @(
  @{ ma = "w_anim";  nhom = "g_speed"; khuyen = 1; v = @((V "U\Control Panel\Desktop\WindowMetrics" "MinAnimate" "0" "1"), (V $NC "TaskbarAnimations" 0 1)) },
  @{ ma = "w_trans"; nhom = "g_speed"; khuyen = 1; v = @(, (V "$CV\Themes\Personalize" "EnableTransparency" 0 1)) },
  @{ ma = "w_menu";  nhom = "g_speed"; khuyen = 1; v = @(, (V "U\Control Panel\Desktop" "MenuShowDelay" "100" "400")) },
  @{ ma = "w_dvr";   nhom = "g_speed"; khuyen = 1; mota = "w_dvr_d"; v = @((V "U\System\GameConfigStore" "GameDVR_Enabled" 0 1), (V "$CV\GameDVR" "AppCaptureEnabled" 0 1)) },
  @{ ma = "w_do";    nhom = "g_speed"; khuyen = 1; mota = "w_do_d"; v = @(, (V "$CS\DeliveryOptimization" "DODownloadMode" 0)) },
  @{ ma = "w_bg";    nhom = "g_speed"; can = 1; mota = "w_bg_d"; v = @(, (V "$CS\AppPrivacy" "LetAppsRunInBackground" 2)) },
  @{ ma = "w_index"; nhom = "g_speed"; can = 1; mota = "w_index_d"; dv = "WSearch"; v = @(, (V "M\SYSTEM\CurrentControlSet\Services\WSearch" "Start" 4 2)) },
  @{ ma = "w_power"; nhom = "g_speed"; can = 1; mota = "w_power_d"; dien = 1; v = @() },

  @{ ma = "p_tele";  nhom = "g_priv"; khuyen = 1; v = @((V "$CS\DataCollection" "AllowTelemetry" 1), (V "$CV\Privacy" "TailoredExperiencesWithDiagnosticDataEnabled" 0 1)) },
  @{ ma = "p_ad";    nhom = "g_priv"; khuyen = 1; v = @(, (V "$CV\AdvertisingInfo" "Enabled" 0 1)) },
  @{ ma = "p_act";   nhom = "g_priv"; khuyen = 1; v = @((V "$CS\System" "PublishUserActivities" 0), (V "$CS\System" "UploadUserActivities" 0)) },
  @{ ma = "p_type";  nhom = "g_priv"; v = @((V "U\Software\Microsoft\InputPersonalization" "RestrictImplicitTextCollection" 1 0), (V "U\Software\Microsoft\InputPersonalization" "RestrictImplicitInkCollection" 1 0)) },
  @{ ma = "p_loc";   nhom = "g_priv"; can = 1; mota = "p_loc_d"; v = @(, (V "M\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" "Value" "Deny" "Allow")) },

  @{ ma = "a_sug";   nhom = "g_ads"; khuyen = 1; v = @((V $CDM "SilentInstalledAppsEnabled" 0 1), (V $CDM "SystemPaneSuggestionsEnabled" 0 1), (V $CDM "SoftLandingEnabled" 0 1), (V $CDM "SubscribedContent-310093Enabled" 0 1), (V $CDM "SubscribedContent-338388Enabled" 0 1), (V $CDM "SubscribedContent-338389Enabled" 0 1), (V $CDM "SubscribedContent-338393Enabled" 0 1), (V $CDM "SubscribedContent-353694Enabled" 0 1), (V $CDM "SubscribedContent-353696Enabled" 0 1), (V "$CV\UserProfileEngagement" "ScoobeSystemSettingEnabled" 0 1)) },
  @{ ma = "a_lock";  nhom = "g_ads"; khuyen = 1; v = @((V $CDM "RotatingLockScreenOverlayEnabled" 0 1), (V $CDM "SubscribedContent-338387Enabled" 0 1)) },
  @{ ma = "a_sync";  nhom = "g_ads"; khuyen = 1; v = @(, (V $NC "ShowSyncProviderNotifications" 0 1)) },
  @{ ma = "a_start"; nhom = "g_ads"; khuyen = 1; tu = 22000; v = @(, (V $NC "Start_IrisRecommendations" 0 1)) },
  @{ ma = "a_bing";  nhom = "g_ads"; khuyen = 1; mota = "a_bing_d"; v = @(, (V "U\Software\Policies\Microsoft\Windows\Explorer" "DisableSearchBoxSuggestions" 1)) },
  @{ ma = "a_wid";   nhom = "g_ads"; tu = 22000; v = @(, (V "M\SOFTWARE\Policies\Microsoft\Dsh" "AllowNewsAndInterests" 0)) },
  @{ ma = "a_feed";  nhom = "g_ads"; den = 19045; v = @(, (V "$CS\Windows Feeds" "EnableFeeds" 0)) },

  @{ ma = "i_recall"; nhom = "g_ai"; khuyen = 1; tu = 26100; mota = "i_recall_d"; v = @(, (V "$CS\WindowsAI" "DisableAIDataAnalysis" 1)) },
  @{ ma = "i_click";  nhom = "g_ai"; tu = 26100; v = @(, (V "$CS\WindowsAI" "DisableClickToDo" 1)) },

  @{ ma = "c_ext";   nhom = "g_look"; mota = "c_ext_d"; v = @(, (V $NC "HideFileExt" 0 1)) },
  @{ ma = "c_hid";   nhom = "g_look"; v = @(, (V $NC "Hidden" 1 2)) },
  @{ ma = "c_pc";    nhom = "g_look"; v = @(, (V $NC "LaunchTo" 1 2)) },
  @{ ma = "c_dark";  nhom = "g_look"; v = @((V "$CV\Themes\Personalize" "AppsUseLightTheme" 0 1), (V "$CV\Themes\Personalize" "SystemUsesLightTheme" 0 1)) },
  @{ ma = "c_left";  nhom = "g_look"; tu = 22000; v = @(, (V $NC "TaskbarAl" 0 1)) },
  @{ ma = "c_menu";  nhom = "g_look"; tu = 22000; xoaKhoa = "U\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}"; v = @(, (V "U\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" "" "")) },
  @{ ma = "c_end";   nhom = "g_look"; tu = 22631; mota = "c_end_d"; v = @(, (V "$NC\TaskbarDeveloperSettings" "TaskbarEndTask" 1 0)) },
  @{ ma = "c_task";  nhom = "g_look"; v = @(, (V $NC "ShowTaskViewButton" 0 1)) },
  @{ ma = "c_find";  nhom = "g_look"; v = @(, (V "$CV\Search" "SearchboxTaskbarMode" 1 2)) },
  @{ ma = "c_clip";  nhom = "g_look"; mota = "c_clip_d"; v = @(, (V "U\Software\Microsoft\Clipboard" "EnableClipboardHistory" 1 0)) },
  @{ ma = "c_num";   nhom = "g_look"; v = @((V "D\Control Panel\Keyboard" "InitialKeyboardIndicators" "2" "2147483648"), (V "U\Control Panel\Keyboard" "InitialKeyboardIndicators" "2" "0")) },
  @{ ma = "c_stick"; nhom = "g_look"; mota = "c_stick_d"; v = @(, (V "U\Control Panel\Accessibility\StickyKeys" "Flags" "506" "510")) },
  @{ ma = "c_mouse"; nhom = "g_look"; mota = "c_mouse_d"; v = @((V "U\Control Panel\Mouse" "MouseSpeed" "0" "1"), (V "U\Control Panel\Mouse" "MouseThreshold1" "0" "6"), (V "U\Control Panel\Mouse" "MouseThreshold2" "0" "10")) }
)
function Get-CheDoDien { if ((& powercfg.exe /getactivescheme) -join " " -match '([0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12})') { $Matches[1] } }
# Mục nào hợp với máy này
function Test-Hop($m) {
  if ($m.tu -and $script:BanWin -lt $m.tu) { return $false }
  if ($m.den -and $script:BanWin -gt $m.den) { return $false }
  if ($m.dv -and -not (Get-Service -Name $m.dv -ErrorAction SilentlyContinue)) { return $false }
  if ($m.dien -and -not ((& powercfg.exe /list) -match $HieuNang)) { return $false }   # nhiều laptop mới không có chế độ này
  $true
}
function Test-Bat($m) {
  if ($m.dien) { return ((Get-CheDoDien) -eq $HieuNang) }
  foreach ($x in $m.v) { $c = Read-GiaTri $x.khoa $x.ten; if (-not $c.co -or [string]$c.gt -ne [string]$x.bat) { return $false } }
  $true
}

# ---------- Giá trị gốc ----------
$script:TepGoc = Join-Path (Split-Path -Parent $PSScriptRoot) "sao-luu\goc-windows.json"
function Read-Goc {
  $h = @{}
  if (Test-Path $script:TepGoc) { $j = Get-Content $script:TepGoc -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($p in $j.PSObject.Properties) { $h[$p.Name] = $p.Value } }
  $h
}

# ---------- Khởi động cùng Windows ----------
$script:BoQuaKD = '(?i)SecurityHealth|Realtek|RtkAud|Waves|Intel|igfx|IGCC|NVIDIA|Synaptics|Defender|Antivir'
function Get-KhoiDong {
  $duyet = "Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved"
  $o = @()
  $hoSo = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$script:SidND" -ErrorAction SilentlyContinue).ProfileImagePath
  if (-not $hoSo) { $hoSo = $env:USERPROFILE }
  foreach ($n in @("U\Software\Microsoft\Windows\CurrentVersion\Run", "U\$duyet\Run"), @("M\Software\Microsoft\Windows\CurrentVersion\Run", "M\$duyet\Run"), @("M\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run", "M\$duyet\Run32")) {
    $k = Open-Khoa $n[0]
    if (-not $k) { continue }
    foreach ($t in $k.GetValueNames()) { if ($t -and $t -notmatch $script:BoQuaKD) { $o += @{ ten = $t; lenh = [string]$k.GetValue($t); khoa = $n[1]; gt = $t } } }
    $k.Close()
  }
  foreach ($n in @("$hoSo\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup", "U\$duyet\StartupFolder"), @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup", "M\$duyet\StartupFolder")) {
    foreach ($f in @(Get-ChildItem -LiteralPath $n[0] -Filter *.lnk -Force -ErrorAction SilentlyContinue)) { if ($f.Name -notmatch $script:BoQuaKD) { $o += @{ ten = $f.BaseName; lenh = $f.FullName; khoa = $n[1]; gt = $f.Name } } }
  }
  foreach ($x in $o) {
    $c = Read-GiaTri $x.khoa $x.gt
    $x.id = "$($x.khoa)|$($x.gt)"
    $x.bat = -not ($c.co -and $c.gt -is [byte[]] -and $c.gt.Length -and ($c.gt[0] -band 1))   # số lẻ = đã tắt
  }
  , @($o | Sort-Object { $_.ten })
}
