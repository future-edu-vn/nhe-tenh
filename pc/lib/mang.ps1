# Cập nhật và báo lỗi. Chạy ở tiến trình riêng để giao diện không bị đứng.
param([ValidateSet("KiemTra", "ApDung", "GuiLoi")][string]$Viec, [int]$ChoPid = 0, [switch]$MoLai)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$Root = Split-Path -Parent $PSScriptRoot
$Data = Join-Path $Root "du-lieu"
New-Item -ItemType Directory -Force -Path $Data, (Join-Path $Data "loi") | Out-Null
$Repo = "future-edu-vn/nhe-tenh"
$StateFile = Join-Path $Data "ban-moi.json"
$Zip = Join-Path $Data "ban-moi.zip"
$cfgFile = Join-Path $Data "cai-dat.json"
$cfg = if (Test-Path $cfgFile) { Get-Content $cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }

if ($Viec -eq "KiemTra") {
  $v = Invoke-RestMethod "https://raw.githubusercontent.com/$Repo/main/version.json" -TimeoutSec 20
  $cur = [version](Get-Content (Join-Path $Root "VERSION") -TotalCount 1).Trim()
  $st = @{ logUrl = [string]$v.logUrl; coBanMoi = $false; phienBan = ""; daTai = $false }
  if ($v.pc.version -and [version]$v.pc.version -gt $cur -and ([string]$v.pc.url).StartsWith("https://github.com/$Repo/releases/download/")) {
    $st.coBanMoi = $true; $st.phienBan = [string]$v.pc.version
    Invoke-WebRequest $v.pc.url -OutFile $Zip -UseBasicParsing -TimeoutSec 120
    if ((Get-FileHash $Zip -Algorithm SHA256).Hash -eq [string]$v.pc.sha256) { $st.daTai = $true } else { Remove-Item $Zip -Force }
  }
  $st | ConvertTo-Json | Out-File $StateFile -Encoding UTF8
}

if ($Viec -eq "ApDung") {
  if ($ChoPid) { try { Wait-Process -Id $ChoPid -Timeout 60 } catch {} }
  if (Test-Path $Zip) {
    $tmp = Join-Path $env:TEMP ("nhetenh-" + [guid]::NewGuid().ToString("N"))
    Expand-Archive $Zip $tmp -Force
    if (Test-Path (Join-Path $tmp "NheTenhPC.ps1")) { Copy-Item (Join-Path $tmp "*") $Root -Recurse -Force }
    Remove-Item $tmp -Recurse -Force
    Remove-Item $Zip, $StateFile -Force
  }
  if ($MoLai) { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -File `"$Root\NheTenhPC.ps1`"" }
}

if ($Viec -eq "GuiLoi") {
  if (-not $cfg -or $cfg.guiLoi -ne $true -or -not (Test-Path $StateFile)) { exit 0 }
  $url = [string](Get-Content $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json).logUrl
  if (-not $url.StartsWith("https://script.google.com/")) { exit 0 }
  foreach ($f in (Get-ChildItem (Join-Path $Data "loi") -Filter *.json | Select-Object -First 10)) {
    $body = [Text.Encoding]::UTF8.GetBytes([IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8))
    Invoke-RestMethod $url -Method Post -Body $body -ContentType "application/json; charset=utf-8" -TimeoutSec 20 | Out-Null
    Remove-Item $f.FullName -Force
  }
}
