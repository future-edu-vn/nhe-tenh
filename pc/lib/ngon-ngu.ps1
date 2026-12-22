# Đa ngôn ngữ. Mỗi ngôn ngữ là một tệp nn-<mã>.txt cạnh tệp này, mỗi dòng "khóa=nội dung".
# Để phẳng trong lib vì mo.ps1 chỉ chép tệp trong lib, không chép thư mục con.
$NgonNgu = @(@("vi", "Tiếng Việt"), @("en", "English"), @("zh", "简体中文"), @("es", "Español"), @("hi", "हिन्दी"), @("ar", "العربية"), @("pt", "Português"), @("fr", "Français"), @("ru", "Русский"), @("id", "Bahasa Indonesia"), @("ja", "日本語"), @("ko", "한국어"), @("de", "Deutsch"))
$NguDir = $PSScriptRoot
$Cau = @{}
$script:MaNgu = "en"
# $ma rỗng = theo Windows; ngôn ngữ chưa có thì dùng tiếng Anh
function Set-Ngu([string]$ma) {
  if (-not $ma) { $ma = (Get-UICulture).TwoLetterISOLanguageName }
  if (@($NgonNgu | Where-Object { $_[0] -eq $ma }).Count -eq 0) { $ma = "en" }
  $script:MaNgu = $ma
  $env:NT_LANG = $ma   # bước quét, dọn, bật lại chạy ở tiến trình riêng
  $Cau.Clear()
  foreach ($d in [IO.File]::ReadAllLines((Join-Path $NguDir "nn-$ma.txt"), [Text.Encoding]::UTF8)) {
    $i = $d.IndexOf("=")
    if ($i -gt 0) { $Cau[$d.Substring(0, $i)] = $d.Substring($i + 1).Replace("\n", "`n") }
  }
}
function Ten-Ngu([string]$ma) { foreach ($n in $NgonNgu) { if ($n[0] -eq $ma) { return $n[1] } } }
# L "khóa" giá-trị-0 giá-trị-1
function L([string]$khoa) {
  $c = [string]$Cau[$khoa]
  if (-not $c) { return $khoa }
  for ($i = 0; $i -lt $args.Count; $i++) { $c = $c.Replace("{$i}", [string]$args[$i]) }
  $c
}
# Tên hai mục hệ thống được dịch lúc hiện, vì nhật ký có thể ghi bằng ngôn ngữ khác
function Ten-Muc($r) { switch ([string]$r.Loai) { "TAT_HIBERNATE" { L "h_name" } "TAT_EDGE_NEN" { L "e_name" } default { [string]$r.Muc } } }
