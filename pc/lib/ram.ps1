# Đo RAM từng app (chỉ đọc). Số liệu là phần RAM riêng, giống cột Bộ nhớ trong Task Manager.
. (Join-Path $PSScriptRoot "common.ps1")
Step (L "p_ram")
$rieng = @{}
foreach ($p in (Get-CimInstance Win32_PerfFormattedData_PerfProc_Process)) { if ($p.IDProcess) { $rieng[[int]$p.IDProcess] = [double]$p.WorkingSetPrivate } }
$ds = foreach ($g in (Get-Process | Where-Object { $_.Id -gt 4 } | Group-Object ProcessName)) {
  $b = 0.0; foreach ($p in $g.Group) { $b += $(if ($rieng.ContainsKey($p.Id)) { $rieng[$p.Id] } else { [double]$p.WorkingSet64 }) }
  $co = $g.Group | Where-Object { $_.Path } | Select-Object -First 1
  $ten = if ($co -and $co.Description) { [string]$co.Description } else { $g.Name }
  # Phần của Windows: gộp thành một dòng, không cho đóng
  $win = -not $co -or $co.Path -like "$env:SystemRoot\*"
  $cua = @($g.Group | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }).Count
  [pscustomobject]@{ ma = $g.Name; ten = $ten; duong = $(if ($co) { [string]$co.Path } else { "" }); mb = [math]::Round($b / 1MB); win = $win; dong = [bool]($cua -and -not $win -and $g.Name -notin "powershell", "powershell_ise") }
}
$app = @($ds | Where-Object { -not $_.win } | Sort-Object mb -Descending | Select-Object -First 15)
$o = Get-CimInstance Win32_OperatingSystem
$loai = ""
try { $loai = [string](Get-Partition -DriveLetter C -ErrorAction Stop | Get-Disk | ForEach-Object { $so = $_.Number; Get-PhysicalDisk | Where-Object { $_.DeviceId -eq "$so" } } | Select-Object -First 1).MediaType } catch {}
if ($loai -notin "HDD", "SSD") { $loai = "" }   # máy ảo, thẻ nhớ: không rõ loại
$may = @{ cpu = ([string](Get-CimInstance Win32_Processor | Select-Object -First 1).Name).Trim(); ngay = [int][math]::Floor(((Get-Date) - $o.LastBootUpTime).TotalDays); o = $loai }
$kq = @{ app = $app; win = [int]($ds | Where-Object { $_.win } | Measure-Object mb -Sum).Sum; may = $may }
[IO.File]::WriteAllText((Join-Path $Root "du-lieu\ram.json"), ($kq | ConvertTo-Json -Depth 4), [Text.Encoding]::UTF8)
