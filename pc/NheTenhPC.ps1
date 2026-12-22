# Nhẹ Tênh PC - giao diện. Mở bằng "Nhe Tenh PC.bat". Tệp phải lưu UTF-8 có BOM.
param([switch]$SelfTest, [string]$OutDir = "")
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$Root = $PSScriptRoot
$Lib = Join-Path $Root "lib"
$Data = Join-Path $Root "du-lieu"
$LoiDir = Join-Path $Data "loi"
New-Item -ItemType Directory -Force -Path $Data, $LoiDir | Out-Null
. (Join-Path $Lib "ngon-ngu.ps1")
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
$SoLieu = @{ ram = 0; ramGB = ""; trong = 0; diaPt = 0; khoiDong = 0; may = "" }
function Read-SoLieu {
  try {
    $os = Get-CimInstance Win32_OperatingSystem
    $SoLieu.ram = [int](100 - 100 * $os.FreePhysicalMemory / $os.TotalVisibleMemorySize)
    $SoLieu.ramGB = "{0:N1} GB" -f ($os.TotalVisibleMemorySize / 1MB)
    $SoLieu.may = $os.Caption -replace 'Microsoft ', ''
    $d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    $SoLieu.trong = [math]::Round($d.FreeSpace / 1GB, 1)
    $SoLieu.diaPt = [int](100 - 100 * $d.FreeSpace / $d.Size)
  } catch { Write-Loi "so-lieu" $_ }
}
$Items = New-Object 'System.Collections.ObjectModel.ObservableCollection[NtItem]'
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
      (Nut "bQuet" $quet "chinh" 96 26) + (Nut "bHoanTac" (L "restore") "vien" 66 19 "0,14,0,0") + (Nut "bCaiDat" (L "settings") "vien" 66 19 "0,14,0,0")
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
      <StackPanel Grid.Column=""1"" VerticalAlignment=""Center"">$(Txt (KetLuan) 25 -Dam)$(Txt "$(L "disk"): $(L "free") $($SoLieu.trong) GB" 17 $k.phu -le "0,8,0,4")$(Txt $SoLieu.may 15 $k.phu -le "0,0,0,8")$(Nut "bQuet" $quet "chinh" 60 19)$(Nut "bHoanTac" (L "undo"))$(Nut "bCaiDat" (L "settings"))</StackPanel></Grid>"
    }
    3 {
      $bb = { param($t) "<Border Background=""$($k.the)"" CornerRadius=""18"" Padding=""18,13"" Margin=""0,0,0,10"" HorizontalAlignment=""Left"" MaxWidth=""620"">$(Txt $t 17)</Border>" }
      (& $bb (L "hello" $SoLieu.may)) + (& $bb "$(TomTat) $(KetLuan).") +
      (& $bb $(if ($Items.Count) { L "ask_see" $Items.Count } else { (L "scan_note") + "`n" + (L "ask_scan") })) +
      "<StackPanel MaxWidth=""520"" HorizontalAlignment=""Left"" Width=""520"" Margin=""0,14,0,0"">" + (Nut "bQuet" (L "start") "chinh" 58 18) + (Nut "bHoanTac" (L "restore")) + (Nut "bCaiDat" (L "settings")) + "</StackPanel>"
    }
    4 {
      $khoi = { param($l, $v, $c, $col) "<Border Grid.Column=""$col"" Background=""$c"" CornerRadius=""24"" Padding=""22,18"" Margin=""0,0,14,14""><StackPanel>$(Txt $l 15 -Dam)$(Txt $v 40 -Dam)</StackPanel></Border>" }
      (The ((Txt (KetLuan) 32 -Dam) + (Txt (L "scan_note") 16 -le "0,4,0,6") + (Nut "bQuet" $quet "chinh" 60 19)) "#FF7A59" "0,0,14,14") +
      "<Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>" + (& $khoi (L "ram_used") "$($SoLieu.ram)%" "#FFD166" 0) + (& $khoi "$(L "disk"): $(L "free")" "$($SoLieu.trong) GB" "#9BE3C4" 1) + "</Grid>" +
      "<StackPanel Margin=""0,0,14,0"">" + (Nut "bHoanTac" (L "restore")) + (Nut "bCaiDat" (L "settings") "vien") + "</StackPanel>"
    }
    default {
      $dong = { param($l, $v, $m) "<DockPanel Margin=""0,8""><TextBlock DockPanel.Dock=""Right"" Text=""$(X $v)"" FontSize=""16"" FontWeight=""Bold"" Foreground=""$m""/>$(Txt $l 16)</DockPanel><Border Height=""1"" Background=""$($k.nhat)""/>" }
      (The ((Txt "$(L "result") · $($SoLieu.may)" 14 $k.phu) + (Txt (KetLuan) 30 -Dam -le "0,2,0,8") + (& $dong "$(L "ram_used") ($($SoLieu.ramGB))" "$($SoLieu.ram)%" $mauRam) + (& $dong (L "disk") "$(L "free") $($SoLieu.trong) GB" $mauDia))) +
      (The ((Txt (L "todo") 18 -Dam) + (Txt $(if ($Items.Count) { L "pick_d" } else { (L "scan_what") + " " + (L "scan_note") }) 15 $k.phu -le "0,4,0,4") + (Nut "bQuet" $quet "chinh" 58 18))) +
      "<StackPanel Orientation=""Horizontal"">" + (Nut "bHoanTac" (L "undo") -le "0,0,10,0") + (Nut "bCaiDat" (L "settings") -le "0") + "</StackPanel>"
    }
  }
  "<StackPanel>$moi$body<Button Name=""bGioiThieu"" Background=""Transparent"" BorderThickness=""0"" Cursor=""Hand"" HorizontalAlignment=""Center"" Margin=""0,16,0,0"" Padding=""12,8"" Foreground=""$($k.phu)"" FontSize=""$(Co 14)"" Content=""$(X ((L "by" "Đặng Ngọc Sơn") + " · " + (L "about")))""/></StackPanel>"
}

