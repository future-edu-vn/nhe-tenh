# Nhẹ Tênh PC - giao diện. Mở bằng "Nhe Tenh PC.bat". Tệp phải lưu UTF-8 có BOM.
param([switch]$SelfTest, [string]$OutDir = "")
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing
$Root = $PSScriptRoot
$Lib = Join-Path $Root "lib"
$Data = Join-Path $Root "du-lieu"
$LoiDir = Join-Path $Data "loi"
New-Item -ItemType Directory -Force -Path $Data, $LoiDir | Out-Null
. (Join-Path $Lib "ngon-ngu.ps1")
. (Join-Path $Lib "danh-muc.ps1")
$CfgFile = Join-Path $Data "cai-dat.json"
$Version = (Get-Content (Join-Path $Root "VERSION") -TotalCount 1).Trim()

Add-Type -TypeDefinition @"
using System.ComponentModel;
public class NtItem : INotifyPropertyChanged {
  bool c;
  public event PropertyChangedEventHandler PropertyChanged;
  public bool Chon { get { return c; } set { c = value; if (PropertyChanged != null) PropertyChanged(this, new PropertyChangedEventArgs("Chon")); } }
  public string Id { get; set; }
  public string Nhom { get; set; }
  public string Ten { get; set; }
  public string MoTa { get; set; }
  public bool Go { get; set; }
  public bool Goc { get; set; }
  public string DungLuong { get; set; }
  public double MB { get; set; }
}
"@

# ---------- Cài đặt ----------
$Cfg = @{ giaoDien = -1; guiLoi = $null; tuCapNhat = $true; ngonNgu = "" }
if (Test-Path $CfgFile) {
  try { $j = Get-Content $CfgFile -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($k in @("giaoDien", "guiLoi", "tuCapNhat", "ngonNgu")) { if ($null -ne $j.$k) { $Cfg[$k] = $j.$k } } } catch {}
}
Set-Ngu ([string]$Cfg.ngonNgu)
function Save-Cfg { $Cfg | ConvertTo-Json | Out-File $CfgFile -Encoding UTF8 }

