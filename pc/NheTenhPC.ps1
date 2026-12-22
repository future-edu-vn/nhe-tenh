# Nhẹ Tênh PC - giao diện. Mở bằng "Nhe Tenh PC.bat". Tệp phải lưu UTF-8 có BOM.
param([switch]$SelfTest, [string]$OutDir = "")
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$Root = $PSScriptRoot
$Lib = Join-Path $Root "lib"
$Data = Join-Path $Root "du-lieu"
$LoiDir = Join-Path $Data "loi"
New-Item -ItemType Directory -Force -Path $Data, $LoiDir | Out-Null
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
  public string DungLuong { get; set; }
  public double MB { get; set; }
}
"@

# ---------- Cài đặt ----------
$Cfg = @{ giaoDien = -1; guiLoi = $null; tuCapNhat = $true }
if (Test-Path $CfgFile) {
  try { $j = Get-Content $CfgFile -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($k in @("giaoDien", "guiLoi", "tuCapNhat")) { if ($null -ne $j.$k) { $Cfg[$k] = $j.$k } } } catch {}
}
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
  @{ ten = "Phiếu khám";  mota = "Kết luận tình trạng máy, rồi kê việc cần làm"; font = "Segoe UI"; nen = "#EAF1F0"; the = "#FFFFFF"; chu = "#12302E"; phu = "#4A6664"; chinh = "#0B5D57"; trenChinh = "#FFFFFF"; nhat = "#DDEBE9"; bao = "#A23B12"; tot = "#0B5D57"; bo = 14; co = 1.0; vien = 0 },
  @{ ten = "Chữ to";      mota = "Chữ và nút rất lớn, ít lựa chọn, dễ bấm"; font = "Segoe UI"; nen = "#FFFFFF"; the = "#FFFFFF"; chu = "#000000"; phu = "#333333"; chinh = "#0A3FC4"; trenChinh = "#FFFFFF"; nhat = "#FFE66B"; bao = "#A81B1B"; tot = "#0B5D1E"; bo = 18; co = 1.25; vien = 2 },
  @{ ten = "Đồng hồ xe";  mota = "Nền tối, đồng hồ báo RAM như bảng táp-lô"; font = "Bahnschrift, Segoe UI"; nen = "#14181D"; the = "#1D232A"; chu = "#F1F4F7"; phu = "#C3CCD5"; chinh = "#FFB000"; trenChinh = "#14181D"; nhat = "#2C353F"; bao = "#FFB000"; tot = "#7CD992"; bo = 12; co = 1.0; vien = 0 },
  @{ ten = "Trò chuyện";  mota = "Ứng dụng hỏi, bạn bấm câu trả lời"; font = "Segoe UI"; nen = "#F4EEF7"; the = "#FFFFFF"; chu = "#2B1733"; phu = "#65506E"; chinh = "#7A2E8E"; trenChinh = "#FFFFFF"; nhat = "#EBDDF0"; bao = "#B3340A"; tot = "#1E6B3A"; bo = 22; co = 1.08; vien = 0 },
  @{ ten = "Khối màu";    mota = "Mảng màu lớn, vui mắt"; font = "Segoe UI"; nen = "#FFFFFF"; the = "#F1F5F9"; chu = "#17324D"; phu = "#48617A"; chinh = "#17324D"; trenChinh = "#FFFFFF"; nhat = "#A9D3FF"; bao = "#B3261E"; tot = "#0E6B47"; bo = 24; co = 1.05; vien = 0 }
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
  if ($SoLieu.diaPt -ge 90) { "Ổ C sắp đầy, nên dọn ngay" }
  elseif ($SoLieu.ram -ge 80) { "Máy đang nặng, RAM gần đầy" }
  elseif ($SoLieu.diaPt -ge 75) { "Máy ổn, ổ C nên dọn bớt" }
  else { "Máy đang ổn" }
}
function TenNutQuet { if ($Items.Count) { "Xem $($Items.Count) mục đã quét" } else { "Quét máy" } }