function List-Xaml {
  $k = Skin
  "<Grid><Grid.RowDefinitions><RowDefinition Height=""Auto""/><RowDefinition/><RowDefinition Height=""Auto""/></Grid.RowDefinitions>
  <StackPanel>$(Txt (L "pick") 26 -Dam)$(Txt (L "pick_d") 15 $k.phu -le "0,2,0,12")</StackPanel>
  <ListBox Name=""lst"" Grid.Row=""1"" Background=""Transparent"" BorderThickness=""0"" HorizontalContentAlignment=""Stretch"" ScrollViewer.HorizontalScrollBarVisibility=""Disabled"" VirtualizingPanel.IsVirtualizingWhenGrouping=""True"">
    <ListBox.GroupStyle><GroupStyle><GroupStyle.HeaderTemplate><DataTemplate><TextBlock Text=""{Binding Name}"" FontSize=""$(Co 17)"" FontWeight=""Bold"" Foreground=""$(if ($k.nen -eq '#14181D') { $k.chinh } else { $k.chu })"" Margin=""4,14,0,4""/></DataTemplate></GroupStyle.HeaderTemplate></GroupStyle></ListBox.GroupStyle>
    <ListBox.ItemContainerStyle><Style TargetType=""ListBoxItem""><Setter Property=""Focusable"" Value=""False""/><Setter Property=""Template""><Setter.Value><ControlTemplate TargetType=""ListBoxItem""><ContentPresenter/></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle>
    <ListBox.ItemTemplate><DataTemplate><Border Background=""$($k.the)"" CornerRadius=""10"" Padding=""14,9"" Margin=""0,3,10,3""><CheckBox IsChecked=""{Binding Chon, Mode=TwoWay}"" HorizontalContentAlignment=""Stretch"" VerticalContentAlignment=""Center"">
      <DockPanel Margin=""8,0,0,0""><TextBlock DockPanel.Dock=""Right"" Text=""{Binding DungLuong}"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""12,0,0,0""/>
      <StackPanel><TextBlock Text=""{Binding Ten}"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" TextWrapping=""Wrap""/><TextBlock Text=""{Binding MoTa}"" FontSize=""$(Co 13)"" Foreground=""$($k.phu)"" TextWrapping=""Wrap""/></StackPanel></DockPanel></CheckBox></Border></DataTemplate></ListBox.ItemTemplate>
  </ListBox>
  <DockPanel Grid.Row=""2"" Margin=""0,12,0,0""><StackPanel DockPanel.Dock=""Right"" Orientation=""Horizontal"">$(Nut "bQuetLai" (L "rescan") -le "0,0,10,0")$(Nut "bDon" (L "clean") "chinh" 50 16 "0")</StackPanel><TextBlock Name=""tong"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center""/></DockPanel></Grid>"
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
  if (-not $script:Undo.Count) { $o += The (Txt (L "log_empty") 16) }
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

function El([string]$n) { [Windows.LogicalTreeHelper]::FindLogicalNode($Khung.Child, $n) }
function On([string]$n, [scriptblock]$act) {
  $e = El $n
  if ($e) { $e.Add_Click({ try { & $act } catch { Write-Loi "nut-$n" $_; [void][Windows.MessageBox]::Show((L "err" $_.Exception.Message), "Nhẹ Tênh PC") } }.GetNewClosure()) }
}
function Show-Trang([string]$t, [string]$chu = "") {
  $script:Trang = $t
  $k = Skin; $bc = New-Object Windows.Media.BrushConverter
  $Nen.Background = $bc.ConvertFromString($k.nen); $W.Background = $Nen.Background
  $W.FontFamily = New-Object Windows.Media.FontFamily $k.font
  $TieuDe.Foreground = $bc.ConvertFromString($k.chu)
  $BVe.Background = $bc.ConvertFromString($k.nhat); $BVe.BorderBrush = $BVe.Background; $BVe.Foreground = $bc.ConvertFromString($k.chu)
  $BVe.Visibility = if ($t -in "home", "busy" -or $Cfg.giaoDien -lt 0 -or $null -eq $Cfg.guiLoi) { "Collapsed" } else { "Visible" }
  $xaml = switch ($t) { "home" { Home-Xaml } "list" { List-Xaml } "busy" { Busy-Xaml $chu } "skin" { Skin-Xaml } "consent" { Consent-Xaml } "settings" { Settings-Xaml } "undo" { Undo-Xaml } "about" { About-Xaml } "lang" { Lang-Xaml } }
  if ($t -notin "list", "busy", "consent") { $xaml = "<ScrollViewer VerticalScrollBarVisibility=""Auto"">$xaml</ScrollViewer>" }
  $Khung.Child = [Windows.Markup.XamlReader]::Parse("<Grid $NS>$xaml</Grid>")
  switch ($t) {
    "home" {
      On "bQuet" { if ($Items.Count) { Show-Trang "list" } else { Start-Quet } }
      On "bHoanTac" { Show-Trang "undo" }; On "bCaiDat" { Show-Trang "settings" }; On "bCapNhat" { Restart-CapNhat }; On "bGioiThieu" { Show-Trang "about" }
    }
    "list" {
      $v = [Windows.Data.CollectionViewSource]::GetDefaultView($Items)
      if ($v.GroupDescriptions.Count -eq 0) { $v.GroupDescriptions.Add((New-Object Windows.Data.PropertyGroupDescription "Nhom")) }
      (El "lst").ItemsSource = $v
      Update-Tong
      On "bQuetLai" { Start-Quet }; On "bDon" { Start-Don }
    }
    "lang" { On "bNgu_" { Doi-Ngu "" }; foreach ($n in $NgonNgu) { $m = $n[0]; On "bNgu_$m" { Doi-Ngu $m }.GetNewClosure() } }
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
    "undo" { for ($i = 0; $i -lt $script:Undo.Count; $i++) { $f = $script:Undo[$i].File; On "bUndo$i" { Start-Viec (L "undoing") "hoan-tac.ps1" "-File `"$f`"" { Show-Trang "undo" } }.GetNewClosure() } }
  }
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
  $nhom = @{ "RAC AN TOAN" = (L "n_junk"); "CAN XEM" = (L "n_data"); "KHOI DONG" = (L "n_start"); "TAC VU DINH KY" = (L "n_task"); "HE THONG" = (L "n_sys"); "UNG DUNG" = (L "n_app"); "UNG DUNG (Store)" = (L "n_store") }
  $thuTu = "RAC AN TOAN", "KHOI DONG", "CAN XEM", "HE THONG", "TAC VU DINH KY", "UNG DUNG", "UNG DUNG (Store)"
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
function Start-Quet { Start-Viec (L "busy_scan") "quet.ps1" "" { Import-Quet; if ($Items.Count) { Show-Trang "list" } else { [void][Windows.MessageBox]::Show((L "scan_fail"), "Nhẹ Tênh PC"); Show-Trang "home" } } }
function Start-Don {
  $chon = @($Items | Where-Object { $_.Chon })
  if (-not $chon.Count) { [void][Windows.MessageBox]::Show((L "pick_first"), "Nhẹ Tênh PC"); return }
  $go = @($chon | Where-Object { $_.Go })
  $m = L "ask_clean" $chon.Count
  if ($go.Count) { $m += "`n`n" + (L "ask_remove" $go.Count ((($go | Select-Object -First 8 | ForEach-Object { $_.Ten }) -join ", ") + $(if ($go.Count -gt 8) { ", ..." }))) }
  if ([Windows.MessageBox]::Show($m, "Nhẹ Tênh PC", "YesNo", "Warning") -ne "Yes") { return }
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
    [void][Windows.MessageBox]::Show($m + "`n`n" + (L "restart"), "Nhẹ Tênh PC")
    $Items.Clear(); Show-Trang "home"
  }.GetNewClosure()
}
function Restart-CapNhat {
  Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$Lib\mang.ps1`" -Viec ApDung -ChoPid $PID -MoLai"
  $script:DangCapNhat = $true
  $W.Close()
}
$BVe.Add_Click({ Show-Trang "home" })

# ---------- Tự kiểm tra (GitHub Actions): vẽ đủ các trang của 5 giao diện ----------
if ($SelfTest) {
  $ErrorActionPreference = "Stop"
  New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
  $Cfg.guiLoi = $true
  Read-SoLieu
  if ($SoLieu.ram -le 0 -or $SoLieu.trong -le 0) { throw "Khong doc duoc RAM hoac o C" }
  foreach ($n in 1..14) { $i = New-Object NtItem; $i.Id = "$n"; $i.Ten = "Mục thử $n"; $i.MoTa = "Mô tả thử"; $i.MB = 120 * $n; $i.DungLuong = "$(120 * $n) MB"; $i.Nhom = L $(if ($n -lt 7) { "n_junk" } else { "n_app" }); $i.Chon = $n -lt 7; $i.add_PropertyChanged({ Update-Tong }); $Items.Add($i) }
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
    foreach ($n in "bQuet", "bDon", "bQuetLai", "bHoanTac", "bCaiDat", "bNgu", "bGuiLoi") { $e = El $n; if ($e) { $x = $e.TranslatePoint((New-Object Windows.Point 0, 0), $Khung).X; if ($x -lt -1 -or $x + $e.ActualWidth -gt $Khung.ActualWidth + 1) { throw "Nut $n tran khung: $noi" } } }
    $c = @(Chu $Khung.Child)
    foreach ($x in $c) { if ($x -match '\{\d\}' -or $x -cmatch '^[a-z]+_[a-z]+$') { throw "Chu chua dich o ${noi}: $x" } }
    $c
  }
  Set-Ngu "vi"; Set-Khung
  foreach ($s in 0..4) {
    $Cfg.giaoDien = $s
    foreach ($t in "home", "list", "undo", "settings", "about", "skin", "consent", "busy", "lang") { Show-Trang $t (L "busy_scan"); Ve "pc-$($s + 1)-$t"; [void](Soi "$s $t") }
  }
  foreach ($n in $NgonNgu) {
    Set-Ngu $n[0]; Set-Khung
    foreach ($s in 0..4) { $Cfg.giaoDien = $s; foreach ($t in "home", "list", "settings", "about") { Show-Trang $t; if ($s -eq 0 -or $t -eq "home") { Ve "nn-$($n[0])-$($s + 1)-$t" } else { $W.Dispatcher.Invoke([action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle) }; $c = Soi "$($n[0]) $s $t"; if ($s -eq 0 -and $t -eq "home") { Write-Host "$($n[0]): $($c.Count) cau" } } }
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
  Remove-Item $CfgFile
  $W.Close()
  Write-Host "Tu kiem tra xong: 45 trang tieng Viet, 13 ngon ngu"
  exit 0
}

# ---------- Chạy ----------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  [void][Windows.MessageBox]::Show((L "need_admin"), "Nhẹ Tênh PC"); exit 1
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
$W.Add_Closing({ if ($script:Job) { if ([Windows.MessageBox]::Show((L "closing"), "Nhẹ Tênh PC", "YesNo") -ne "Yes") { $_.Cancel = $true } } })
Show-Dau
[void]$W.ShowDialog()
# Đã tải bản mới và bật tự cập nhật: thay tệp sau khi cửa sổ đóng
if ($Cfg.tuCapNhat -and $script:BanMoi -and -not $script:DangCapNhat) { [void](Start-Mang "ApDung" $PID) }