# ---------- Báo lỗi: chỉ ghi khi chưa từ chối, chỉ gửi khi đã đồng ý ----------
function Write-Loi($where, $err) {
  if ($Cfg.guiLoi -eq $false) { return }
  try {
    $t = "$($err.Exception.GetType().FullName): $($err.Exception.Message)`n$($err.ScriptStackTrace)"
    $t = $t -replace '(?i)[a-z]:\\[^\r\n:"]*\\', '' -replace '\S+@\S+', '<email>' -replace '\d{6,}', '<num>'
    if ($env:USERNAME) { $t = $t -replace [regex]::Escape($env:USERNAME), '<user>' }
    if ($env:COMPUTERNAME) { $t = $t -replace [regex]::Escape($env:COMPUTERNAME), '<pc>' }
    if ($t.Length -gt 6000) { $t = $t.Substring(0, 6000) }
    $sha = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes("$where|$($err.Exception.GetType().FullName)|$($err.InvocationInfo.ScriptLineNumber)"))
    $fp = -join ($sha[0..5] | ForEach-Object { $_.ToString("x2") })
    if (@(Get-ChildItem $LoiDir -Filter *.json).Count -ge 20) { return }
    @{ app = "pc"; version = $Version; os = "Windows $([Environment]::OSVersion.Version)"; device = "PC"; type = "handled"; where = $where; fingerprint = $fp; detail = $t } |
      ConvertTo-Json | Out-File (Join-Path $LoiDir "$fp.json") -Encoding UTF8
  } catch {}
}
function Start-Mang($viec, [int]$cho = 0) {
  Start-Process powershell.exe -WindowStyle Hidden -PassThru -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$Lib\mang.ps1`" -Viec $viec -ChoPid $cho"
}

# ---------- 5 giao diện ----------
$Skins = @(
  @{ font = "Segoe UI"; nen = "#EAF1F0"; the = "#FFFFFF"; chu = "#12302E"; phu = "#4A6664"; chinh = "#0B5D57"; trenChinh = "#FFFFFF"; nhat = "#DDEBE9"; bao = "#A23B12"; tot = "#0B5D57"; bo = 14; co = 1.0; vien = 0 },
  @{ font = "Segoe UI"; nen = "#FFFFFF"; the = "#FFFFFF"; chu = "#000000"; phu = "#333333"; chinh = "#0A3FC4"; trenChinh = "#FFFFFF"; nhat = "#FFE66B"; bao = "#A81B1B"; tot = "#0B5D1E"; bo = 18; co = 1.25; vien = 2 },
  @{ font = "Bahnschrift, Segoe UI"; nen = "#14181D"; the = "#1D232A"; chu = "#F1F4F7"; phu = "#C3CCD5"; chinh = "#FFB000"; trenChinh = "#14181D"; nhat = "#2C353F"; bao = "#FFB000"; tot = "#7CD992"; bo = 12; co = 1.0; vien = 0 },
  @{ font = "Segoe UI"; nen = "#F4EEF7"; the = "#FFFFFF"; chu = "#2B1733"; phu = "#65506E"; chinh = "#7A2E8E"; trenChinh = "#FFFFFF"; nhat = "#EBDDF0"; bao = "#B3340A"; tot = "#1E6B3A"; bo = 22; co = 1.08; vien = 0 },
  @{ font = "Segoe UI"; nen = "#FFFFFF"; the = "#F1F5F9"; chu = "#17324D"; phu = "#48617A"; chinh = "#17324D"; trenChinh = "#FFFFFF"; nhat = "#A9D3FF"; bao = "#B3261E"; tot = "#0E6B47"; bo = 24; co = 1.05; vien = 0 }
)
function Skin { if ($Cfg.giaoDien -ge 0 -and $Cfg.giaoDien -lt 5) { $Skins[[int]$Cfg.giaoDien] } else { $Skins[0] } }
function X([string]$s) { [Security.SecurityElement]::Escape($s) }
function Co([double]$n) { [math]::Round($n * (Skin).co) }
$NS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'

function Txt([string]$t, [double]$size = 15, [string]$mau = "", [switch]$Dam, [string]$le = "0", [string]$can = "Left") {
  if (-not $mau) { $mau = (Skin).chu }
  $w = if ($Dam) { "Bold" } else { "Normal" }
  "<TextBlock Text=""$(X $t)"" FontSize=""$(Co $size)"" Foreground=""$mau"" FontWeight=""$w"" Margin=""$le"" TextAlignment=""$can"" TextWrapping=""Wrap""/>"
}
function Nut([string]$name, [string]$t, [string]$kieu = "phu", [double]$cao = 46, [double]$size = 15, [string]$le = "0,8,0,0") {
  $k = Skin
  switch ($kieu) {
    "chinh" { $bg = $k.chinh; $fg = $k.trenChinh; $bd = $k.chinh }
    "vien"  { $bg = $k.nen; $fg = $k.chu; $bd = $k.chu }
    default { $bg = $k.nhat; $fg = $k.chu; $bd = $k.nhat }
  }
  "<Button Name=""$name"" Style=""{DynamicResource Nut}"" Background=""$bg"" Foreground=""$fg"" BorderBrush=""$bd"" MinHeight=""$(Co $cao)"" FontSize=""$(Co $size)"" Margin=""$le"" Tag=""$($k.bo)"" Content=""$(X $t)""/>"
}
function The([string]$body, [string]$nen = "", [string]$le = "0,0,0,14") {
  $k = Skin
  if (-not $nen) { $nen = $k.the }
  "<Border Background=""$nen"" CornerRadius=""$($k.bo)"" Padding=""22,18"" Margin=""$le"" BorderThickness=""$($k.vien)"" BorderBrush=""$($k.chu)""><StackPanel>$body</StackPanel></Border>"
}

# ---------- Số liệu ----------
$SoLieu = @{ ramSo = 0; ram = 0; ramGB = ""; trong = 0; diaPt = 0; khoiDong = 0; may = "" }
function Read-SoLieu {
  try {
    $os = Get-CimInstance Win32_OperatingSystem
    $SoLieu.ram = [int](100 - 100 * $os.FreePhysicalMemory / $os.TotalVisibleMemorySize)
    $SoLieu.ramSo = $os.TotalVisibleMemorySize / 1MB
    $SoLieu.ramGB = "{0:N1} GB" -f ($os.TotalVisibleMemorySize / 1MB)
    $SoLieu.may = $os.Caption -replace 'Microsoft ', ''
    $d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    $SoLieu.trong = [math]::Round($d.FreeSpace / 1GB, 1)
    $SoLieu.diaPt = [int](100 - 100 * $d.FreeSpace / $d.Size)
  } catch { Write-Loi "so-lieu" $_ }
}
$Items = New-Object 'System.Collections.ObjectModel.ObservableCollection[NtItem]'
$Chinh = New-Object 'System.Collections.ObjectModel.ObservableCollection[NtItem]'   # trang tăng tốc và trang khởi động
$script:Ram = $null
$script:CsvFile = ""
$script:BanMoi = ""
function KetLuan {
  if ($SoLieu.diaPt -ge 90) { L "v_disk" }
  elseif ($SoLieu.ram -ge 80) { L "v_ram" }
  elseif ($SoLieu.diaPt -ge 75) { L "v_some" }
  else { L "v_ok" }
}
function TomTat { "$(L "ram_used"): $($SoLieu.ram)%. $(L "disk"): $(L "free") $($SoLieu.trong) GB." }
function TenNutQuet { if ($Items.Count) { L "see" $Items.Count } else { L "scan" } }

# ---------- Trang chủ theo từng giao diện ----------
function Home-Xaml {
  $k = Skin
  $quet = TenNutQuet
  $mauRam = if ($SoLieu.ram -ge 80) { $k.bao } else { $k.tot }
  $mauDia = if ($SoLieu.diaPt -ge 85) { $k.bao } else { $k.tot }
  $moi = if ($script:BanMoi) { The ((Txt (L "upd_new" $script:BanMoi) 16 -Dam) + (Nut "bCapNhat" (L "upd_now"))) $k.nhat } else { "" }
  $body = switch ([math]::Max(0, [int]$Cfg.giaoDien)) {
    1 {
      (Txt (KetLuan) 36 -Dam -le "0,10,0,6") + (Txt (TomTat) 19 -le "0,0,0,18") +
      (Nut "bQuet" $quet "chinh" 96 26) + (Nut "bCongCu" (L "tools") "vien" 66 19 "0,14,0,0") + (Nut "bHoanTac" (L "restore") "vien" 66 19 "0,14,0,0") + (Nut "bCaiDat" (L "settings") "vien" 66 19 "0,14,0,0")
    }
    2 {
      $goc = 270 * $SoLieu.ram / 100; $rad = ($goc + 135) * [math]::PI / 180
      $x = [math]::Round(150 + 120 * [math]::Cos($rad), 1).ToString([Globalization.CultureInfo]::InvariantCulture); $y = [math]::Round(150 + 120 * [math]::Sin($rad), 1).ToString([Globalization.CultureInfo]::InvariantCulture)
      $lon = if ($goc -gt 180) { 1 } else { 0 }
      "<Grid><Grid.ColumnDefinitions><ColumnDefinition Width=""340""/><ColumnDefinition/></Grid.ColumnDefinitions>
      <Grid Width=""300"" Height=""262"" HorizontalAlignment=""Left"" FlowDirection=""LeftToRight"">
        <Path Stroke=""$($k.nhat)"" StrokeThickness=""18"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Data=""M65.1,234.9 A120,120 0 1 1 234.9,234.9""/>
        <Path Stroke=""$($k.chinh)"" StrokeThickness=""18"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Data=""M65.1,234.9 A120,120 0 $lon 1 $x,$y""/>
        <StackPanel VerticalAlignment=""Center"">$(Txt (L "ram_used") 15 $k.phu -can Center)$(Txt "$($SoLieu.ram)%" 58 -Dam -can Center)</StackPanel></Grid>
      <StackPanel Grid.Column=""1"" VerticalAlignment=""Center"">$(Txt (KetLuan) 25 -Dam)$(Txt "$(L "disk"): $(L "free") $($SoLieu.trong) GB" 17 $k.phu -le "0,8,0,4")$(Txt $SoLieu.may 15 $k.phu -le "0,0,0,8")$(Nut "bQuet" $quet "chinh" 60 19)$(Nut "bCongCu" (L "tools"))$(Nut "bHoanTac" (L "undo"))$(Nut "bCaiDat" (L "settings"))</StackPanel></Grid>"
    }
    3 {
      $bb = { param($t) "<Border Background=""$($k.the)"" CornerRadius=""18"" Padding=""18,13"" Margin=""0,0,0,10"" HorizontalAlignment=""Left"" MaxWidth=""620"">$(Txt $t 17)</Border>" }
      (& $bb (L "hello" $SoLieu.may)) + (& $bb "$(TomTat) $(KetLuan).") +
      (& $bb $(if ($Items.Count) { L "ask_see" $Items.Count } else { (L "scan_note") + "`n" + (L "ask_scan") })) +
      "<StackPanel MaxWidth=""520"" HorizontalAlignment=""Left"" Width=""520"" Margin=""0,14,0,0"">" + (Nut "bQuet" (L "start") "chinh" 58 18) + (Nut "bCongCu" (L "tools")) + (Nut "bHoanTac" (L "restore")) + (Nut "bCaiDat" (L "settings")) + "</StackPanel>"
    }
    4 {
      $khoi = { param($l, $v, $c, $col) "<Border Grid.Column=""$col"" Background=""$c"" CornerRadius=""24"" Padding=""22,18"" Margin=""0,0,14,14""><StackPanel>$(Txt $l 15 -Dam)$(Txt $v 40 -Dam)</StackPanel></Border>" }
      (The ((Txt (KetLuan) 32 -Dam) + (Txt (L "scan_note") 16 -le "0,4,0,6") + (Nut "bQuet" $quet "chinh" 60 19)) "#FF7A59" "0,0,14,14") +
      "<Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>" + (& $khoi (L "ram_used") "$($SoLieu.ram)%" "#FFD166" 0) + (& $khoi "$(L "disk"): $(L "free")" "$($SoLieu.trong) GB" "#9BE3C4" 1) + "</Grid>" +
      "<StackPanel Margin=""0,0,14,0"">" + (Nut "bCongCu" (L "tools")) + (Nut "bHoanTac" (L "restore")) + (Nut "bCaiDat" (L "settings") "vien") + "</StackPanel>"
    }
    default {
      $dong = { param($l, $v, $m) "<DockPanel Margin=""0,8""><TextBlock DockPanel.Dock=""Right"" Text=""$(X $v)"" FontSize=""16"" FontWeight=""Bold"" Foreground=""$m""/>$(Txt $l 16)</DockPanel><Border Height=""1"" Background=""$($k.nhat)""/>" }
      (The ((Txt "$(L "result") · $($SoLieu.may)" 14 $k.phu) + (Txt (KetLuan) 30 -Dam -le "0,2,0,8") + (& $dong "$(L "ram_used") ($($SoLieu.ramGB))" "$($SoLieu.ram)%" $mauRam) + (& $dong (L "disk") "$(L "free") $($SoLieu.trong) GB" $mauDia))) +
      (The ((Txt (L "todo") 18 -Dam) + (Txt $(if ($Items.Count) { L "pick_d" } else { (L "scan_what") + " " + (L "scan_note") }) 15 $k.phu -le "0,4,0,4") + (Nut "bQuet" $quet "chinh" 58 18))) +
      "<StackPanel Orientation=""Horizontal"">" + (Nut "bCongCu" (L "tools") -le "0,0,10,0") + (Nut "bHoanTac" (L "undo") -le "0,0,10,0") + (Nut "bCaiDat" (L "settings") -le "0") + "</StackPanel>"
    }
  }
  "<StackPanel>$moi$body<Button Name=""bGioiThieu"" Background=""Transparent"" BorderThickness=""0"" Cursor=""Hand"" HorizontalAlignment=""Center"" Margin=""0,16,0,0"" Padding=""12,8"" Foreground=""$($k.phu)"" FontSize=""$(Co 14)"" Content=""$(X ((L "by" "Đặng Ngọc Sơn") + " · " + (L "about")))""/></StackPanel>"
}