# ---------- Trang chủ theo từng giao diện ----------
function Home-Xaml {
  $k = Skin
  $quet = TenNutQuet
  $mauRam = if ($SoLieu.ram -ge 80) { $k.bao } else { $k.tot }
  $mauDia = if ($SoLieu.diaPt -ge 85) { $k.bao } else { $k.tot }
  $moi = if ($script:BanMoi) { The ((Txt "Có bản mới $($script:BanMoi)" 16 -Dam) + (Nut "bCapNhat" "Cập nhật và mở lại")) $k.nhat } else { "" }
  $body = switch ([math]::Max(0, [int]$Cfg.giaoDien)) {
    1 {
      (Txt (KetLuan) 36 -Dam -le "0,10,0,6") + (Txt "RAM đang dùng $($SoLieu.ram)%. Ổ C còn trống $($SoLieu.trong) GB." 19 -le "0,0,0,18") +
      (Nut "bQuet" $quet "chinh" 96 26) + (Nut "bHoanTac" "Bật lại như cũ" "vien" 66 19 "0,14,0,0") + (Nut "bCaiDat" "Cài đặt" "vien" 66 19 "0,14,0,0")
    }
    2 {
      $goc = 270 * $SoLieu.ram / 100; $rad = ($goc + 135) * [math]::PI / 180
      $x = [math]::Round(150 + 120 * [math]::Cos($rad), 1).ToString([Globalization.CultureInfo]::InvariantCulture); $y = [math]::Round(150 + 120 * [math]::Sin($rad), 1).ToString([Globalization.CultureInfo]::InvariantCulture)
      $lon = if ($goc -gt 180) { 1 } else { 0 }
      "<Grid><Grid.ColumnDefinitions><ColumnDefinition Width=""340""/><ColumnDefinition/></Grid.ColumnDefinitions>
      <Grid Width=""300"" Height=""262"" HorizontalAlignment=""Left"">
        <Path Stroke=""$($k.nhat)"" StrokeThickness=""18"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Data=""M65.1,234.9 A120,120 0 1 1 234.9,234.9""/>
        <Path Stroke=""$($k.chinh)"" StrokeThickness=""18"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Data=""M65.1,234.9 A120,120 0 $lon 1 $x,$y""/>
        <StackPanel VerticalAlignment=""Center"">$(Txt "RAM đang dùng" 15 $k.phu -can Center)$(Txt "$($SoLieu.ram)%" 58 -Dam -can Center)</StackPanel></Grid>
      <StackPanel Grid.Column=""1"" VerticalAlignment=""Center"">$(Txt (KetLuan) 25 -Dam)$(Txt "$($SoLieu.trong) GB còn trống ở ổ C" 17 $k.phu -le "0,8,0,4")$(Txt $SoLieu.may 15 $k.phu -le "0,0,0,8")$(Nut "bQuet" $quet "chinh" 60 19)$(Nut "bHoanTac" "Hoàn tác")$(Nut "bCaiDat" "Cài đặt")</StackPanel></Grid>"
    }
    3 {
      $bb = { param($t) "<Border Background=""$($k.the)"" CornerRadius=""18"" Padding=""18,13"" Margin=""0,0,0,10"" HorizontalAlignment=""Left"" MaxWidth=""620"">$(Txt $t 17)</Border>" }
      (& $bb "Chào bạn! Mình vừa xem qua máy tính này.") + (& $bb "RAM đang dùng $($SoLieu.ram)%, ổ C còn trống $($SoLieu.trong) GB. $(KetLuan).") +
      (& $bb $(if ($Items.Count) { "Mình tìm được $($Items.Count) mục, bạn xem thử nhé?" } else { "Mình quét thử nhé? Quét chỉ xem, không thay đổi gì." })) +
      "<StackPanel MaxWidth=""520"" HorizontalAlignment=""Left"" Width=""520"" Margin=""0,14,0,0"">" + (Nut "bQuet" $(if ($Items.Count) { "Ừ, cho mình xem" } else { "Ừ, quét đi" }) "chinh" 58 18) + (Nut "bHoanTac" "Bật lại thứ đã tắt") + (Nut "bCaiDat" "Cài đặt") + "</StackPanel>"
    }
    4 {
      $khoi = { param($l, $v, $c, $col) "<Border Grid.Column=""$col"" Background=""$c"" CornerRadius=""24"" Padding=""22,18"" Margin=""0,0,14,14""><StackPanel>$(Txt $l 15 -Dam)$(Txt $v 40 -Dam)</StackPanel></Border>" }
      (The ((Txt (KetLuan) 32 -Dam) + (Txt "Quét chỉ xem, không thay đổi gì. Bạn tick rồi mới dọn." 16 -le "0,4,0,6") + (Nut "bQuet" $quet "chinh" 60 19)) "#FF7A59" "0,0,14,14") +
      "<Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>" + (& $khoi "RAM đang dùng" "$($SoLieu.ram)%" "#FFD166" 0) + (& $khoi "Ổ C còn trống" "$($SoLieu.trong) GB" "#9BE3C4" 1) + "</Grid>" +
      "<StackPanel Margin=""0,0,14,0"">" + (Nut "bHoanTac" "Bật lại thứ đã tắt") + (Nut "bCaiDat" "Cài đặt" "vien") + "</StackPanel>"
    }
    default {
      $dong = { param($l, $v, $m) "<DockPanel Margin=""0,8""><TextBlock DockPanel.Dock=""Right"" Text=""$(X $v)"" FontSize=""16"" FontWeight=""Bold"" Foreground=""$m""/>$(Txt $l 16)</DockPanel><Border Height=""1"" Background=""$($k.nhat)""/>" }
      (The ((Txt "Kết quả khám · $($SoLieu.may)" 14 $k.phu) + (Txt (KetLuan) 30 -Dam -le "0,2,0,8") + (& $dong "Bộ nhớ RAM ($($SoLieu.ramGB))" "Đang dùng $($SoLieu.ram)%" $mauRam) + (& $dong "Ổ C" "Còn trống $($SoLieu.trong) GB" $mauDia))) +
      (The ((Txt "Đơn đề xuất" 18 -Dam) + (Txt $(if ($Items.Count) { "Đã tìm thấy $($Items.Count) mục, chờ bạn duyệt." } else { "Quét tệp rác, ứng dụng ít dùng và thứ tự khởi động. Quét chỉ xem, không thay đổi gì." }) 15 $k.phu -le "0,4,0,4") + (Nut "bQuet" $quet "chinh" 58 18))) +
      "<StackPanel Orientation=""Horizontal"">" + (Nut "bHoanTac" "Hoàn tác" -le "0,0,10,0") + (Nut "bCaiDat" "Cài đặt" -le "0") + "</StackPanel>"
    }
  }
  "<StackPanel>$moi$body<Button Name=""bGioiThieu"" Background=""Transparent"" BorderThickness=""0"" Cursor=""Hand"" HorizontalAlignment=""Center"" Margin=""0,16,0,0"" Padding=""12,8"" Foreground=""$($k.phu)"" FontSize=""$(Co 14)"" Content=""Nhẹ Tênh · Nhà phát triển: Đặng Ngọc Sơn · Giới thiệu""/></StackPanel>"
}

