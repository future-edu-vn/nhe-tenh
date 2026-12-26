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
  @{ font = "Segoe UI"; nen = "#FFFFFF"; the = "#F1F5F9"; chu = "#17324D"; phu = "#3F566D"; chinh = "#17324D"; trenChinh = "#FFFFFF"; nhat = "#A9D3FF"; bao = "#B3261E"; tot = "#0E6B47"; bo = 24; co = 1.05; vien = 0 }
)
# Windows đang bật chế độ tương phản cao: dùng màu của Windows thay cho màu giao diện
function Hex($m) { "#{0:X2}{1:X2}{2:X2}" -f $m.R, $m.G, $m.B }
$SkinHC = @{ hc = $true; font = "Segoe UI"; nen = (Hex ([Windows.SystemColors]::WindowColor)); the = (Hex ([Windows.SystemColors]::WindowColor)); chu = (Hex ([Windows.SystemColors]::WindowTextColor)); phu = (Hex ([Windows.SystemColors]::WindowTextColor)); chinh = (Hex ([Windows.SystemColors]::HighlightColor)); trenChinh = (Hex ([Windows.SystemColors]::HighlightTextColor)); nhat = (Hex ([Windows.SystemColors]::WindowColor)); bao = (Hex ([Windows.SystemColors]::WindowTextColor)); tot = (Hex ([Windows.SystemColors]::WindowTextColor)); bo = 6; co = 1.0; vien = 2 }
function Skin { if ([Windows.SystemParameters]::HighContrast) { $SkinHC } elseif ($Cfg.giaoDien -ge 0 -and $Cfg.giaoDien -lt 5) { $Skins[[int]$Cfg.giaoDien] } else { $Skins[0] } }
function X([string]$s) { [Security.SecurityElement]::Escape($s) }
function Co([double]$n) { [math]::Round($n * (Skin).co) }
$NS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'

# Thang cỡ chữ: 14 phụ, 16 thân, 18 nhãn thẻ, 28 tiêu đề trang
function Txt([string]$t, [double]$size = 16, [string]$mau = "", [switch]$Dam, [string]$le = "0", [string]$can = "Left") {
  if (-not $mau) { $mau = (Skin).chu }
  $w = if ($Dam) { "Bold" } else { "Normal" }
  "<TextBlock Text=""$(X $t)"" FontSize=""$(Co $size)"" LineHeight=""$([math]::Round((Co $size) * 1.4))"" Foreground=""$mau"" FontWeight=""$w"" Margin=""$le"" TextAlignment=""$can"" TextWrapping=""Wrap""/>"
}
# kieu: chinh = việc chính của trang (mỗi trang một nút), phu = nền nhạt, vien = viền
function Nut([string]$name, [string]$t, [string]$kieu = "phu", [double]$cao = 44, [double]$size = 16, [string]$le = "0,8,0,0", [string]$them = "") {
  $k = Skin
  switch ($kieu) {
    "chinh" { $bg = $k.chinh; $fg = $k.trenChinh; $bd = $k.chinh }
    "vien"  { $bg = $k.nen; $fg = $k.chu; $bd = $k.chu }
    default { $bg = $k.nhat; $fg = $k.chu; $bd = $(if ($k.hc) { $k.chu } else { $k.nhat }) }
  }
  "<Button Name=""$name"" Style=""{DynamicResource Nut}"" Background=""$bg"" Foreground=""$fg"" BorderBrush=""$bd"" MinHeight=""$(Co $cao)"" FontSize=""$(Co $size)"" Margin=""$le"" $them Content=""$(X $t)""/>"
}
# Đầu trang giống nhau ở mọi trang
function Dau([string]$t, [string]$moTa = "") { (Txt $t 28 -Dam) + $(if ($moTa) { Txt $moTa 16 (Skin).phu -le "0,4,0,0" }) + "<Border Height=""16""/>" }
# Một dòng cài đặt: nhãn bên trái, giá trị và nút bên phải
function Hang([string]$nhan, [string]$giaTri, [string]$nut) {
  "<DockPanel Margin=""0,4"" MinHeight=""$(Co 48)""><Border DockPanel.Dock=""Right"" VerticalAlignment=""Center"" Margin=""16,0,0,0"">$nut</Border><StackPanel VerticalAlignment=""Center"">$(Txt $nhan 16 -Dam)$(if ($giaTri) { Txt $giaTri 14 (Skin).phu })</StackPanel></DockPanel>"
}
function Gat([string]$name, [string]$nhan, [bool]$bat) { "<CheckBox Name=""$name"" Style=""{DynamicResource Gat}"" IsChecked=""$bat"" Margin=""-16,0"" AutomationProperties.Name=""$(X $nhan)"">$(Txt $nhan 16 -Dam)</CheckBox>" }
function Bo-So([string]$khoa) { (L $khoa "").Trim(" :" + [char]0xFF1A + [char]0xA0 + [char]0x202F) }   # "Tự cập nhật: {0}" -> "Tự cập nhật"