# Khung danh sách tick dùng chung cho: mục cần dọn, tăng tốc, khởi động cùng Windows
function DanhSach-Xaml([string]$tieuDe, [string]$moTa, [string]$nut, [string]$trong = "") {
  $k = Skin
  "<Grid><Grid.RowDefinitions><RowDefinition Height=""Auto""/><RowDefinition/><RowDefinition Height=""Auto""/></Grid.RowDefinitions>
  <StackPanel>$(Txt $tieuDe 26 -Dam)$(Txt $moTa 15 $k.phu -le "0,2,0,12")$trong</StackPanel>
  <ListBox Name=""lst"" Grid.Row=""1"" Background=""Transparent"" BorderThickness=""0"" HorizontalContentAlignment=""Stretch"" ScrollViewer.HorizontalScrollBarVisibility=""Disabled"" VirtualizingPanel.IsVirtualizingWhenGrouping=""True"">
    <ListBox.GroupStyle><GroupStyle><GroupStyle.HeaderTemplate><DataTemplate><TextBlock Text=""{Binding Name}"" FontSize=""$(Co 17)"" FontWeight=""Bold"" Foreground=""$(if ($k.nen -eq '#14181D') { $k.chinh } else { $k.chu })"" Margin=""4,14,0,4""/></DataTemplate></GroupStyle.HeaderTemplate></GroupStyle></ListBox.GroupStyle>
    <ListBox.ItemContainerStyle><Style TargetType=""ListBoxItem""><Setter Property=""Focusable"" Value=""False""/><Setter Property=""Template""><Setter.Value><ControlTemplate TargetType=""ListBoxItem""><ContentPresenter/></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle>
    <ListBox.ItemTemplate><DataTemplate><Border Background=""$($k.the)"" CornerRadius=""10"" Padding=""14,9"" Margin=""0,3,10,3""><CheckBox IsChecked=""{Binding Chon, Mode=TwoWay}"" HorizontalContentAlignment=""Stretch"" VerticalContentAlignment=""Center"">
      <DockPanel Margin=""8,0,0,0""><TextBlock DockPanel.Dock=""Right"" Text=""{Binding DungLuong}"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""12,0,0,0""/>
      <StackPanel><TextBlock Text=""{Binding Ten}"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" TextWrapping=""Wrap""/><TextBlock Text=""{Binding MoTa}"" FontSize=""$(Co 13)"" Foreground=""$($k.phu)"" TextWrapping=""Wrap""/></StackPanel></DockPanel></CheckBox></Border></DataTemplate></ListBox.ItemTemplate>
  </ListBox>
  <DockPanel Grid.Row=""2"" Margin=""0,12,0,0""><StackPanel DockPanel.Dock=""Right"" Orientation=""Horizontal"">$nut</StackPanel><TextBlock Name=""tong"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" TextWrapping=""Wrap""/></DockPanel></Grid>"
}
function List-Xaml { DanhSach-Xaml (L "pick") (L "pick_d") ((Nut "bQuetLai" (L "rescan") -le "0,0,10,0") + (Nut "bDon" (L "clean") "chinh" 50 16 "0")) }
function Tweak-Xaml { DanhSach-Xaml (L "tw") (L "tw_d") ((Nut "bKhuyen" (L "tw_rec") -le "0,0,10,0") + (Nut "bApDung" (L "apply") "chinh" 50 16 "0")) }
function Start-Xaml { DanhSach-Xaml (L "n_start") (L "st_d") (Nut "bApDung" (L "apply") "chinh" 50 16 "0") $(if (-not $Chinh.Count) { The (Txt (L "none") 16) }) }
function Tools-Xaml {
  $o = { param($n, $t, $m) The ((Txt $t 18 -Dam) + (Txt $m 14 (Skin).phu -le "0,2,0,2") + (Nut $n (L "view"))) "" "0,0,12,12" }
  "<StackPanel>" + (Txt (L "tools") 28 -Dam -le "0,0,0,12") + "<UniformGrid Columns=""2"">" +
  (& $o "bTangToc" (L "tw") (L "tw_m")) + (& $o "bRam" (L "t_ram") (L "ram_m")) + (& $o "bKhoiDong" (L "n_start") (L "st_d")) +
  (The ((Txt (L "rp") 18 -Dam) + (Txt (L "rp_d") 14 (Skin).phu -le "0,2,0,2") + (Nut "bDiem" (L "rp_now"))) "" "0,0,12,12") + "</UniformGrid></StackPanel>"
}
function Ram-Xaml {
  $k = Skin; $r = $script:Ram
  $d = { param($l, $v) "<DockPanel Margin=""0,5""><TextBlock DockPanel.Dock=""Right"" Text=""$(X $v)"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" Margin=""14,0,0,0""/>$(Txt $l 15 $k.phu)</DockPanel>" }
  $o = "<StackPanel>" + (Txt (L "ram_top") 28 -Dam -le "0,0,0,12")
  $ngay = L "up" $r.may.ngay
  $o += The ((& $d "RAM" "$($SoLieu.ram)% / $($SoLieu.ramGB)") + (& $d "CPU" $r.may.cpu) + (& $d (L "disk") "$($r.may.o)  $(L "free") $($SoLieu.trong) GB") + (Txt $ngay 14 $k.phu -le "0,6,0,0"))
  if ($r.may.o -eq "HDD") { $o += The (Txt (L "adv_ssd") 15 -Dam) $k.nhat }
  if ($SoLieu.ramSo -gt 0 -and $SoLieu.ramSo -le 4.2) { $o += The (Txt (L "adv_ram") 15 -Dam) $k.nhat }
  $max = [math]::Max(1, (@($r.app) | Measure-Object mb -Maximum).Maximum)
  $b = ""; $i = 0
  foreach ($a in @($r.app)) {
    $nut = if ($a.dong) { "<Border DockPanel.Dock=""Right"" Margin=""12,0,0,0"" VerticalAlignment=""Center"">$(Nut "bDong$i" (L "close") -cao 36 -size 14 -le "0")</Border>" } else { "" }
    $b += "<DockPanel Margin=""0,7""><Image Name=""ic$i"" Width=""36"" Height=""36"" Margin=""0,0,14,0""/>$nut<TextBlock DockPanel.Dock=""Right"" Text=""$("{0:N0} MB" -f $a.mb)"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""12,0,0,0""/><StackPanel VerticalAlignment=""Center"">$(Txt $a.ten 15 -Dam)<ProgressBar Value=""$([int](100 * $a.mb / $max))"" Height=""6"" Margin=""0,4,0,0"" Foreground=""$($k.chinh)"" Background=""$($k.nhat)"" BorderThickness=""0""/></StackPanel></DockPanel>"
    $i++
  }
  $b += & $d "Windows" ("{0:N0} MB" -f $r.win)
  $o + (The $b) + (Nut "bDoLai" (L "rescan")) + "</StackPanel>"
}
function Busy-Xaml([string]$t) {
  $k = Skin
  "<StackPanel VerticalAlignment=""Center"" MaxWidth=""560"">$(Txt $t 28 -Dam -can Center)<TextBlock Name=""buoc"" FontSize=""$(Co 17)"" Foreground=""$($k.phu)"" TextAlignment=""Center"" TextWrapping=""Wrap"" Margin=""0,12,0,18"" Text=""$(X (L "starting"))""/><ProgressBar IsIndeterminate=""True"" Height=""10"" Foreground=""$($k.chinh)"" Background=""$($k.nhat)"" BorderThickness=""0""/></StackPanel>"
}
function Skin-Xaml {
  $o = "<StackPanel>" + (Nut "bNgu" "Language: $(Ten-Ngu $MaNgu)" -le "0,0,0,12") + (Txt (L "pick_skin") 28 -Dam) + (Txt (L "later") 15 (Skin).phu -le "0,2,0,12")
  for ($i = 0; $i -lt 5; $i++) {
    $k = $Skins[$i]; $dang = if ($i -eq $Cfg.giaoDien) { " (" + (L "in_use") + ")" } else { "" }
    $o += "<Border Background=""$($k.nen)"" CornerRadius=""16"" BorderBrush=""$($k.phu)"" BorderThickness=""2"" Padding=""20,14"" Margin=""0,0,0,10""><DockPanel><Button Name=""bSkin$i"" DockPanel.Dock=""Right"" Style=""{DynamicResource Nut}"" Tag=""$($k.bo)"" Background=""$($k.chinh)"" BorderBrush=""$($k.chinh)"" Foreground=""$($k.trenChinh)"" FontSize=""15"" MinHeight=""46"" Content=""$(X (L "choose"))""/><StackPanel VerticalAlignment=""Center""><TextBlock Text=""$(X ((L "k$i") + $dang))"" FontFamily=""$($k.font)"" FontSize=""$([math]::Round(19 * $k.co))"" FontWeight=""Bold"" Foreground=""$($k.chu)""/><TextBlock Text=""$(X (L "kd$i"))"" FontFamily=""$($k.font)"" FontSize=""$([math]::Round(14 * $k.co))"" Foreground=""$($k.phu)"" TextWrapping=""Wrap""/></StackPanel></DockPanel></Border>"
  }
  $o + "</StackPanel>"
}
function Consent-Xaml {
  "<StackPanel MaxWidth=""620"" VerticalAlignment=""Center"">" + (Txt (L "consent") 28 -Dam) + (Txt (L "later") 16 (Skin).phu -le "0,4,0,14") +
  (The ((Txt (L "c_yes") 16) + (Txt (L "c_no") 16 -le "0,8,0,0"))) +
  (Nut "bDongY" (L "agree") "chinh" 56 17) + (Nut "bTuChoi" (L "decline")) + "</StackPanel>"
}
function Lang-Xaml {
  $d = { param($m, $t) $c = ([string]$Cfg.ngonNgu -eq $m); (Nut "bNgu_$m" $(if ($c) { "✓ $t" } else { $t }) $(if ($c) { "chinh" } else { "phu" }) -le "0,0,10,10") }
  "<StackPanel>" + (Txt (L "language") 28 -Dam -le "0,0,0,12") + "<UniformGrid Columns=""2"">" + (& $d "" (L "lang_auto")) + (($NgonNgu | ForEach-Object { & $d $_[0] $_[1] }) -join "") + "</UniformGrid></StackPanel>"
}
# Áp ngôn ngữ cho phần khung; tiếng Ả Rập viết từ phải sang trái
function Set-Khung {
  $BVe.Content = L "home"
  $W.Language = [Windows.Markup.XmlLanguage]::GetLanguage($MaNgu)
  $W.FlowDirection = if ($MaNgu -eq "ar") { "RightToLeft" } else { "LeftToRight" }
}
function Doi-Ngu([string]$ma) {
  $Cfg.ngonNgu = $ma; Save-Cfg
  Set-Ngu $ma; Set-Khung
  $Items.Clear()   # danh sách đã quét ghi bằng ngôn ngữ cũ
  Show-Dau
}
function Settings-Xaml {
  $cn = L $(if ($Cfg.tuCapNhat) { "on" } else { "off" }); $gl = L $(if ($Cfg.guiLoi) { "on" } else { "off" })
  "<StackPanel>" + (Txt (L "settings") 28 -Dam -le "0,0,0,12") +
  (The ((Nut "bDoiGiaoDien" "$(L "look"): $(L "k$([math]::Max(0, [int]$Cfg.giaoDien))")") + (Nut "bNgu" "$(L "language"): $(Ten-Ngu $MaNgu)"))) +
  (The ((Txt (L "version" $Version) 17 -Dam) + (Nut "bTuCapNhat" (L "auto_upd" $cn)) + (Nut "bGuiLoi" (L "auto_rep" $gl)) + (Nut "bGioiThieu" (L "about")))) + "</StackPanel>"
}
function About-Xaml {
  $k = Skin
  $d = { param($t) Txt $t 15 $k.phu -le "0,5,0,0" }
  "<StackPanel>" +
  (The ("<StackPanel Orientation=""Horizontal""><Image Name=""logo"" Width=""72"" Height=""72"" Margin=""0,0,18,0""/><StackPanel VerticalAlignment=""Center"">" + (Txt "Nhẹ Tênh PC" 26 -Dam) + (Txt (L "version" $Version) 15 $k.phu) + "</StackPanel></StackPanel>")) +
  (The ((Txt (L "dev") 18 -Dam) + (& $d "Đặng Ngọc Sơn · sondn3105@gmail.com") + (& $d (L "dev_d")) + (Nut "bEmail" (L "mail")) + (Nut "bTrang" (L "site")) + (Nut "bGopY" (L "issues")))) +
  (The ((Txt (L "source_d" "github.com/future-edu-vn/nhe-tenh") 16 -Dam) + (& $d (L "sign_d")))) +
  (The ((Txt (L "admin") 18 -Dam) + (& $d (L "admin_d")) + (& $d (L "net_d")))) + "</StackPanel>"
}
function Undo-List {
  $o = @()
  foreach ($f in (Get-ChildItem (Join-Path $Root "sao-luu") -Filter "da-lam-*.csv" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)) {
    $r = @(Import-Csv $f.FullName -Encoding UTF8 | Where-Object { $_.HoanTac -eq "CHO" })
    if ($r.Count) { $o += [pscustomobject]@{ File = $f.FullName; Ngay = $f.LastWriteTime; Muc = @($r | ForEach-Object { Ten-Muc $_ }) } }
  }
  , $o
}
function Undo-Xaml {
  $script:Undo = Undo-List
  $o = "<StackPanel>" + (Txt (L "restore") 28 -Dam) + (Txt (L "undo_d") 15 (Skin).phu -le "0,2,0,12")
  $dangBat = (Read-Goc).Count
  if ($dangBat) { $o += The ((Txt (L "tw") 17 -Dam) + (Nut "bTraHet" (L "undo_n" $dangBat))) }
  if (-not $script:Undo.Count -and -not $dangBat) { $o += The (Txt (L "log_empty") 16) }
  for ($i = 0; $i -lt [math]::Min(20, $script:Undo.Count); $i++) { $u = $script:Undo[$i]; $o += The ((Txt (L "undo_at" $u.Ngay.ToString("g")) 17 -Dam) + (Txt ($u.Muc -join ", ") 14 (Skin).phu) + (Nut "bUndo$i" (L "undo_n" $u.Muc.Count))) }
  $o + "</StackPanel>"
}

