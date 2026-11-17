# Script tạo chứng chỉ SSL tự ký cho Trạm phát Gateway HTTPS và Secure WebSocket
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
$certDir = Join-Path $projectRoot "assets\certs"

if (-not (Test-Path $certDir)) {
    New-Item -ItemType Directory -Force -Path $certDir | Out-Null
}

$openSslExe = "C:\Program Files\Git\usr\bin\openssl.exe"
if (-not (Test-Path $openSslExe)) {
    $cmd = Get-Command openssl -ErrorAction SilentlyContinue
    if ($null -eq $cmd) {
        Write-Error "Không tìm thấy openssl. Vui lòng cài đặt Git for Windows hoặc OpenSSL."
        exit 1
    }
    $openSslExe = $cmd.Source
}

$keyPath = Join-Path $certDir "gateway_key.pem"
$certPath = Join-Path $certDir "gateway_cert.pem"

& $openSslExe req -x509 -newkey rsa:2048 -nodes `
    -keyout $keyPath `
    -out $certPath `
    -days 3650 `
    -subj "/CN=mr-gateway.local/O=MRSubtitleThesis/C=VN" `
    -addext "subjectAltName=DNS:localhost,DNS:mr-gateway.local,IP:127.0.0.1,IP:192.168.43.1,IP:192.168.49.1,IP:192.168.137.1"

if ($LASTEXITCODE -ne 0) {
    Write-Error "Tạo chứng chỉ SSL thất bại."
    exit 1
}

Write-Output "Đã tạo thành công chứng chỉ tại: $certPath"
Write-Output "Đã tạo thành công khóa riêng tư tại: $keyPath"
