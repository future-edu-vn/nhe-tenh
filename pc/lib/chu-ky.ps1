# Kiểm tra chữ ký RSA-SHA256 của gói cập nhật bằng chứng thư công khai nhetenh.cer
function Test-ChuKy([string]$tep, [string]$chuKy, [string]$cer = (Join-Path $PSScriptRoot "nhetenh.cer")) {
  try {
    $c = New-Object Security.Cryptography.X509Certificates.X509Certificate2 $cer
    $k = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($c)
    return $k.VerifyData([IO.File]::ReadAllBytes($tep), [Convert]::FromBase64String($chuKy.Trim()), [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
  } catch { return $false }
}