function List-Xaml {
  $k = Skin
  "<Grid><Grid.RowDefinitions><RowDefinition Height=""Auto""/><RowDefinition/><RowDefinition Height=""Auto""/></Grid.RowDefinitions>
  <StackPanel>$(Txt "Chọn mục muốn dọn" 26 -Dam)$(Txt "Tệp rác an toàn đã tick sẵn. Ứng dụng và mục khởi động do bạn quyết định." 15 $k.phu -le "0,2,0,12")</StackPanel>
  <ListBox Name=""lst"" Grid.Row=""1"" Background=""Transparent"" BorderThickness=""0"" HorizontalContentAlignment=""Stretch"" ScrollViewer.HorizontalScrollBarVisibility=""Disabled"" VirtualizingPanel.IsVirtualizingWhenGrouping=""True"">
    <ListBox.GroupStyle><GroupStyle><GroupStyle.HeaderTemplate><DataTemplate><TextBlock Text=""{Binding Name}"" FontSize=""$(Co 17)"" FontWeight=""Bold"" Foreground=""$(if ($k.nen -eq '#14181D') { $k.chinh } else { $k.chu })"" Margin=""4,14,0,4""/></DataTemplate></GroupStyle.HeaderTemplate></GroupStyle></ListBox.GroupStyle>
    <ListBox.ItemContainerStyle><Style TargetType=""ListBoxItem""><Setter Property=""Focusable"" Value=""False""/><Setter Property=""Template""><Setter.Value><ControlTemplate TargetType=""ListBoxItem""><ContentPresenter/></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle>
    <ListBox.ItemTemplate><DataTemplate><Border Background=""$($k.the)"" CornerRadius=""10"" Padding=""14,9"" Margin=""0,3,10,3""><CheckBox IsChecked=""{Binding Chon, Mode=TwoWay}"" HorizontalContentAlignment=""Stretch"" VerticalContentAlignment=""Center"">
      <DockPanel Margin=""8,0,0,0""><TextBlock DockPanel.Dock=""Right"" Text=""{Binding DungLuong}"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center"" Margin=""12,0,0,0""/>
      <StackPanel><TextBlock Text=""{Binding Ten}"" FontSize=""$(Co 15)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" TextWrapping=""Wrap""/><TextBlock Text=""{Binding MoTa}"" FontSize=""$(Co 13)"" Foreground=""$($k.phu)"" TextWrapping=""Wrap""/></StackPanel></DockPanel></CheckBox></Border></DataTemplate></ListBox.ItemTemplate>
  </ListBox>
  <DockPanel Grid.Row=""2"" Margin=""0,12,0,0""><StackPanel DockPanel.Dock=""Right"" Orientation=""Horizontal"">$(Nut "bQuetLai" "Quét lại" -le "0,0,10,0")$(Nut "bDon" "Dọn các mục đã tick" "chinh" 50 16 "0")</StackPanel><TextBlock Name=""tong"" FontSize=""$(Co 16)"" FontWeight=""Bold"" Foreground=""$($k.chu)"" VerticalAlignment=""Center""/></DockPanel></Grid>"
}
function Busy-Xaml([string]$t) {
  $k = Skin
  "<StackPanel VerticalAlignment=""Center"" MaxWidth=""560"">$(Txt $t 28 -Dam -can Center)<TextBlock Name=""buoc"" FontSize=""$(Co 17)"" Foreground=""$($k.phu)"" TextAlignment=""Center"" TextWrapping=""Wrap"" Margin=""0,12,0,18"" Text=""Đang bắt đầu...""/><ProgressBar IsIndeterminate=""True"" Height=""10"" Foreground=""$($k.chinh)"" Background=""$($k.nhat)"" BorderThickness=""0""/></StackPanel>"
}
function Skin-Xaml {
  $o = "<StackPanel>" + (Txt "Chọn giao diện bạn thích" 28 -Dam) + (Txt "Đổi lại lúc nào cũng được trong Cài đặt." 15 (Skin).phu -le "0,2,0,12")
  for ($i = 0; $i -lt 5; $i++) {
    $k = $Skins[$i]; $dang = if ($i -eq $Cfg.giaoDien) { " (đang dùng)" } else { "" }
    $o += "<Border Background=""$($k.nen)"" CornerRadius=""16"" BorderBrush=""$($k.phu)"" BorderThickness=""2"" Padding=""20,14"" Margin=""0,0,0,10""><DockPanel><Button Name=""bSkin$i"" DockPanel.Dock=""Right"" Style=""{DynamicResource Nut}"" Tag=""$($k.bo)"" Background=""$($k.chinh)"" BorderBrush=""$($k.chinh)"" Foreground=""$($k.trenChinh)"" FontSize=""15"" MinHeight=""46"" Content=""Chọn giao diện này""/><StackPanel VerticalAlignment=""Center""><TextBlock Text=""$(X ($k.ten + $dang))"" FontFamily=""$($k.font)"" FontSize=""$([math]::Round(19 * $k.co))"" FontWeight=""Bold"" Foreground=""$($k.chu)""/><TextBlock Text=""$(X $k.mota)"" FontFamily=""$($k.font)"" FontSize=""$([math]::Round(14 * $k.co))"" Foreground=""$($k.phu)"" TextWrapping=""Wrap""/></StackPanel></DockPanel></Border>"
  }
  $o + "</StackPanel>"
}
function Consent-Xaml {
  "<StackPanel MaxWidth=""620"" VerticalAlignment=""Center"">" + (Txt "Tự động gửi báo lỗi?" 28 -Dam) + (Txt "Khi ứng dụng gặp lỗi, thông tin lỗi được gửi về nhóm phát triển để sửa." 16 (Skin).phu -le "0,4,0,14") +
  (The ((Txt "Có gửi: nội dung lỗi, phiên bản Windows và phiên bản ứng dụng." 16) + (Txt "Không gửi: tên máy, tên người dùng, danh sách ứng dụng, tệp của bạn." 16 -le "0,8,0,0"))) +
  (Nut "bDongY" "Đồng ý, gửi tự động" "chinh" 56 17) + (Nut "bTuChoi" "Không gửi") + "</StackPanel>"
}
function Settings-Xaml {
  $cn = if ($Cfg.tuCapNhat) { "Tắt" } else { "Bật" }; $gl = if ($Cfg.guiLoi) { "Tắt" } else { "Bật" }
  "<StackPanel>" + (Txt "Cài đặt" 28 -Dam -le "0,0,0,12") +
  (The ((Txt "Giao diện: $((Skin).ten)" 17 -Dam) + (Nut "bDoiGiaoDien" "Đổi giao diện"))) +
  (The ((Txt "Phiên bản $Version" 17 -Dam) + (Nut "bTuCapNhat" "$cn tự cập nhật") + (Nut "bGuiLoi" "$gl tự gửi báo lỗi") + (Nut "bGioiThieu" "Giới thiệu và nhà phát triển"))) + "</StackPanel>"
}
function About-Xaml {
  $k = Skin
  $d = { param($t) Txt $t 15 $k.phu -le "0,5,0,0" }
  "<StackPanel>" +
  (The ("<StackPanel Orientation=""Horizontal""><Image Name=""logo"" Width=""72"" Height=""72"" Margin=""0,0,18,0""/><StackPanel VerticalAlignment=""Center"">" + (Txt "Nhẹ Tênh PC" 26 -Dam) + (Txt "Phiên bản $Version" 15 $k.phu) + "</StackPanel></StackPanel>")) +
  (The ((Txt "Nhà phát triển" 18 -Dam) + (& $d "Đặng Ngọc Sơn, nhà phát triển cá nhân tại Việt Nam. Logo là ba ngọn núi của chữ Sơn (山).") + (& $d "Đây là dự án cá nhân, không thuộc Microsoft hay công ty nào. Miễn phí, không quảng cáo, không bán dữ liệu.") + (& $d "Email: sondn3105@gmail.com") + (Nut "bEmail" "Gửi email góp ý") + (Nut "bTrang" "Trang chính thức") + (Nut "bGopY" "Báo lỗi trên GitHub"))) +
  (The ((Txt "Nguồn tải chính thức" 18 -Dam) + (& $d "github.com/future-edu-vn/nhe-tenh") + (& $d "Bản lấy từ nơi khác có thể đã bị sửa hoặc chèn quảng cáo. Bản cập nhật chỉ được cài khi đúng chữ ký của nhà phát triển."))) +
  (The ((Txt "Vì sao cần quyền Quản trị?" 18 -Dam) + (& $d "Để dọn thư mục tạm của Windows, gỡ ứng dụng và tắt mục tự khởi động mà bạn đã tick. Quét chỉ xem, kết quả quét chỉ nằm trong máy.") + (& $d "Ứng dụng chỉ dùng mạng để kiểm tra bản mới trên GitHub và gửi báo lỗi nếu bạn đồng ý."))) + "</StackPanel>"
}
function Undo-List {
  $o = @()
  foreach ($f in (Get-ChildItem (Join-Path $Root "sao-luu") -Filter "da-lam-*.csv" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)) {
    $r = @(Import-Csv $f.FullName -Encoding UTF8 | Where-Object { $_.HoanTac -eq "CHO" })
    if ($r.Count) { $o += [pscustomobject]@{ File = $f.FullName; Ngay = $f.LastWriteTime; Muc = @($r | ForEach-Object { $_.Muc }) } }
  }
  , $o
}
function Undo-Xaml {
  $script:Undo = Undo-List
  $o = "<StackPanel>" + (Txt "Bật lại thứ đã tắt" 28 -Dam) + (Txt "Áp dụng cho mục tự khởi động, tác vụ và cài đặt hệ thống. Tệp rác đã xóa và ứng dụng đã gỡ thì không khôi phục được." 15 (Skin).phu -le "0,2,0,12")
  if (-not $script:Undo.Count) { $o += The (Txt "Chưa có gì để bật lại." 16) }
  for ($i = 0; $i -lt [math]::Min(20, $script:Undo.Count); $i++) { $u = $script:Undo[$i]; $o += The ((Txt ("Lần dọn " + $u.Ngay.ToString("dd/MM/yyyy HH:mm")) 17 -Dam) + (Txt ($u.Muc -join ", ") 14 (Skin).phu) + (Nut "bUndo$i" "Bật lại $($u.Muc.Count) mục")) }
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
  <DockPanel Name="nen"><DockPanel DockPanel.Dock="Top" Margin="28,18,28,6"><Button Name="bVe" DockPanel.Dock="Right" Style="{StaticResource Nut}" Content="Về trang chủ" FontSize="15"/><Image Name="logoTren" Width="38" Height="38" Margin="0,0,12,0"/><TextBlock Name="tieuDe" Text="Nhẹ Tênh PC" FontSize="22" FontWeight="Bold" VerticalAlignment="Center"/></DockPanel><Border Name="khung" Padding="28,8,28,22"/></DockPanel>
</Window>
"@
  [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
}
$W = New-Window
$Nen = $W.FindName("nen"); $Khung = $W.FindName("khung"); $BVe = $W.FindName("bVe"); $TieuDe = $W.FindName("tieuDe")
$script:Trang = ""
$Logo = $null
try { $Logo = [Windows.Media.Imaging.BitmapFrame]::Create([Uri](Join-Path $Root "icon.png"), "None", "OnLoad"); $W.Icon = $Logo; $W.FindName("logoTren").Source = $Logo } catch { Write-Loi "logo" $_ }
$script:Job = $null

function El([string]$n) { [Windows.LogicalTreeHelper]::FindLogicalNode($Khung.Child, $n) }
function On([string]$n, [scriptblock]$act) {
  $e = El $n
  if ($e) { $e.Add_Click({ try { & $act } catch { Write-Loi "nut-$n" $_; [void][Windows.MessageBox]::Show("Có lỗi: $($_.Exception.Message)", "Nhẹ Tênh PC") } }.GetNewClosure()) }
}
function Show-Trang([string]$t, [string]$chu = "") {
  $script:Trang = $t
  $k = Skin; $bc = New-Object Windows.Media.BrushConverter
  $Nen.Background = $bc.ConvertFromString($k.nen); $W.Background = $Nen.Background
  $W.FontFamily = New-Object Windows.Media.FontFamily $k.font
  $TieuDe.Foreground = $bc.ConvertFromString($k.chu)
  $BVe.Background = $bc.ConvertFromString($k.nhat); $BVe.BorderBrush = $BVe.Background; $BVe.Foreground = $bc.ConvertFromString($k.chu)
  $BVe.Visibility = if ($t -in "home", "busy" -or $Cfg.giaoDien -lt 0 -or $null -eq $Cfg.guiLoi) { "Collapsed" } else { "Visible" }
  $xaml = switch ($t) { "home" { Home-Xaml } "list" { List-Xaml } "busy" { Busy-Xaml $chu } "skin" { Skin-Xaml } "consent" { Consent-Xaml } "settings" { Settings-Xaml } "undo" { Undo-Xaml } "about" { About-Xaml } }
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
    "skin" { for ($i = 0; $i -lt 5; $i++) { $n = $i; On "bSkin$i" { $Cfg.giaoDien = $n; Save-Cfg; Show-Dau }.GetNewClosure() } }
    "consent" { On "bDongY" { $Cfg.guiLoi = $true; Save-Cfg; Show-Dau }; On "bTuChoi" { $Cfg.guiLoi = $false; Save-Cfg; Get-ChildItem $LoiDir -Filter *.json | Remove-Item; Show-Dau } }
    "settings" {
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
    "undo" { for ($i = 0; $i -lt $script:Undo.Count; $i++) { $f = $script:Undo[$i].File; On "bUndo$i" { Start-Viec "Đang bật lại" "hoan-tac.ps1" "-File `"$f`"" { Show-Trang "undo" } }.GetNewClosure() } }
  }
}
function Show-Dau { if ($Cfg.giaoDien -lt 0) { Show-Trang "skin" } elseif ($null -eq $Cfg.guiLoi) { Show-Trang "consent" } else { Show-Trang "home" } }
function Update-Tong {
  $e = El "tong"; if (-not $e) { return }
  $c = @($Items | Where-Object { $_.Chon }); $mb = ($c | Measure-Object MB -Sum).Sum
  $e.Text = "Đã tick $($c.Count) mục, khoảng $(if ($mb -ge 1024) { '{0:N1} GB' -f ($mb / 1024) } else { '{0:N0} MB' -f $mb })"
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
  $nhom = @{ "RAC AN TOAN" = "Tệp rác an toàn"; "CAN XEM" = "Dữ liệu cần cân nhắc"; "KHOI DONG" = "Tự khởi động cùng Windows"; "TAC VU DINH KY" = "Tác vụ chạy định kỳ"; "HE THONG" = "Hệ thống"; "UNG DUNG" = "Ứng dụng đã cài (gỡ)"; "UNG DUNG (Store)" = "Ứng dụng Store (gỡ)" }
  $thuTu = "RAC AN TOAN", "KHOI DONG", "CAN XEM", "HE THONG", "TAC VU DINH KY", "UNG DUNG", "UNG DUNG (Store)"
  foreach ($r in (Import-Csv $script:CsvFile -Encoding UTF8 | Sort-Object { $thuTu.IndexOf([string]$_.Nhom) }, { - [double]("0" + $_.MB) })) {
    $i = New-Object NtItem
    $i.Id = $r.Id; $i.Ten = $r.Muc; $i.MoTa = $r.GhiChu; $i.Chon = ($r.Duyet -eq "X")
    $i.Nhom = if ($nhom[$r.Nhom]) { $nhom[$r.Nhom] } else { $r.Nhom }
    $ram = $r.Loai -like "TAT_KHOI_DONG*"
    if (-not $ram) { $i.MB = [double]("0" + $r.MB) }
    $i.DungLuong = if ($r.MB -and -not $ram) { "{0:N0} MB" -f [double]$r.MB } else { "" }
    $i.add_PropertyChanged({ Update-Tong })
    $Items.Add($i)
  }
}
function Start-Quet { Start-Viec "Đang quét máy" "quet.ps1" "" { Import-Quet; if ($Items.Count) { Show-Trang "list" } else { [void][Windows.MessageBox]::Show("Không quét được. Hãy mở lại ứng dụng bằng quyền Quản trị.", "Nhẹ Tênh PC"); Show-Trang "home" } } }
function Start-Don {
  $chon = @($Items | Where-Object { $_.Chon })
  if (-not $chon.Count) { [void][Windows.MessageBox]::Show("Bạn chưa tick mục nào.", "Nhẹ Tênh PC"); return }
  $go = @($chon | Where-Object { $_.Nhom -like "*(gỡ)" })
  $m = "Dọn $($chon.Count) mục đã tick?`n`nTệp đã xóa không khôi phục được."
  if ($go.Count) { $m += "`n`nSẽ GỠ $($go.Count) ứng dụng: " + (($go | Select-Object -First 8 | ForEach-Object { $_.Ten }) -join ", ") }
  if ([Windows.MessageBox]::Show($m, "Nhẹ Tênh PC", "YesNo", "Warning") -ne "Yes") { return }
  $ids = @{}; foreach ($c in $chon) { $ids[$c.Id] = 1 }
  $rows = @(Import-Csv $script:CsvFile -Encoding UTF8)
  foreach ($r in $rows) { $r.Duyet = if ($ids[$r.Id]) { "X" } else { "" } }
  $rows | Export-Csv $script:CsvFile -NoTypeInformation -Encoding UTF8
  $truoc = $SoLieu.trong
  Start-Viec "Đang dọn" "don.ps1" "-File `"$($script:CsvFile)`"" {
    Read-SoLieu
    $f = Get-ChildItem (Join-Path $Root "sao-luu") -Filter "da-lam-*.csv" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $loi = @(if ($f) { Import-Csv $f.FullName -Encoding UTF8 | Where-Object { $_.KetQua -match "CHUA|TU CHOI|BO QUA" } })
    $m = "Đã dọn xong. Ổ C: $truoc GB → $($SoLieu.trong) GB còn trống."
    if ($loi.Count) { $m += "`n`n$($loi.Count) mục chưa làm được: " + (($loi | ForEach-Object { $_.Muc }) -join ", ") }
    [void][Windows.MessageBox]::Show($m + "`n`nNên khởi động lại máy để có tác dụng đầy đủ.", "Nhẹ Tênh PC")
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
  foreach ($n in 1..14) { $i = New-Object NtItem; $i.Id = "$n"; $i.Ten = "Mục thử $n"; $i.MoTa = "Mô tả thử"; $i.MB = 120 * $n; $i.DungLuong = "$(120 * $n) MB"; $i.Nhom = if ($n -lt 7) { "Tệp rác an toàn" } else { "Ứng dụng đã cài (gỡ)" }; $i.Chon = $n -lt 7; $i.add_PropertyChanged({ Update-Tong }); $Items.Add($i) }
  $W.ShowInTaskbar = $false; $W.Show()
  foreach ($s in 0..4) {
    $Cfg.giaoDien = $s
    foreach ($t in "home", "list", "undo", "settings", "about", "skin", "consent", "busy") {
      Show-Trang $t "Đang thử"
      $W.Dispatcher.Invoke([action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle)
      $r = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$Nen.ActualWidth), ([int]$Nen.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
      $r.Render($Nen)
      $e = New-Object Windows.Media.Imaging.PngBitmapEncoder; $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($r))
      $fs = [IO.File]::Create((Join-Path $OutDir "pc-$($s + 1)-$t.png")); $e.Save($fs); $fs.Close()
    }
  }
  $W.Close()
  Write-Host "Tu kiem tra xong: 40 trang"
  exit 0
}

# ---------- Chạy ----------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  [void][Windows.MessageBox]::Show("Hãy mở bằng tệp 'Nhe Tenh PC.bat' và bấm Có khi Windows hỏi quyền.", "Nhẹ Tênh PC"); exit 1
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
$W.Add_Closing({ if ($script:Job) { if ([Windows.MessageBox]::Show("Đang làm dở. Vẫn đóng?", "Nhẹ Tênh PC", "YesNo") -ne "Yes") { $_.Cancel = $true } } })
Show-Dau
[void]$W.ShowDialog()
# Đã tải bản mới và bật tự cập nhật: thay tệp sau khi cửa sổ đóng
if ($Cfg.tuCapNhat -and $script:BanMoi -and -not $script:DangCapNhat) { [void](Start-Mang "ApDung" $PID) }