# ---------- Cửa sổ ----------
function New-Window {
  [xml]$x = @"
<Window $NS Title="Nhẹ Tênh PC" Width="980" Height="720" MinWidth="820" MinHeight="600" WindowStartupLocation="CenterScreen">
  <Window.Resources>
    <Style x:Key="Nut" TargetType="Button">
      <Setter Property="Padding" Value="20,8"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Cursor" Value="Hand"/><Setter Property="BorderThickness" Value="2"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="14" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.86"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF7A59"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <DockPanel Name="nen"><DockPanel DockPanel.Dock="Top" Margin="28,18,28,6"><Button Name="bVe" DockPanel.Dock="Right" Style="{StaticResource Nut}" FontSize="15"/><Image Name="logoTren" Width="38" Height="38" Margin="0,0,12,0"/><TextBlock Name="tieuDe" Text="Nhẹ Tênh PC" FontSize="22" FontWeight="Bold" VerticalAlignment="Center"/></DockPanel><Border Name="khung" Padding="28,8,28,22"/></DockPanel>
</Window>
"@
  [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
}
$W = New-Window
$Nen = $W.FindName("nen"); $Khung = $W.FindName("khung"); $BVe = $W.FindName("bVe"); $TieuDe = $W.FindName("tieuDe")
$script:Trang = ""
Set-Khung
$Logo = $null
try { $Logo = [Windows.Media.Imaging.BitmapFrame]::Create([Uri](Join-Path $Root "icon.png"), "None", "OnLoad"); $W.Icon = $Logo; $W.FindName("logoTren").Source = $Logo } catch { Write-Loi "logo" $_ }
$script:Job = $null

# Mọi hộp thoại đi qua hai hàm này
function Bao([string]$m) { [void][Windows.MessageBox]::Show($m, "Nhẹ Tênh PC") }
function Hoi([string]$m) { [Windows.MessageBox]::Show($m, "Nhẹ Tênh PC", "YesNo", "Question") -eq "Yes" }

function El([string]$n) { [Windows.LogicalTreeHelper]::FindLogicalNode($Khung.Child, $n) }
function On([string]$n, [scriptblock]$act) {
  $e = El $n
  if ($e) { $e.Add_Click({ try { & $act } catch { Write-Loi "nut-$n" $_; Bao ((L "err" $_.Exception.Message)) } }.GetNewClosure()) }
}
function Show-Trang([string]$t, [string]$chu = "") {
  $script:Trang = $t
  $k = Skin; $bc = New-Object Windows.Media.BrushConverter
  $Nen.Background = $bc.ConvertFromString($k.nen); $W.Background = $Nen.Background
  $W.FontFamily = New-Object Windows.Media.FontFamily $k.font
  $TieuDe.Foreground = $bc.ConvertFromString($k.chu)
  $BVe.Background = $bc.ConvertFromString($k.nhat); $BVe.BorderBrush = $BVe.Background; $BVe.Foreground = $bc.ConvertFromString($k.chu)
  $BVe.Content = L $(if ($t -in "tweak", "start", "ram") { "tools" } else { "home" })
  $BVe.Visibility = if ($t -in "home", "busy" -or $Cfg.giaoDien -lt 0 -or $null -eq $Cfg.guiLoi) { "Collapsed" } else { "Visible" }
  $xaml = switch ($t) { "home" { Home-Xaml } "list" { List-Xaml } "busy" { Busy-Xaml $chu } "skin" { Skin-Xaml } "consent" { Consent-Xaml } "settings" { Settings-Xaml } "undo" { Undo-Xaml } "about" { About-Xaml } "lang" { Lang-Xaml } "tools" { Tools-Xaml } "tweak" { Tweak-Xaml } "start" { Start-Xaml } "ram" { Ram-Xaml } }
  if ($t -notin "list", "tweak", "start", "busy", "consent") { $xaml = "<ScrollViewer VerticalScrollBarVisibility=""Auto"">$xaml</ScrollViewer>" }
  $Khung.Child = [Windows.Markup.XamlReader]::Parse("<Grid $NS>$xaml</Grid>")
  switch ($t) {
    "home" {
      On "bQuet" { if ($Items.Count) { Show-Trang "list" } else { Start-Quet } }
      On "bHoanTac" { Show-Trang "undo" }; On "bCaiDat" { Show-Trang "settings" }; On "bCongCu" { Show-Trang "tools" }; On "bCapNhat" { Restart-CapNhat }; On "bGioiThieu" { Show-Trang "about" }
    }
    "list" {
      (El "lst").ItemsSource = Get-Khung $Items
      Update-Tong
      On "bQuetLai" { Start-Quet }; On "bDon" { Start-Don }
    }
    "lang" { On "bNgu_" { Doi-Ngu "" }; foreach ($n in $NgonNgu) { $m = $n[0]; On "bNgu_$m" { Doi-Ngu $m }.GetNewClosure() } }
    "tools" {
      On "bTangToc" { Read-Chinh; Show-Trang "tweak" }
      On "bKhoiDong" { Read-KhoiDongList; Show-Trang "start" }
      On "bRam" { Start-Ram }
      On "bDiem" { Start-Viec (L "rp_busy") "chinh.ps1" "-Viec DiemKhoiPhuc" { Show-DiemKhoiPhuc } }
    }
    { $_ -in "tweak", "start" } {
      (El "lst").ItemsSource = Get-Khung $Chinh
      Update-Chinh
      On "bKhuyen" { foreach ($i in $Chinh) { if ($i.Go) { $i.Chon = $true } } }
      On "bApDung" { Start-Chinh }
    }
    "ram" {
      $n = 0
      foreach ($a in @($script:Ram.app)) {
        $ic = Get-Icon $a.duong; if ($ic) { (El "ic$n").Source = $ic }
        $app = $a; On "bDong$n" { Close-App $app }.GetNewClosure(); $n++
      }
      On "bDoLai" { Start-Ram }
    }
    "skin" { On "bNgu" { Show-Trang "lang" }; for ($i = 0; $i -lt 5; $i++) { $n = $i; On "bSkin$i" { $Cfg.giaoDien = $n; Save-Cfg; Show-Dau }.GetNewClosure() } }
    "consent" { On "bDongY" { $Cfg.guiLoi = $true; Save-Cfg; Show-Dau }; On "bTuChoi" { $Cfg.guiLoi = $false; Save-Cfg; Get-ChildItem $LoiDir -Filter *.json | Remove-Item; Show-Dau } }
    "settings" {
      On "bNgu" { Show-Trang "lang" }
      On "bDoiGiaoDien" { Show-Trang "skin" }
      On "bTuCapNhat" { $Cfg.tuCapNhat = -not $Cfg.tuCapNhat; Save-Cfg; Show-Trang "settings" }
      On "bGuiLoi" { if ($Cfg.guiLoi) { $Cfg.guiLoi = $false; Save-Cfg; Show-Trang "settings" } else { Show-Trang "consent" } }
      On "bGioiThieu" { Show-Trang "about" }
    }
    "about" {
      if ($Logo) { (El "logo").Source = $Logo }
      On "bEmail" { Start-Process explorer.exe "mailto:sondn3105@gmail.com" }
      On "bTrang" { Start-Process explorer.exe "https://github.com/future-edu-vn/nhe-tenh" }
      On "bGopY" { Start-Process explorer.exe "https://github.com/future-edu-vn/nhe-tenh/issues" }
    }
    "undo" { On "bTraHet" { Start-Viec (L "undoing") "chinh.ps1" "-Viec TraHet" { Show-KetQua "undo" } }; for ($i = 0; $i -lt $script:Undo.Count; $i++) { $f = $script:Undo[$i].File; On "bUndo$i" { Start-Viec (L "undoing") "hoan-tac.ps1" "-File `"$f`"" { Show-Trang "undo" } }.GetNewClosure() } }
  }
}
function Get-Khung($ds) {
  $v = [Windows.Data.CollectionViewSource]::GetDefaultView($ds)
  if ($v.GroupDescriptions.Count -eq 0) { $v.GroupDescriptions.Add((New-Object Windows.Data.PropertyGroupDescription "Nhom")) }
  , $v
}

# ---------- Tăng tốc và riêng tư, khởi động cùng Windows ----------
# Ô tick = trạng thái mong muốn; Goc = trạng thái máy đang có; Go = mục khuyên dùng
function Add-Chinh([string]$id, [string]$ten, [string]$moTa, [string]$nhom, [bool]$bat, [bool]$khuyen, [string]$nhan) {
  $i = New-Object NtItem
  $i.Id = $id; $i.Ten = $ten; $i.MoTa = $moTa; $i.Nhom = $nhom; $i.Chon = $bat; $i.Goc = $bat; $i.Go = $khuyen; $i.DungLuong = $nhan
  $i.add_PropertyChanged({ Update-Chinh })
  $Chinh.Add($i)
}
function Read-Chinh {
  $Chinh.Clear()
  foreach ($m in $DanhMuc) { if (Test-Hop $m) { Add-Chinh $m.ma (L $m.ma) $(if ($m.mota) { L $m.mota }) (L $m.nhom) (Test-Bat $m) ([bool]$m.khuyen) $(if ($m.can) { L "g_maybe" }) } }
}
function Read-KhoiDongList {
  $Chinh.Clear()
  foreach ($x in (Get-KhoiDong)) { Add-Chinh $x.id $x.ten $x.lenh (L "n_start") $x.bat $false "" }
}
function Update-Chinh { $e = El "tong"; if ($e) { $e.Text = L "tw_sum" @($Chinh | Where-Object { $_.Chon -ne $_.Goc }).Count } }
function Start-Chinh {
  $doi = @($Chinh | Where-Object { $_.Chon -ne $_.Goc })
  if (-not $doi.Count) { Bao ((L "pick_first")); return }
  $trang = $script:Trang
  $m = (L "tw_ask" $doi.Count) + "`n`n" + (($doi | Select-Object -First 15 | ForEach-Object { $(if ($_.Chon) { "✓ " } else { "✗ " }) + $_.Ten }) -join "`n")
  if ($doi.Count -gt 15) { $m += "`n..." }
  if (-not (Hoi ($m))) { return }
  Save-YeuCau $doi
  if ($trang -eq "start") { Start-Viec (L "tw_busy") "chinh.ps1" "-Viec KhoiDong" { Read-KhoiDongList; Show-KetQua "start" } }
  else { Start-Viec (L "tw_busy") "chinh.ps1" "-Viec Chinh" { Read-Chinh; Show-KetQua "tweak" } }
}
function Save-YeuCau($doi) {
  Remove-Item $KqFile -Force -ErrorAction SilentlyContinue
  [IO.File]::WriteAllText((Join-Path $Data "yeu-cau.json"), (@{ muc = @($doi | ForEach-Object { @{ id = $_.Id; bat = $_.Chon } }) } | ConvertTo-Json -Depth 4), [Text.Encoding]::UTF8)
}
$KqFile = Join-Path $Data "ket-qua.json"
function Read-KetQua { if (Test-Path $KqFile) { $k = Get-Content $KqFile -Raw -Encoding UTF8 | ConvertFrom-Json; Remove-Item $KqFile -Force; $k } }
function Show-KetQua([string]$ve) {
  $k = Read-KetQua
  Show-Trang $ve
  if (-not $k) { throw "Khong co ket qua" }
  $m = L "r_ok" $k.xong
  if (@($k.loi).Count) { $m += "`n" + (L "r_fail" (@($k.loi) -join ", ")) }
  if ($ve -ne "start") { $m += "`n`n" + (L "restart") }
  Bao ($m)
}
function Show-DiemKhoiPhuc {
  $k = Read-KetQua
  Show-Trang "tools"
  if ($k -and $k.xong) { Bao ((L "rp_ok")) }
  else { Start-Process (Join-Path $env:SystemRoot "System32\SystemPropertiesProtection.exe"); Bao ((L "rp_no")) }
}

# ---------- App tốn RAM ----------
function Read-Ram { $script:Ram = Get-Content (Join-Path $Data "ram.json") -Raw -Encoding UTF8 | ConvertFrom-Json }
function Start-Ram { Read-SoLieu; Start-Viec (L "ram_top") "ram.ps1" "" { Read-Ram; Show-Trang "ram" } }
function Get-Icon([string]$f) {
  if (-not $f -or -not (Test-Path -LiteralPath $f)) { return $null }
  try {
    $i = [Drawing.Icon]::ExtractAssociatedIcon($f)
    $b = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($i.Handle, [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
    $b.Freeze(); $i.Dispose(); $b
  } catch { $null }
}
# Chỉ gửi lệnh đóng như bấm dấu X, để app còn hỏi lưu. Không ép tắt.
function Close-App($a) {
  if (-not (Hoi ((L "close_ask" $a.ten)))) { return }
  foreach ($p in @(Get-Process -Name $a.ma -ErrorAction SilentlyContinue)) { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { [void]$p.CloseMainWindow() } }
  Start-Sleep -Milliseconds 1500
  Start-Ram
}
function Show-Dau { if ($Cfg.giaoDien -lt 0) { Show-Trang "skin" } elseif ($null -eq $Cfg.guiLoi) { Show-Trang "consent" } else { Show-Trang "home" } }
function Update-Tong {
  $e = El "tong"; if (-not $e) { return }
  $c = @($Items | Where-Object { $_.Chon }); $mb = ($c | Measure-Object MB -Sum).Sum
  $e.Text = L "sum" $c.Count $(if ($mb -ge 1024) { '{0:N1} GB' -f ($mb / 1024) } else { '{0:N0} MB' -f $mb })
}

# ---------- Chạy việc nền ----------
$ProgFile = Join-Path $Data "tien-do.txt"
function Start-Viec([string]$chu, [string]$script, [string]$arg, [scriptblock]$xong) {
  if ($script:Job) { return }
  "" | Out-File $ProgFile -Encoding UTF8
  $env:NT_PROGRESS = $ProgFile
  Show-Trang "busy" $chu
  $p = Start-Process powershell.exe -WindowStyle Hidden -PassThru -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$Lib\$script`" $arg"
  $script:Job = @{ p = $p; xong = $xong; ten = $script }
}
function Import-Quet {
  $d = Get-ChildItem (Join-Path $Root "ketqua") -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "$env:COMPUTERNAME-*" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  $Items.Clear()
  if (-not $d) { return }
  $script:CsvFile = Join-Path $d.FullName "danh-sach-duyet.csv"
  $nhom = @{ "RAC AN TOAN" = (L "n_junk"); "CAN XEM" = (L "n_data"); "KHOI DONG" = (L "n_start"); "TAC VU DINH KY" = (L "n_task"); "HE THONG" = (L "n_sys"); "UNG DUNG" = (L "n_app"); "UNG DUNG (Store)" = (L "n_store"); "UNG DUNG CO SAN" = (L "n_win") }
  $thuTu = "RAC AN TOAN", "KHOI DONG", "CAN XEM", "HE THONG", "TAC VU DINH KY", "UNG DUNG", "UNG DUNG CO SAN", "UNG DUNG (Store)"
  foreach ($r in (Import-Csv $script:CsvFile -Encoding UTF8 | Sort-Object { $thuTu.IndexOf([string]$_.Nhom) }, { - [double]("0" + $_.MB) })) {
    $i = New-Object NtItem
    $i.Go = $r.Loai -like "GO_*"; $i.Id = $r.Id; $i.Ten = $r.Muc; $i.MoTa = $r.GhiChu; $i.Chon = ($r.Duyet -eq "X")
    $i.Nhom = if ($nhom[$r.Nhom]) { $nhom[$r.Nhom] } else { $r.Nhom }
    $ram = $r.Loai -like "TAT_KHOI_DONG*"
    if (-not $ram) { $i.MB = [double]("0" + $r.MB) }
    $i.DungLuong = if ($r.MB -and -not $ram) { "{0:N0} MB" -f [double]$r.MB } else { "" }
    $i.add_PropertyChanged({ Update-Tong })
    $Items.Add($i)
  }
}
function Start-Quet { Start-Viec (L "busy_scan") "quet.ps1" "" { Import-Quet; if ($Items.Count) { Show-Trang "list" } else { Bao ((L "scan_fail")); Show-Trang "home" } } }
function Start-Don {
  $chon = @($Items | Where-Object { $_.Chon })
  if (-not $chon.Count) { Bao ((L "pick_first")); return }
  $go = @($chon | Where-Object { $_.Go })
  $m = L "ask_clean" $chon.Count
  if ($go.Count) { $m += "`n`n" + (L "ask_remove" $go.Count ((($go | Select-Object -First 8 | ForEach-Object { $_.Ten }) -join ", ") + $(if ($go.Count -gt 8) { ", ..." }))) }
  if (-not (Hoi ($m))) { return }
  $ids = @{}; foreach ($c in $chon) { $ids[$c.Id] = 1 }
  $rows = @(Import-Csv $script:CsvFile -Encoding UTF8)
  foreach ($r in $rows) { $r.Duyet = if ($ids[$r.Id]) { "X" } else { "" } }
  $rows | Export-Csv $script:CsvFile -NoTypeInformation -Encoding UTF8
  $truoc = $SoLieu.trong
  Start-Viec (L "busy_clean") "don.ps1" "-File `"$($script:CsvFile)`"" {
    Read-SoLieu
    $f = Get-ChildItem (Join-Path $Root "sao-luu") -Filter "da-lam-*.csv" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $loi = @(if ($f) { Import-Csv $f.FullName -Encoding UTF8 | Where-Object { $_.KetQua -match "CHUA|TU CHOI|BO QUA" } })
    $m = L "res" $truoc $SoLieu.trong
    if ($loi.Count) { $m += "`n`n" + (L "res_fail" $loi.Count (($loi | ForEach-Object { Ten-Muc $_ }) -join ", ")) }
    Bao ($m + "`n`n" + (L "restart"))
    $Items.Clear(); Show-Trang "home"
  }.GetNewClosure()
}
function Restart-CapNhat {
  Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$Lib\mang.ps1`" -Viec ApDung -ChoPid $PID -MoLai"
  $script:DangCapNhat = $true
  $W.Close()
}
$BVe.Add_Click({ Show-Trang $(if ($script:Trang -in "tweak", "start", "ram") { "tools" } else { "home" }) })

# ---------- Tự kiểm tra (GitHub Actions): vẽ đủ các trang của 5 giao diện ----------
if ($SelfTest) {
  $ErrorActionPreference = "Stop"
  New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
  $Cfg.guiLoi = $true
  Read-SoLieu
  if ($SoLieu.ram -le 0 -or $SoLieu.trong -le 0) { throw "Khong doc duoc RAM hoac o C" }
  foreach ($n in 1..14) { $i = New-Object NtItem; $i.Id = "$n"; $i.Ten = "Mục thử $n"; $i.MoTa = "Mô tả thử"; $i.MB = 120 * $n; $i.DungLuong = "$(120 * $n) MB"; $i.Nhom = L $(if ($n -lt 7) { "n_junk" } else { "n_app" }); $i.Chon = $n -lt 7; $i.add_PropertyChanged({ Update-Tong }); $Items.Add($i) }
  Read-Chinh
  if ($Chinh.Count -lt 20) { throw "Danh muc tang toc chi co $($Chinh.Count) muc" }
  $script:Ram = [pscustomobject]@{ app = @(1..6 | ForEach-Object { [pscustomobject]@{ ma = "x$_"; ten = "App $_"; duong = "$env:SystemRoot\explorer.exe"; mb = 900 / $_; win = $false; dong = ($_ -lt 4) } }); win = 800; may = [pscustomobject]@{ cpu = "Intel Core i5-7200U CPU @ 2.50GHz"; ngay = 3; o = "HDD" } }
  $W.ShowInTaskbar = $false; $W.Show()
  function Ve([string]$ten) {
    $W.Dispatcher.Invoke([action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle)
    $r = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$Nen.ActualWidth), ([int]$Nen.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $r.Render($Nen)
    $e = New-Object Windows.Media.Imaging.PngBitmapEncoder; $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($r))
    $fs = [IO.File]::Create((Join-Path $OutDir "$ten.png")); $e.Save($fs); $fs.Close()
  }
  # Mọi chữ trong trang, để chắc rằng không còn khóa chưa dịch và không còn chỗ {0}
  function Chu($o) {
    if ($o -is [Windows.Controls.TextBlock]) { $o.Text }
    if ($o -is [Windows.Controls.Button] -and $o.Content -is [string]) { $o.Content }
    if ($o -is [Windows.DependencyObject]) { foreach ($c in [Windows.LogicalTreeHelper]::GetChildren($o)) { Chu $c } }
  }
  function Soi([string]$noi) {
    # Nút không được dài quá khung
    foreach ($n in "bQuet", "bDon", "bQuetLai", "bHoanTac", "bCaiDat", "bNgu", "bGuiLoi", "bCongCu", "bKhuyen", "bApDung", "bTangToc", "bDiem", "bDong0") { $e = El $n; if ($e) { $x = $e.TranslatePoint((New-Object Windows.Point 0, 0), $Khung).X; if ($x -lt -1 -or $x + $e.ActualWidth -gt $Khung.ActualWidth + 1) { throw "Nut $n tran khung: $noi" } } }
    $c = @(Chu $Khung.Child)
    foreach ($x in $c) { if ($x -match '\{\d\}' -or $x -cmatch '^[a-z]+_[a-z]+$') { throw "Chu chua dich o ${noi}: $x" } }
    $c
  }
  Set-Ngu "vi"; Set-Khung
  foreach ($s in 0..4) {
    $Cfg.giaoDien = $s
    foreach ($t in "home", "list", "undo", "settings", "about", "skin", "consent", "busy", "lang", "tools", "tweak", "start", "ram") { Show-Trang $t (L "busy_scan"); Ve "pc-$($s + 1)-$t"; [void](Soi "$s $t") }
  }
  foreach ($n in $NgonNgu) {
    Set-Ngu $n[0]; Set-Khung
    foreach ($s in 0..4) { $Cfg.giaoDien = $s; Read-Chinh; foreach ($t in "home", "list", "settings", "about", "tools", "tweak", "ram") { Show-Trang $t; if ($s -eq 0 -or $t -eq "home") { Ve "nn-$($n[0])-$($s + 1)-$t" } else { $W.Dispatcher.Invoke([action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle) }; $c = Soi "$($n[0]) $s $t"; if ($s -eq 0 -and $t -eq "home") { Write-Host "$($n[0]): $($c.Count) cau" } } }
  }
  # Bấm thật: Cài đặt > Ngôn ngữ > chọn, rồi theo Windows, rồi mở lại từ tệp đã lưu
  function Bam([string]$n) { $e = El $n; if (-not $e) { throw "Khong thay nut $n" }; $e.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
  $may = (Get-UICulture).TwoLetterISOLanguageName
  foreach ($m in "de", "ar", "") {
    Show-Trang "settings"; Bam "bNgu"; Bam "bNgu_$m"
    $mong = if ($m) { $m } else { $may }
    $luu = (Get-Content $CfgFile -Raw -Encoding UTF8 | ConvertFrom-Json).ngonNgu
    if ($MaNgu -ne $mong -or $env:NT_LANG -ne $mong -or $luu -ne $m -or $script:Trang -ne "home" -or $BVe.Content -ne (L "home") -or $Items.Count) { throw "Doi ngon ngu khong dung: '$m' -> $MaNgu, luu '$luu', trang $($script:Trang)" }
    if (($W.FlowDirection -eq "RightToLeft") -ne ($m -eq "ar")) { throw "Sai huong chu: $m" }
    Write-Host "Bam doi ngon ngu '$mong': dat"
  }
  # Bấm thật cả luồng Công cụ: chọn, xác nhận, chạy nền, đọc kết quả, trả lại
  $script:DaBao = ""
  function Bao([string]$m) { $script:DaBao = $m }
  function Hoi([string]$m) { $script:DaBao = $m; $true }
  function Cho-Viec { if (-not $script:Job) { throw "Khong co viec nen" }; if ($script:Trang -ne "busy") { throw "Khong hien tien trinh" }; if (-not $script:Job.p.WaitForExit(120000)) { throw "Viec nen qua lau" }; $j = $script:Job; $script:Job = $null; & $j.xong }
  Set-Ngu "vi"; Set-Khung
  Show-Trang "home"; Bam "bCongCu"; Bam "bTangToc"
  $an = $Chinh | Where-Object { $_.Id -eq "c_hid" }
  if ($an.Goc) { throw "Tep an da hien san, khong thu duoc" }
  $an.Chon = $true
  if ((El "tong").Text -ne (L "tw_sum" 1)) { throw "Dem sai: $((El "tong").Text)" }
  Bam "bApDung"; Cho-Viec
  if ($script:Trang -ne "tweak" -or $script:DaBao -notlike "$(L "r_ok" 1)*" -or -not ($Chinh | Where-Object { $_.Id -eq "c_hid" }).Goc) { throw "Ap dung khong dung: $script:DaBao" }
  Show-Trang "undo"; Bam "bTraHet"; Cho-Viec
  Read-Chinh
  if ($script:DaBao -notlike "$(L "r_ok" 1)*" -or ($Chinh | Where-Object { $_.Id -eq "c_hid" }).Goc) { throw "Tra lai khong dung: $script:DaBao" }
  Show-Trang "tools"; Bam "bKhoiDong"; if ($script:Trang -ne "start") { throw "Khong mo trang khoi dong" }
  Bam "bApDung"; if ($script:DaBao -ne (L "pick_first")) { throw "Chua doi gi ma van chay" }
  Show-Trang "tools"; Bam "bRam"; Cho-Viec
  if ($script:Trang -ne "ram" -or -not @($script:Ram.app).Count -or -not (El "ic0").Source) { throw "Trang RAM khong dung" }
  Show-Trang "tweak"; $BVe.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))); if ($script:Trang -ne "tools") { throw "Nut ve sai trang" }
  Write-Host "Bam doi Cong cu: ap dung, tra lai, khoi dong, RAM: dat"
  Remove-Item $CfgFile
  $W.Close()
  Write-Host "Tu kiem tra xong: 65 trang tieng Viet, 13 ngon ngu"
  exit 0
}

# ---------- Chạy ----------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Bao ((L "need_admin")); exit 1
}
Read-SoLieu
$script:Mang = $null
if ($Cfg.tuCapNhat) { $script:Mang = Start-Mang "KiemTra" }
$T = New-Object Windows.Threading.DispatcherTimer
$T.Interval = [TimeSpan]::FromMilliseconds(500)
$T.Add_Tick({
  try {
    if ($script:Job) {
      $b = El "buoc"
      if ($b) { $x = Get-Content $ProgFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue; if ($x -and $x.Trim()) { $b.Text = $x.Trim() } }
      if ($script:Job.p.HasExited) { $j = $script:Job; $script:Job = $null; & $j.xong }
    }
    if ($script:Mang -and $script:Mang.HasExited) {
      $script:Mang = $null
      $sf = Join-Path $Data "ban-moi.json"
      if (Test-Path $sf) { $st = Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json; if ($st.daTai) { $script:BanMoi = $st.phienBan; if ($script:Trang -eq "home") { Show-Trang "home" } } }
      [void](Start-Mang "GuiLoi")
    }
  } catch { Write-Loi "nhip" $_; if (-not $script:Job -and $script:Trang -eq "busy") { Show-Trang "home" } }
})
$T.Start()
$W.Add_Closing({ if ($script:Job) { if (-not (Hoi ((L "closing")))) { $_.Cancel = $true } } })
Show-Dau
[void]$W.ShowDialog()
# Đã tải bản mới và bật tự cập nhật: thay tệp sau khi cửa sổ đóng
if ($Cfg.tuCapNhat -and $script:BanMoi -and -not $script:DangCapNhat) { [void](Start-Mang "ApDung" $PID) }