function The([string]$body, [string]$nen = "", [string]$le = "0,0,0,16") {
  $k = Skin
  if (-not $nen) { $nen = $k.the }
  "<Border Background=""$nen"" CornerRadius=""$($k.bo)"" Padding=""24,16"" Margin=""$le"" BorderThickness=""$($k.vien)"" BorderBrush=""$($k.chu)""><StackPanel>$body</StackPanel></Border>"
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
  $moi = if ($script:BanMoi) { The (Hang (L "upd_new" $script:BanMoi) "" (Nut "bCapNhat" (L "upd_now") -le "0")) $k.nhat } else { "" }
  $body = switch ([math]::Max(0, [int]$Cfg.giaoDien)) {
    1 {
      (Txt (KetLuan) 36 -Dam -le "0,8,0,8") + (Txt (TomTat) 20 -le "0,0,0,24") +
      (Nut "bQuet" $quet "chinh" 96 26 "0") + (Nut "bTangToc" (L "tw") "vien" 64 20 "0,16,0,0") + (Nut "bRam" (L "t_ram") "vien" 64 20 "0,16,0,0")
    }
    2 {
      $goc = 270 * $SoLieu.ram / 100; $rad = ($goc + 135) * [math]::PI / 180
      $x = [math]::Round(150 + 120 * [math]::Cos($rad), 1).ToString([Globalization.CultureInfo]::InvariantCulture); $y = [math]::Round(150 + 120 * [math]::Sin($rad), 1).ToString([Globalization.CultureInfo]::InvariantCulture)
      $lon = if ($goc -gt 180) { 1 } else { 0 }
      "<Grid Margin=""0,24,0,0""><Grid.ColumnDefinitions><ColumnDefinition Width=""Auto""/><ColumnDefinition/></Grid.ColumnDefinitions>
      <Grid Width=""300"" Height=""262"" Margin=""0,0,32,0"" VerticalAlignment=""Center"" FlowDirection=""LeftToRight"">
        <Path Stroke=""$($k.nhat)"" StrokeThickness=""18"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Data=""M65.1,234.9 A120,120 0 1 1 234.9,234.9""/>
        <Path Stroke=""$($k.chinh)"" StrokeThickness=""18"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Data=""M65.1,234.9 A120,120 0 $lon 1 $x,$y""/>
        <StackPanel VerticalAlignment=""Center"">$(Txt (L "ram_used") 16 $k.phu -can Center)$(Txt "$($SoLieu.ram)%" 56 -Dam -can Center)</StackPanel></Grid>
      <StackPanel Grid.Column=""1"" VerticalAlignment=""Center"">$(Txt (KetLuan) 28 -Dam)$(Txt "$(L "disk"): $(L "free") $($SoLieu.trong) GB" 18 $k.phu -le "0,8,0,0")$(Txt $SoLieu.may 16 $k.phu -le "0,4,0,16")$(Nut "bQuet" $quet "chinh" 56 18 "0")$(Nut "bTangToc" (L "tw"))</StackPanel></Grid>"
    }
    3 {
      $bb = { param($t) "<Border Background=""$($k.the)"" CornerRadius=""18"" Padding=""20,12"" Margin=""0,0,0,8"" HorizontalAlignment=""Left"" MaxWidth=""600"">$(Txt $t 18)</Border>" }
      (& $bb (L "hello" $SoLieu.may)) + (& $bb "$(TomTat) $(KetLuan).") +
      (& $bb $(if ($Items.Count) { L "ask_see" $Items.Count } else { (L "scan_note") + "`n" + (L "ask_scan") })) +
      "<StackPanel HorizontalAlignment=""Right"" Width=""420"" Margin=""0,16,0,0"">" + (Nut "bQuet" (L "start") "chinh" 56 18 "0") + (Nut "bTangToc" (L "tw")) + (Nut "bRam" (L "t_ram")) + "</StackPanel>"
    }
    4 {
      $mk = if ($k.hc) { @($k.the, $k.the, $k.the) } else { @("#FF7A59", "#FFD166", "#9BE3C4") }
      $khoi = { param($l, $v, $c, $le) "<Border Background=""$c"" CornerRadius=""24"" Padding=""24,16"" Margin=""$le"" BorderThickness=""$($k.vien)"" BorderBrush=""$($k.chu)""><StackPanel>$(Txt $l 16 -Dam)$(Txt $v 40 -Dam)</StackPanel></Border>" }
      (The ((Txt (KetLuan) 32 -Dam) + (Txt (L "scan_note") 16 -le "0,4,0,16") + (Nut "bQuet" $quet "chinh" 56 18 "0")) $mk[0]) +
      "<UniformGrid Columns=""2"" Margin=""0,0,0,8"">" + (& $khoi (L "ram_used") "$($SoLieu.ram)%" $mk[1] "0,0,8,0") + (& $khoi "$(L "disk"): $(L "free")" "$($SoLieu.trong) GB" $mk[2] "8,0,0,0") + "</UniformGrid>" +
      "<UniformGrid Columns=""2"">" + (Nut "bTangToc" (L "tw") -cao 56 -le "0,8,8,0") + (Nut "bRam" (L "t_ram") -cao 56 -le "8,8,0,0") + "</UniformGrid>"
    }
    default {
      $dong = { param($l, $v, $m) "<Border Height=""1"" Background=""$($k.nhat)""/><DockPanel Margin=""0,12""><TextBlock DockPanel.Dock=""Right"" Text=""$(X $v)"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$m"" Margin=""16,0,0,0""/>$(Txt $l 16)</DockPanel>" }
      $o = { param($n, $t, $m, $le) The ((Txt $t 18 -Dam) + (Txt $m 14 $k.phu -le "0,4,0,8") + (Nut $n (L "view") -le "0")) "" $le }
      (The ((Txt "$(L "result") · $($SoLieu.may)" 14 $k.phu) + (Txt (KetLuan) 28 -Dam -le "0,4,0,12") + (& $dong "$(L "ram_used") ($($SoLieu.ramGB))" "$($SoLieu.ram)%" $mauRam) + (& $dong (L "disk") "$(L "free") $($SoLieu.trong) GB" $mauDia) +
        (Nut "bQuet" $quet "chinh" 56 18 "0,4,0,0") + (Txt (L "scan_note") 14 $k.phu -le "0,8,0,0"))) +
      "<UniformGrid Columns=""2"">" + (& $o "bTangToc" (L "tw") (L "tw_m") "0,0,8,0") + (& $o "bRam" (L "ram_top") (L "ram_m") "8,0,0,0") + "</UniformGrid>"
    }
  }
  "<StackPanel>$moi$body<Button Name=""bGioiThieu"" Style=""{DynamicResource Nut}"" Background=""Transparent"" BorderBrush=""Transparent"" HorizontalAlignment=""Center"" Margin=""0,16,0,0"" MinHeight=""40"" FontWeight=""Normal"" Foreground=""$($k.phu)"" FontSize=""$(Co 14)"" Content=""$(X ((L "by" "Đặng Ngọc Sơn") + " · " + (L "about")))""/></StackPanel>"
}

# Khung danh sách dùng chung. kieu Tich = chọn thứ để xử lý (dọn), Gat = bật tắt trạng thái (tăng tốc, khởi động)
function DanhSach-Xaml([string]$tieuDe, [string]$moTa, [string]$nut, [string]$kieu = "Tich", [string]$duoiDau = "") {
  $k = Skin
  $phai = if ($kieu -eq "Tich") { "<TextBlock DockPanel.Dock=""Right"" Text=""{Binding DungLuong}"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""16,0,0,0""/>" } else { "" }
  # Nhãn "Cân nhắc" có biểu tượng, không chỉ dựa vào màu
  $huy = if ($kieu -eq "Gat") { "<Border Name=""huy"" DockPanel.Dock=""Right"" Background=""$($k.nhat)"" BorderBrush=""$($k.phu)"" BorderThickness=""$(if ($k.hc) { 1 } else { 0 })"" CornerRadius=""10"" Padding=""10,2"" Margin=""12,0,4,0"" VerticalAlignment=""Center""><StackPanel Orientation=""Horizontal""><TextBlock Text=""&#xE7BA;"" FontFamily=""Segoe MDL2 Assets"" FontSize=""$(Co 13)"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""0,0,6,0""/><TextBlock Text=""{Binding DungLuong}"" FontSize=""$(Co 14)"" Foreground=""$($k.chu)""/></StackPanel></Border>" } else { "" }
  $anHuy = if ($huy) { "<DataTrigger Binding=""{Binding DungLuong}"" Value=""""><Setter TargetName=""huy"" Property=""Visibility"" Value=""Collapsed""/></DataTrigger>" } else { "" }
  # Chữ to: dòng tổng kết nằm trên, nút nằm dưới, để không ép nhau
  $viTri = if ($k.co -gt 1.2) { "Bottom" } else { "Right" }; $leDuoi = if ($k.co -gt 1.2) { 12 } else { 0 }
  $gon = if ($script:Trang -eq "start") { "TextTrimming=""CharacterEllipsis"" ToolTip=""{Binding MoTa}""" } else { "TextWrapping=""Wrap""" }
  "<Grid><Grid.RowDefinitions><RowDefinition Height=""Auto""/><RowDefinition/><RowDefinition Height=""Auto""/></Grid.RowDefinitions>
  <StackPanel>$(Dau $tieuDe $moTa)$duoiDau</StackPanel>
  <ListBox Name=""lst"" Grid.Row=""1"" Background=""Transparent"" BorderThickness=""0"" Padding=""0"" Focusable=""False"" KeyboardNavigation.TabNavigation=""Continue"" HorizontalContentAlignment=""Stretch"" ScrollViewer.HorizontalScrollBarVisibility=""Disabled"" VirtualizingPanel.IsVirtualizingWhenGrouping=""True"">
    <ListBox.GroupStyle><GroupStyle><GroupStyle.HeaderTemplate><DataTemplate><TextBlock Text=""{Binding Name}"" FontSize=""$(Co 18)"" FontWeight=""Bold"" Foreground=""$(if ($k.nen -eq '#14181D') { $k.chinh } else { $k.chu })"" Margin=""0,16,0,4""/></DataTemplate></GroupStyle.HeaderTemplate></GroupStyle></ListBox.GroupStyle>
    <ListBox.ItemContainerStyle><Style TargetType=""ListBoxItem""><Setter Property=""Focusable"" Value=""False""/><Setter Property=""Template""><Setter.Value><ControlTemplate TargetType=""ListBoxItem""><ContentPresenter/></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle>
    <ListBox.ItemTemplate><DataTemplate><CheckBox Style=""{DynamicResource $kieu}"" IsChecked=""{Binding Chon, Mode=TwoWay}"" Margin=""0,4,12,4"" AutomationProperties.Name=""{Binding Ten}"" AutomationProperties.HelpText=""{Binding MoTa}"">
      <DockPanel>$phai$huy<StackPanel VerticalAlignment=""Center""><TextBlock Text=""{Binding Ten}"" FontSize=""$(Co 16)"" FontWeight=""SemiBold"" Foreground=""$($k.chu)"" TextWrapping=""Wrap""/><TextBlock Name=""moTa"" Text=""{Binding MoTa}"" FontSize=""$(Co 14)"" Foreground=""$($k.phu)"" $gon/></StackPanel></DockPanel></CheckBox>
      <DataTemplate.Triggers><DataTrigger Binding=""{Binding MoTa}"" Value=""""><Setter TargetName=""moTa"" Property=""Visibility"" Value=""Collapsed""/></DataTrigger>$anHuy</DataTemplate.Triggers></DataTemplate></ListBox.ItemTemplate>
  </ListBox>
  <DockPanel Grid.Row=""2"" Margin=""0,16,0,0""><StackPanel DockPanel.Dock=""$viTri"" HorizontalAlignment=""Right"" Orientation=""Horizontal"">$nut</StackPanel><TextBlock Name=""tong"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" TextWrapping=""Wrap"" Margin=""0,0,16,$leDuoi"" AutomationProperties.LiveSetting=""Polite""/></DockPanel></Grid>"
}
function List-Xaml {
  if (-not $Items.Count) { return "<StackPanel>" + (Dau (L "nav_clean") (L "scan_what")) + (The ((Txt (L "scan_note") 16) + (Nut "bQuet" (L "scan") "chinh" 56 18 "0,16,0,0"))) + "</StackPanel>" }
  DanhSach-Xaml (L "pick") (L "pick_d") ((Nut "bQuetLai" (L "rescan") -le "0,0,8,0") + (Nut "bDon" (L "clean") "chinh" 48 16 "0"))
}
$NhomTT = "g_speed", "g_priv", "g_ads", "g_ai", "g_look"
function Tweak-Xaml {
  $co = @($Chinh | ForEach-Object { $_.Nhom } | Select-Object -Unique)
  $loc = "<WrapPanel Margin=""0,0,0,4"">" + (Nut "bLoc_all" (L "all") -cao 40 -le "0,0,8,8" -them "MinWidth=""64""") + ((@($NhomTT | Where-Object { $co -contains (L $_) }) | ForEach-Object { Nut "bLoc_$_" (L $_) -cao 40 -le "0,0,8,8" }) -join "") + "</WrapPanel>"
  DanhSach-Xaml (L "tw") (L "tw_d") ((Nut "bKhuyen" (L "tw_rec") -le "0,0,8,0") + (Nut "bApDung" (L "apply") "chinh" 48 16 "0")) "Gat" $loc
}
function Start-Xaml { DanhSach-Xaml (L "n_start") (L "st_d") (Nut "bApDung" (L "apply") "chinh" 48 16 "0") "Gat" $(if (-not $Chinh.Count) { The (Txt (L "none") 16) }) }
function Ram-Xaml {
  $k = Skin; $r = $script:Ram
  $d = { param($l, $v) "<DockPanel Margin=""0,6""><TextBlock DockPanel.Dock=""Right"" Text=""$(X $v)"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" Margin=""16,0,0,0""/>$(Txt $l 16 $k.phu)</DockPanel>" }
  $goiY = { param($t) The "<DockPanel><TextBlock Text=""&#xEA80;"" FontFamily=""Segoe MDL2 Assets"" FontSize=""$(Co 20)"" Foreground=""$($k.chu)"" Margin=""0,2,14,0""/>$(Txt $t 16 -Dam)</DockPanel>" $k.nhat }
  $o = "<StackPanel><DockPanel><Border DockPanel.Dock=""Right"" VerticalAlignment=""Top"">$(Nut "bDoLai" (L "rescan") -le "0")</Border><StackPanel>$(Dau (L "ram_top") (L "ram_m"))</StackPanel></DockPanel>"
  if ($r.may.o -eq "HDD") { $o += & $goiY (L "adv_ssd") }
  if ($SoLieu.ramSo -gt 0 -and $SoLieu.ramSo -le 4.2) { $o += & $goiY (L "adv_ram") }
  $max = [math]::Max(1, (@($r.app) | Measure-Object mb -Maximum).Maximum)
  $b = ""; $i = 0
  foreach ($a in @($r.app)) {
    # Cột nút luôn giữ chỗ để số liệu thẳng hàng
    $dong = if ($a.dong) { Nut "bDong$i" (L "close") -cao 40 -size 14 -le "0" -them "AutomationProperties.Name=""$(X ((L "close") + " " + $a.ten))"" Padding=""8,6""" } else { "" }
    $nut = "<Border DockPanel.Dock=""Right"" Width=""$(Co 132)"" Margin=""16,0,0,0"" VerticalAlignment=""Center"">$dong</Border>"
    $b += "<DockPanel Margin=""0,8""><Image Name=""ic$i"" Width=""36"" Height=""36"" Margin=""0,0,16,0""/>$nut<TextBlock DockPanel.Dock=""Right"" Text=""$("{0:N0} MB" -f $a.mb)"" MinWidth=""$(Co 84)"" TextAlignment=""Right"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""16,0,0,0""/><StackPanel VerticalAlignment=""Center"">$(Txt $a.ten 16)<ProgressBar Value=""$([int](100 * $a.mb / $max))"" Height=""6"" Margin=""0,4,0,0"" Foreground=""$($k.chinh)"" Background=""$($k.nhat)"" BorderThickness=""0"" Focusable=""False""/></StackPanel></DockPanel>"
    $i++
  }
  $o + (The ($b + (& $d "Windows" ("{0:N0} MB" -f $r.win)))) +
    (The ((& $d "RAM" "$($SoLieu.ram)% / $($SoLieu.ramGB)") + (& $d "CPU" $r.may.cpu) + (& $d (L "disk") "$($r.may.o)  $(L "free") $($SoLieu.trong) GB") + (Txt (L "up" $r.may.ngay) 14 $k.phu -le "0,6,0,0"))) + "</StackPanel>"
}
function Busy-Xaml([string]$t) {
  $k = Skin
  "<StackPanel VerticalAlignment=""Center"" MaxWidth=""560"">$(Txt $t 28 -Dam -can Center)<TextBlock Name=""buoc"" FontSize=""$(Co 18)"" Foreground=""$($k.phu)"" TextAlignment=""Center"" TextWrapping=""Wrap"" MinHeight=""$(Co 52)"" Margin=""0,12,0,12"" Text=""$(X (L "starting"))"" AutomationProperties.LiveSetting=""Polite""/><ProgressBar Name=""tienDo"" IsIndeterminate=""True"" Height=""12"" Foreground=""$($k.chinh)"" Background=""$($k.nhat)"" BorderThickness=""0""/></StackPanel>"
}
# Bước có dạng "2/6 ..." thì thanh chạy theo phần trăm, không thì chạy qua lại
function Set-Buoc([string]$t) {
  $b = El "buoc"; if (-not $b -or $b.Text -eq $t) { return }
  $b.Text = $t; $p = El "tienDo"
  if ($t -match '(\d+)/(\d+)' -and [int]$Matches[2] -gt 0) { $p.IsIndeterminate = $false; $p.Value = 100 * [int]$Matches[1] / [int]$Matches[2] }
}
function Skin-Xaml {
  $o = "<StackPanel>" + "<DockPanel><Border DockPanel.Dock=""Right"" VerticalAlignment=""Top"">$(Nut "bNgu" "Language: $(Ten-Ngu $MaNgu)" -le "0")</Border><StackPanel>$(Dau (L "pick_skin") (L "later"))</StackPanel></DockPanel>"
  for ($i = 0; $i -lt 5; $i++) {
    $k = $Skins[$i]; $dang = if ($i -eq $Cfg.giaoDien) { " (" + (L "in_use") + ")" } else { "" }
    $o += "<Border Background=""$($k.nen)"" CornerRadius=""16"" BorderBrush=""$(if ($dang) { $k.chinh } else { $k.phu })"" BorderThickness=""$(if ($dang) { 3 } else { 1 })"" Padding=""24,16"" Margin=""0,0,0,12""><DockPanel><Button Name=""bSkin$i"" DockPanel.Dock=""Right"" Style=""{DynamicResource Nut}"" Tag=""$($k.bo)"" Background=""$($k.chinh)"" BorderBrush=""$($k.chinh)"" Foreground=""$($k.trenChinh)"" FontSize=""16"" MinHeight=""44"" MinWidth=""120"" AutomationProperties.Name=""$(X ((L "choose") + " " + (L "k$i")))"" Content=""$(X (L "choose"))""/><StackPanel VerticalAlignment=""Center""><TextBlock Text=""$(X ((L "k$i") + $dang))"" FontFamily=""$($k.font)"" FontSize=""$([math]::Round(19 * $k.co))"" FontWeight=""Bold"" Foreground=""$($k.chu)""/><TextBlock Text=""$(X (L "kd$i"))"" FontFamily=""$($k.font)"" FontSize=""$([math]::Round(14 * $k.co))"" Foreground=""$($k.phu)"" TextWrapping=""Wrap""/></StackPanel></DockPanel></Border>"
  }
  $o + "</StackPanel>"
}
function Consent-Xaml {
  "<StackPanel MaxWidth=""620"" VerticalAlignment=""Center"">" + (Dau (L "consent") (L "later")) +
  (The ((Txt (L "c_yes") 16) + (Txt (L "c_no") 16 -le "0,12,0,0"))) +
  (Nut "bDongY" (L "agree") "chinh" 56 18 "0") + (Nut "bTuChoi" (L "decline") -cao 48) + "</StackPanel>"
}
function Lang-Xaml {
  $d = { param($m, $t) $c = ([string]$Cfg.ngonNgu -eq $m); (Nut "bNgu_$m" $(if ($c) { "✓ $t" } else { $t }) $(if ($c) { "chinh" } else { "phu" }) -le "0,0,10,10") }
  "<StackPanel>" + (Dau (L "language")) + "<UniformGrid Columns=""2"">" + (& $d "" (L "lang_auto")) + (($NgonNgu | ForEach-Object { & $d $_[0] $_[1] }) -join "") + "</UniformGrid></StackPanel>"
}
# Áp ngôn ngữ cho phần khung; tiếng Ả Rập viết từ phải sang trái
function Set-Khung {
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
  "<StackPanel>" + (Dau (L "settings")) +
  (The ((Hang (L "look") (L "k$([math]::Max(0, [int]$Cfg.giaoDien))") (Nut "bDoiGiaoDien" (L "change") -le "0")) + (Hang (L "language") (Ten-Ngu $MaNgu) (Nut "bNgu" (L "change") -le "0")))) +
  (The ((Gat "bTuCapNhat" (Bo-So "auto_upd") ([bool]$Cfg.tuCapNhat)) + (Gat "bGuiLoi" (Bo-So "auto_rep") ([bool]$Cfg.guiLoi)))) +
  (The (Hang "Nhẹ Tênh PC" (L "version" $Version) (Nut "bGioiThieu" (L "about") -le "0"))) + "</StackPanel>"
}
function About-Xaml {
  $k = Skin
  $d = { param($t) Txt $t 16 $k.phu -le "0,4,0,0" }
  "<StackPanel>" +
  (The ("<StackPanel Orientation=""Horizontal""><Image Name=""logo"" Width=""72"" Height=""72"" Margin=""0,0,20,0""/><StackPanel VerticalAlignment=""Center"">" + (Txt "Nhẹ Tênh PC" 28 -Dam) + (Txt (L "version" $Version) 16 $k.phu) + "</StackPanel></StackPanel>")) +
  (The ((Txt (L "dev") 18 -Dam) + (& $d "Đặng Ngọc Sơn · sondn3105@gmail.com") + (& $d (L "dev_d")) + "<WrapPanel Margin=""0,12,0,0"">" + (Nut "bEmail" (L "mail") -le "0,0,8,8") + (Nut "bTrang" (L "site") -le "0,0,8,8") + (Nut "bGopY" (L "issues") -le "0,0,8,8") + "</WrapPanel>")) +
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
  $o = "<StackPanel>" + (Dau (L "restore") (L "undo_d"))
  $dangBat = (Read-Goc).Count
  if ($dangBat) { $o += The (Hang (L "tw") "" (Nut "bTraHet" (L "undo_n" $dangBat) -le "0")) }
  if (-not $script:Undo.Count -and -not $dangBat) { $o += The (Txt (L "log_empty") 16) }
  for ($i = 0; $i -lt [math]::Min(20, $script:Undo.Count); $i++) { $u = $script:Undo[$i]; $o += The (Hang (L "undo_at" $u.Ngay.ToString("g")) ($u.Muc -join ", ") (Nut "bUndo$i" (L "undo_n" $u.Muc.Count) -le "0")) }
  $o + (The (Hang (L "rp") (L "rp_d") (Nut "bDiem" (L "rp_now") -le "0"))) + "</StackPanel>"
}

# ---------- Cửa sổ ----------
function New-Window {
  [xml]$x = @"
<Window $NS Title="Nhẹ Tênh PC" Width="1080" Height="740" MinWidth="900" MinHeight="620" WindowStartupLocation="CenterScreen" UseLayoutRounding="True">
  <Window.Resources>
    <Style x:Key="Nut" TargetType="Button">
      <Setter Property="Padding" Value="20,8"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Cursor" Value="Hand"/><Setter Property="BorderThickness" Value="2"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Grid><Border x:Name="v" Margin="-4" BorderThickness="2" BorderBrush="Transparent" CornerRadius="{DynamicResource BoVong}"/>
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="{DynamicResource BoNut}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"><ContentPresenter.Resources><Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="TextAlignment" Value="Center"/></Style></ContentPresenter.Resources></ContentPresenter></Border></Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.86"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.68"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="v" Property="BorderBrush" Value="{DynamicResource MauChu}"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Menu" TargetType="Button">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="Transparent" BorderBrush="Transparent" BorderThickness="2" CornerRadius="{DynamicResource BoNut}" Padding="8,8,12,8">
          <DockPanel><Border x:Name="g" DockPanel.Dock="Left" Width="4" CornerRadius="2" Background="Transparent" Margin="0,2,10,2"/><ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource MauNhat}"/></Trigger>
          <Trigger Property="Tag" Value="1"><Setter TargetName="b" Property="Background" Value="{DynamicResource MauNhat}"/><Setter TargetName="g" Property="Background" Value="{DynamicResource MauChinh}"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource MauChu}"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Tich" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Border x:Name="o" Background="{DynamicResource MauThe}" BorderBrush="{DynamicResource MauVienO}" BorderThickness="2" CornerRadius="10" Padding="14,10" MinHeight="48">
          <DockPanel><Border x:Name="h" DockPanel.Dock="Left" Width="24" Height="24" CornerRadius="6" BorderThickness="2" BorderBrush="{DynamicResource MauPhu}" Margin="0,0,14,0" VerticalAlignment="Center"><TextBlock x:Name="d" Text="&#xE73E;" FontFamily="Segoe MDL2 Assets" FontSize="14" Foreground="{DynamicResource MauTrenChinh}" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Hidden"/></Border>
          <ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="h" Property="Background" Value="{DynamicResource MauChinh}"/><Setter TargetName="h" Property="BorderBrush" Value="{DynamicResource MauChinh}"/><Setter TargetName="d" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="o" Property="BorderBrush" Value="{DynamicResource MauPhu}"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="o" Property="BorderBrush" Value="{DynamicResource MauChu}"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Gat" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Border x:Name="o" Background="{DynamicResource MauThe}" BorderBrush="{DynamicResource MauVienO}" BorderThickness="2" CornerRadius="10" Padding="14,10" MinHeight="48">
          <DockPanel><Grid DockPanel.Dock="Right" Width="48" Height="26" Margin="16,0,0,0" VerticalAlignment="Center">
            <Border x:Name="r" CornerRadius="13" BorderThickness="2" BorderBrush="{DynamicResource MauPhu}" Background="Transparent"/><Ellipse x:Name="n" Width="14" Height="14" Fill="{DynamicResource MauPhu}" HorizontalAlignment="Left" Margin="6,0"/></Grid>
          <ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="r" Property="Background" Value="{DynamicResource MauChinh}"/><Setter TargetName="r" Property="BorderBrush" Value="{DynamicResource MauChinh}"/><Setter TargetName="n" Property="Fill" Value="{DynamicResource MauTrenChinh}"/><Setter TargetName="n" Property="HorizontalAlignment" Value="Right"/></Trigger>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="o" Property="BorderBrush" Value="{DynamicResource MauPhu}"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="o" Property="BorderBrush" Value="{DynamicResource MauChu}"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <DockPanel Name="nen"><Border Name="menu" DockPanel.Dock="Left"/><Border Name="khung" Padding="32,24,32,24"/></DockPanel>
</Window>
"@
  [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
}
$W = New-Window
$Nen = $W.FindName("nen"); $Khung = $W.FindName("khung"); $Menu = $W.FindName("menu")

# ---------- Menu bên trái: mọi chức năng cách một lần bấm, luôn biết đang ở đâu ----------
$MucMenu = @(@("home", "nav_home", "E80F"), @("list", "nav_clean", "E74D"), @("tweak", "nav_tw", "E945"), @("ram", "ram_top", "E9D9"), @("start", "nav_start", "E7E8"), @("undo", "undo", "E7A7"), @("settings", "settings", "E713"))
$script:MenuCu = ""
function Set-Mau {
  $k = Skin; $bc = New-Object Windows.Media.BrushConverter
  foreach ($c in @{ MauNen = $k.nen; MauThe = $k.the; MauChu = $k.chu; MauPhu = $k.phu; MauChinh = $k.chinh; MauTrenChinh = $k.trenChinh; MauNhat = $k.nhat; MauVienO = $(if ($k.vien) { $k.phu } else { $k.the }) }.GetEnumerator()) { $W.Resources[$c.Key] = $bc.ConvertFromString($c.Value).psobject.BaseObject }   # WPF không nhận đối tượng bọc của PowerShell
  $bo = [math]::Min(14, $k.bo)
  $W.Resources["BoNut"] = ([Windows.CornerRadius]::new($bo)).psobject.BaseObject
  $W.Resources["BoVong"] = ([Windows.CornerRadius]::new($bo + 4)).psobject.BaseObject
  $Nen.Background = $W.Resources["MauNen"]; $W.Background = $Nen.Background
  $W.FontFamily = New-Object Windows.Media.FontFamily $k.font
}
function Show-Menu([string]$t) {
  $k = Skin
  $moDau = $Cfg.giaoDien -lt 0 -or $null -eq $Cfg.guiLoi   # lần mở đầu chưa có chức năng nào để đi tới
  $Menu.Visibility = if ($moDau) { "Collapsed" } else { "Visible" }
  if ($moDau) { return }
  $dau = "$($Cfg.giaoDien)|$MaNgu|$($k.nen)"
  if ($script:MenuCu -ne $dau) {
    $script:MenuCu = $dau
    $b = ""
    foreach ($m in $MucMenu) { $b += "<Button Name=""m_$($m[0])"" DockPanel.Dock=""$(if ($m[0] -eq "settings") { "Bottom" } else { "Top" })"" Style=""{DynamicResource Menu}"" MinHeight=""$(Co 44)"" Margin=""0,0,0,4"" AutomationProperties.Name=""$(X (L $m[1]))""><DockPanel><TextBlock Text=""&#x$($m[2]);"" FontFamily=""Segoe MDL2 Assets"" FontSize=""$(Co 18)"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""0,0,12,0""/>$(Txt (L $m[1]) 16)</DockPanel></Button>" }
    # "Cài đặt" nằm cuối nên phải khai báo trước phần còn lại
    $Menu.Child = [Windows.Markup.XamlReader]::Parse("<Border $NS Background=""$($k.the)"" BorderBrush=""$(if ($k.vien) { $k.chu } else { $k.nhat })"" BorderThickness=""0,0,$([math]::Max(1, $k.vien)),0"" Padding=""12,24,12,16"" Width=""$(Co 224)""><DockPanel LastChildFill=""False""><StackPanel DockPanel.Dock=""Top"" Orientation=""Horizontal"" Margin=""10,0,0,20""><Image Name=""logoTren"" Width=""36"" Height=""36"" Margin=""0,0,12,0""/>$(Txt "Nhẹ Tênh" 20 -Dam)</StackPanel>$b</DockPanel></Border>")
    if ($Logo) { [Windows.LogicalTreeHelper]::FindLogicalNode($Menu.Child, "logoTren").Source = $Logo }
    foreach ($m in $MucMenu) { $ten = $m[0]; [Windows.LogicalTreeHelper]::FindLogicalNode($Menu.Child, "m_$ten").Add_Click({ try { Go-Toi $ten } catch { Write-Loi "menu-$ten" $_; Bao (L "err" $_.Exception.Message) } }.GetNewClosure()) }
  }
  $o = if ($t -in "skin", "lang", "about", "consent") { "settings" } else { $t }
  foreach ($m in $MucMenu) {
    $n = [Windows.LogicalTreeHelper]::FindLogicalNode($Menu.Child, "m_$($m[0])")
    $n.IsEnabled = $t -ne "busy"
    if ($t -ne "busy") { $n.Tag = $(if ($m[0] -eq $o) { "1" } else { "0" }) }
  }
}
function Go-Toi([string]$t) {
  # Còn thay đổi chưa áp dụng thì hỏi trước khi bỏ
  if ($script:Trang -in "tweak", "start") { $n = So-Doi; if ($n -and -not (Hoi (L "leave_ask" $n))) { return } }
  switch ($t) {
    "tweak" { Read-Chinh; $script:Loc = "all"; Show-Trang "tweak" }
    "start" { Read-KhoiDongList; Show-Trang "start" }
    "ram" { Start-Ram }
    default { Show-Trang $t }
  }
}
$script:Trang = ""
$script:Loc = "all"
Set-Khung
$Logo = $null
try { $Logo = [Windows.Media.Imaging.BitmapFrame]::Create([Uri](Join-Path $Root "icon.png"), "None", "OnLoad"); $W.Icon = $Logo } catch { Write-Loi "logo" $_ }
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
  Set-Mau; Show-Menu $t
  $xaml = switch ($t) { "home" { Home-Xaml } "list" { List-Xaml } "busy" { Busy-Xaml $chu } "skin" { Skin-Xaml } "consent" { Consent-Xaml } "settings" { Settings-Xaml } "undo" { Undo-Xaml } "about" { About-Xaml } "lang" { Lang-Xaml } "tweak" { Tweak-Xaml } "start" { Start-Xaml } "ram" { Ram-Xaml } }
  # Trang danh sách tự cuộn phần giữa, nút luôn ở dưới; các trang khác cuộn cả trang. Bề ngang có giới hạn để dễ đọc
  if ($t -in "tweak", "start", "busy", "consent" -or ($t -eq "list" -and $Items.Count)) { $xaml = "<Grid MaxWidth=""$(Co 880)"">$xaml</Grid>" }
  else { $xaml = "<ScrollViewer VerticalScrollBarVisibility=""Auto"" Focusable=""False""><Grid MaxWidth=""$(Co 880)"" Margin=""4,4,16,4"">$xaml</Grid></ScrollViewer>" }
  $Khung.Child = [Windows.Markup.XamlReader]::Parse("<Grid $NS>$xaml</Grid>")
  switch ($t) {
    "home" {
      On "bQuet" { if ($Items.Count) { Show-Trang "list" } else { Start-Quet } }
      On "bTangToc" { Go-Toi "tweak" }; On "bRam" { Start-Ram }; On "bCapNhat" { Restart-CapNhat }; On "bGioiThieu" { Show-Trang "about" }
    }
    "list" {
      if (-not $Items.Count) { On "bQuet" { Start-Quet }; break }
      (El "lst").ItemsSource = Get-Khung $Items
      Update-Tong
      On "bQuetLai" { Start-Quet }; On "bDon" { Start-Don }
    }
    "lang" { On "bNgu_" { Doi-Ngu "" }; foreach ($n in $NgonNgu) { $m = $n[0]; On "bNgu_$m" { Doi-Ngu $m }.GetNewClosure() } }
    { $_ -in "tweak", "start" } {
      (El "lst").ItemsSource = Get-Khung $Chinh
      if ($t -eq "start") { $script:Loc = "all" }
      Set-Loc $script:Loc
      foreach ($n in @("all") + $NhomTT) { $g = $n; On "bLoc_$n" { Set-Loc $g }.GetNewClosure() }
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
    "undo" { On "bDiem" { Start-Viec (L "rp_busy") "chinh.ps1" "-Viec DiemKhoiPhuc" { Show-DiemKhoiPhuc } }; On "bTraHet" { Start-Viec (L "undoing") "chinh.ps1" "-Viec TraHet" { Show-KetQua "undo" } }; for ($i = 0; $i -lt $script:Undo.Count; $i++) { $f = $script:Undo[$i].File; On "bUndo$i" { Start-Viec (L "undoing") "hoan-tac.ps1" "-File `"$f`"" { Show-Trang "undo" } }.GetNewClosure() } }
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
function So-Doi { @($Chinh | Where-Object { $_.Chon -ne $_.Goc }).Count }
function Update-Chinh { $e = El "tong"; if (-not $e -or $script:Trang -notin "tweak", "start") { return }; $n = So-Doi; $e.Text = L "tw_sum" $n; (El "bApDung").IsEnabled = $n -gt 0 }
# Lọc theo nhóm: chỉ ẩn bớt, lựa chọn ở nhóm khác vẫn giữ
function Set-Loc([string]$nhom) {
  $script:Loc = $nhom
  $v = [Windows.Data.CollectionViewSource]::GetDefaultView($Chinh)
  if ($nhom -eq "all") { $v.Filter = $null } else { $ten = L $nhom; $v.Filter = [Predicate[object]]{ param($x) $x.Nhom -eq $ten }.GetNewClosure() }
  foreach ($n in @("all") + $NhomTT) {
    $b = El "bLoc_$n"; if (-not $b) { continue }
    $chon = $n -eq $nhom
    $b.Background = $W.Resources[$(if ($chon) { "MauChu" } else { "MauNhat" })]; $b.BorderBrush = $b.Background; $b.Foreground = $W.Resources[$(if ($chon) { "MauNen" } else { "MauChu" })]
    [Windows.Automation.AutomationProperties]::SetItemStatus($b, $(if ($chon) { L "in_use" } else { "" }))
  }
}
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
  Show-Trang "undo"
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
  (El "bDon").IsEnabled = $c.Count -gt 0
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
  function Nut-Trong($o) {
    if ($o -is [Windows.Controls.Button]) { $o }
    if ($o -is [Windows.DependencyObject]) { foreach ($c in [Windows.LogicalTreeHelper]::GetChildren($o)) { Nut-Trong $c } }
  }
  function Chu-Ve($o) {
    if ($o -is [Windows.Controls.TextBlock]) { return $o }
    for ($q = 0; $q -lt [Windows.Media.VisualTreeHelper]::GetChildrenCount($o); $q++) { Chu-Ve ([Windows.Media.VisualTreeHelper]::GetChild($o, $q)) }
  }
  $script:LoiVe = @()   # gom hết rồi báo một lần
  function Soi([string]$noi) {
    foreach ($e in @(Nut-Trong $Khung.Child)) {
      # Nút không tràn khung, chữ không bị cắt, đủ lớn để bấm
      $x = $e.TranslatePoint((New-Object Windows.Point 0, 0), $Khung).X; if ($W.FlowDirection -eq "RightToLeft") { $x = [math]::Abs($x) }
      if ($x -lt -1 -or $x + $e.ActualWidth -gt $Khung.ActualWidth + 1) { $script:LoiVe += "Nut $($e.Name) tran khung: $noi" }
      if ($e.ActualHeight -lt 39) { $script:LoiVe += "Nut $($e.Name) qua thap ($($e.ActualHeight)): $noi" }
    }
    foreach ($g in @($Khung.Child, $Menu.Child)) { if ($g) { foreach ($t in @(Chu-Ve $g)) {
      # Dựng lại dòng chữ với đúng bề ngang đang có: thiếu chiều cao hoặc không đủ chỗ cho từ dài nhất là bị cắt
      if ($t.Text -and $t.TextTrimming -eq "None" -and $t.IsVisible) {
        $rong = $t.ActualWidth + 2
        $tuDai = $t.Text -split '\s' | Sort-Object Length -Descending | Select-Object -First 1
        if ($tuDai -match "[\u3000-\u9FFF\uAC00-\uD7AF]") { $tuDai = "" }   # chữ Hán, Nhật, Hàn ngắt dòng ở bất kỳ chỗ nào
        foreach ($thu in @(@($t.Text, $rong), @($tuDai, [double]::PositiveInfinity))) {
          $m = New-Object Windows.Controls.TextBlock; $m.Text = $thu[0]; $m.TextWrapping = $t.TextWrapping; $m.LineHeight = $t.LineHeight; $m.FontSize = $t.FontSize; $m.FontWeight = $t.FontWeight; $m.FontFamily = $t.FontFamily; $m.Language = $t.Language
          $m.Measure((New-Object Windows.Size ([double]$thu[1]), ([double]::PositiveInfinity)))
          if ($m.DesiredSize.Width -gt $rong + 1 -or $m.DesiredSize.Height -gt $t.ActualHeight + 2) { $script:LoiVe += "Chu bi cat '$($t.Text)' (can $([int]$m.DesiredSize.Width)x$([int]$m.DesiredSize.Height), co $([int]$t.ActualWidth)x$([int]$t.ActualHeight)): $noi"; break }
        }
      }
    } } }
    $c = @(Chu $Khung.Child) + @(if ($Menu.Child) { Chu $Menu.Child })
    foreach ($x in $c) { if ($x -match '\{\d\}' -or $x -cmatch '^[a-z]+_[a-z_]+$') { $script:LoiVe += "Chu chua dich o ${noi}: $x" } }
    $c
  }
  Set-Ngu "vi"; Set-Khung
  foreach ($s in 0..4) {
    $Cfg.giaoDien = $s
    foreach ($t in "home", "list", "undo", "settings", "about", "skin", "consent", "busy", "lang", "tweak", "start", "ram", "empty") {
      if ($t -eq "start") { Read-KhoiDongList }
      if ($t -eq "empty") { $giu = @($Items); $Items.Clear(); Show-Trang "list"; Ve "pc-$($s + 1)-$t"; [void](Soi "$s $t"); foreach ($g in $giu) { $Items.Add($g) }; continue }
      Show-Trang $t (L "busy_scan"); Ve "pc-$($s + 1)-$t"; [void](Soi "$s $t")
      if ($t -eq "start") { Read-Chinh }
    }
  }
  $W.Width = $W.MinWidth; $W.Height = $W.MinHeight   # cửa sổ nhỏ nhất: chỗ dễ vỡ bố cục nhất
  foreach ($n in $NgonNgu) {
    Set-Ngu $n[0]; Set-Khung
    foreach ($s in 0..4) { $Cfg.giaoDien = $s; Read-Chinh; foreach ($t in "home", "list", "settings", "about", "undo", "skin", "consent", "tweak", "ram") { Show-Trang $t; if ($s -eq 0 -or $t -eq "home") { Ve "nn-$($n[0])-$($s + 1)-$t" } else { $W.Dispatcher.Invoke([action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle) }; $c = Soi "$($n[0]) $s $t"; if ($s -eq 0 -and $t -eq "home") { Write-Host "$($n[0]): $($c.Count) cau" } } }
  }
  if ($LoiVe.Count) { $LoiVe | Select-Object -Unique | ForEach-Object { Write-Host "LECH $_" }; throw "$($LoiVe.Count) loi bo cuc" }
  $W.Width = 1080; $W.Height = 740
  # Bấm thật: Cài đặt > Ngôn ngữ > chọn, rồi theo Windows, rồi mở lại từ tệp đã lưu
  function Bam([string]$n) { $e = El $n; if (-not $e) { throw "Khong thay nut $n" }; $e.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
  $may = (Get-UICulture).TwoLetterISOLanguageName
  foreach ($m in "de", "ar", "") {
    Show-Trang "settings"; Bam "bNgu"; Bam "bNgu_$m"
    $mong = if ($m) { $m } else { $may }
    $luu = (Get-Content $CfgFile -Raw -Encoding UTF8 | ConvertFrom-Json).ngonNgu
    if ($MaNgu -ne $mong -or $env:NT_LANG -ne $mong -or $luu -ne $m -or $script:Trang -ne "home" -or $Items.Count) { throw "Doi ngon ngu khong dung: '$m' -> $MaNgu, luu '$luu', trang $($script:Trang)" }
    if (($W.FlowDirection -eq "RightToLeft") -ne ($m -eq "ar")) { throw "Sai huong chu: $m" }
    Write-Host "Bam doi ngon ngu '$mong': dat"
  }
  # Bấm thật cả luồng Công cụ: chọn, xác nhận, chạy nền, đọc kết quả, trả lại
  $script:DaBao = ""
  function Bao([string]$m) { $script:DaBao = $m }
  function Hoi([string]$m) { $script:DaBao = $m; $true }
  function Cho-Viec { if (-not $script:Job) { throw "Khong co viec nen" }; if ($script:Trang -ne "busy") { throw "Khong hien tien trinh" }; if (-not $script:Job.p.WaitForExit(120000)) { throw "Viec nen qua lau" }; $j = $script:Job; $script:Job = $null; & $j.xong }
  Set-Ngu "vi"; Set-Khung
  function Bam-Menu([string]$n) { [Windows.LogicalTreeHelper]::FindLogicalNode($Menu.Child, "m_$n").RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
  Show-Trang "home"; Bam "bTangToc"
  if ((El "bApDung").IsEnabled) { throw "Chua doi gi ma nut Ap dung van sang" }
  Bam "bLoc_g_look"
  $an = $Chinh | Where-Object { $_.Id -eq "c_hid" }
  if ($an.Goc) { throw "Tep an da hien san, khong thu duoc" }
  $an.Chon = $true
  if ((El "tong").Text -ne (L "tw_sum" 1)) { throw "Dem sai: $((El "tong").Text)" }
  if (-not (El "bApDung").IsEnabled) { throw "Nut Ap dung khong sang" }
  $v = [Windows.Data.CollectionViewSource]::GetDefaultView($Chinh); if (@($v).Count -ge $Chinh.Count -or -not @($v).Count) { throw "Loc nhom khong chay" }
  Bam "bLoc_all"; if (@($v).Count -ne $Chinh.Count) { throw "Bo loc khong chay" }
  function Hoi([string]$m) { $script:DaBao = $m; $false }
  Bam-Menu "home"; if ($script:Trang -ne "tweak" -or $script:DaBao -ne (L "leave_ask" 1)) { throw "Khong hoi truoc khi bo thay doi" }
  function Hoi([string]$m) { $script:DaBao = $m; $true }
  Bam "bApDung"; Cho-Viec
  if ($script:Trang -ne "tweak" -or $script:DaBao -notlike "$(L "r_ok" 1)*" -or -not ($Chinh | Where-Object { $_.Id -eq "c_hid" }).Goc) { throw "Ap dung khong dung: $script:DaBao" }
  Show-Trang "undo"; Bam "bTraHet"; Cho-Viec
  Read-Chinh
  if ($script:DaBao -notlike "$(L "r_ok" 1)*" -or ($Chinh | Where-Object { $_.Id -eq "c_hid" }).Goc) { throw "Tra lai khong dung: $script:DaBao" }
  Bam-Menu "start"; if ($script:Trang -ne "start") { throw "Khong mo trang khoi dong" }
  if ((El "bApDung").IsEnabled) { throw "Trang khoi dong: nut Ap dung sai" }
  Bam-Menu "ram"; if ([Windows.LogicalTreeHelper]::FindLogicalNode($Menu.Child, "m_home").IsEnabled) { throw "Menu phai khoa khi dang chay" }
  Set-Buoc "3/6 thu"; if ((El "tienDo").Value -ne 50) { throw "Thanh tien trinh sai" }
  Cho-Viec
  if ($script:Trang -ne "ram" -or -not @($script:Ram.app).Count -or -not (El "ic0").Source) { throw "Trang RAM khong dung" }
  foreach ($m in $MucMenu) { if ($m[0] -ne "ram") { Bam-Menu $m[0]; if ($script:Trang -ne $m[0] -or [Windows.LogicalTreeHelper]::FindLogicalNode($Menu.Child, "m_$($m[0])").Tag -ne "1") { throw "Menu sai: $($m[0])" } } }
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
      if ($b) { $x = Get-Content $ProgFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue; if ($x -and $x.Trim()) { Set-Buoc $x.Trim() } }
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
