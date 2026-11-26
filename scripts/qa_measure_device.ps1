# Script đo mức pin, nhiệt độ, điện áp và bộ nhớ RAM của ứng dụng qua ADB phục vụ thực nghiệm 30 phút
param(
    [string]$DeviceId = "",
    [string]$PackageName = "vn.edu.thesis.mr_bilingual_subtitle",
    [string]$Label = "snapshot",
    [string]$OutputCsv = ""
)

$ErrorActionPreference = "Stop"

# Kiểm tra định dạng tham số đầu vào theo whitelist để chặn Command Injection
if ([string]::IsNullOrWhiteSpace($PackageName) -or ($PackageName -notmatch "^[a-zA-Z0-9_.]+$")) {
    Write-Error "Tham so PackageName khong hop le: '$PackageName'. Chi cho phep chu, so, dau cham va gach duoi."
    exit 1
}

if (-not [string]::IsNullOrWhiteSpace($DeviceId)) {
    $DeviceId = $DeviceId.Trim()
    if ($DeviceId -notmatch "^[a-zA-Z0-9._:-]+$") {
        Write-Error "Tham so DeviceId khong hop le: '$DeviceId'."
        exit 1
    }
}

# Xác định đường dẫn gốc của dự án và tệp CSV đầu ra mặc định
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptDir
if ([string]::IsNullOrWhiteSpace($OutputCsv)) {
    $OutputCsv = Join-Path $projectRoot "docs\qa_endurance_metrics.csv"
}

if (Test-Path -Path $OutputCsv -PathType Container) {
    Write-Error "Duong dan OutputCsv dang la mot thu muc, khong the ghi tep CSV: $OutputCsv"
    exit 1
}

# Kiểm tra công cụ adb có sẵn trong biến môi trường PATH hay không
$adbCommand = Get-Command adb -ErrorAction SilentlyContinue
if ($null -eq $adbCommand) {
    Write-Error "Không tìm thấy lệnh adb trong PATH. Vui lòng cài đặt Android Platform Tools."
    exit 1
}

# Tìm thiết bị đang ở trạng thái device qua adb devices, báo lỗi rõ ràng nếu không có thiết bị
function Resolve-TargetDeviceId {
    param([string]$RequestedId)

    if (-not [string]::IsNullOrWhiteSpace($RequestedId)) {
        return $RequestedId.Trim()
    }

    $deviceLines = & adb devices
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Lenh 'adb devices' that bai voi ma loi $LASTEXITCODE."
        exit 1
    }

    $connectedDevices = @()
    foreach ($line in $deviceLines) {
        $cleanLine = ($line -replace "`r", "").Trim()
        if ($cleanLine -match "^([^\s]+)\s+device$") {
            $connectedDevices += $Matches[1]
        }
    }

    if ($connectedDevices.Count -eq 0) {
        Write-Error "Khong tim thay thiet bi Android nao o trang thai 'device' qua adb devices. Vui long ket noi thiet bi va cap quyen USB Debugging."
        exit 1
    }

    if ($connectedDevices.Count -gt 1) {
        Write-Warning "Phat hien $($connectedDevices.Count) thiet bi Android dang ket noi. Tu dong chon thiet bi dau tien: $($connectedDevices[0]). Hay truyen -DeviceId de chi dinh thiet bi cu the."
    }

    $selectedId = $connectedDevices[0]
    if ($selectedId -notmatch "^[a-zA-Z0-9._:-]+$") {
        Write-Error "Ma thiet bi nhan duoc tu adb khong hop le: '$selectedId'."
        exit 1
    }

    return $selectedId
}

# Phân tích thông số pin, nhiệt độ và điện áp từ dumpsys battery
function Read-BatterySnapshot {
    param([string]$TargetId)

    $batteryLines = & adb -s $TargetId shell dumpsys battery
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Lenh 'adb -s $TargetId shell dumpsys battery' that bai voi ma loi $LASTEXITCODE."
        exit 1
    }

    $batteryOutput = $batteryLines -join "`n"
    $level = "NA"
    $tempCelsius = "NA"
    $voltageMv = "NA"

    if ($batteryOutput -match "level:\s*(\d+)") {
        $level = $Matches[1]
    }
    if ($batteryOutput -match "temperature:\s*(-?\d+)") {
        $tempCelsius = [math]::Round(([double]$Matches[1] / 10.0), 1).ToString([System.Globalization.CultureInfo]::InvariantCulture)
    }
    if ($batteryOutput -match "voltage:\s*(\d+)") {
        $voltageMv = $Matches[1]
    }

    return [PSCustomObject]@{
        BatteryPercent = $level
        TempCelsius    = $tempCelsius
        VoltageMv      = $voltageMv
    }
}

# Phân tích tổng mức chiếm dụng RAM (TOTAL PSS) từ dumpsys meminfo
function Read-MemorySnapshot {
    param(
        [string]$TargetId,
        [string]$TargetPackage
    )

    $memLines = & adb -s $TargetId shell dumpsys meminfo $TargetPackage
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Lenh 'adb -s $TargetId shell dumpsys meminfo $TargetPackage' that bai voi ma loi $LASTEXITCODE."
        exit 1
    }

    $memOutput = $memLines -join "`n"
    if ($memOutput -match "No process found") {
        Write-Warning "Canh bao: Khong tim thay tien trinh ung dung '$TargetPackage' (No process found) trong dumpsys meminfo."
    }

    $totalPssKb = "NA"
    $totalPssMb = "NA"

    if ($memOutput -match "TOTAL PSS:\s*(\d+)") {
        $totalPssKb = $Matches[1]
        $totalPssMb = [math]::Round(([double]$totalPssKb / 1024.0), 2).ToString([System.Globalization.CultureInfo]::InvariantCulture)
    }
    elseif ($memOutput -match "(?m)^\s*TOTAL\s+(\d+)\s+") {
        $totalPssKb = $Matches[1]
        $totalPssMb = [math]::Round(([double]$totalPssKb / 1024.0), 2).ToString([System.Globalization.CultureInfo]::InvariantCulture)
    }

    return [PSCustomObject]@{
        TotalPssKb = $totalPssKb
        TotalPssMb = $totalPssMb
    }
}

# Bảo vệ trường dữ liệu CSV khỏi CSV Formula Injection và thoát ký tự theo chuẩn RFC 4180
function Format-CsvField {
    param([string]$Value)

    if ($null -eq $Value) {
        return ""
    }

    $safeValue = $Value
    if ($safeValue -match "^[=+\-@\t\r]") {
        $safeValue = "'" + $safeValue
    }

    $escaped = $safeValue.Replace('"', '""')
    if ($escaped -match '[,"\r\n]') {
        return '"' + $escaped + '"'
    }

    return $escaped
}

$targetDeviceId = Resolve-TargetDeviceId -RequestedId $DeviceId
$timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ss")
$battery = Read-BatterySnapshot -TargetId $targetDeviceId
$memory = Read-MemorySnapshot -TargetId $targetDeviceId -TargetPackage $PackageName

# Ghi nhận kết quả ra cửa sổ dòng lệnh
Write-Output "=== SNAPSHOT THUC NGHIEM QA ADB ==="
Write-Output "Thoi gian       : $timestamp"
Write-Output "Thiet bi (ADB)  : $targetDeviceId"
Write-Output "Moc do          : $Label"
Write-Output "Goi ung dung    : $PackageName"
Write-Output "Muc pin (%)     : $($battery.BatteryPercent)"
Write-Output "Nhiet do (C)    : $($battery.TempCelsius)"
Write-Output "Dien ap (mV)    : $($battery.VoltageMv)"
Write-Output "RAM PSS (KB)    : $($memory.TotalPssKb)"
Write-Output "RAM PSS (MB)    : $($memory.TotalPssMb)"

# Ghi tệp CSV với mã hóa UTF-8 không BOM và xử lý ngoại lệ an toàn
try {
    $resolvedCsvPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputCsv)
    $csvDir = Split-Path -Parent $resolvedCsvPath
    if (-not [string]::IsNullOrWhiteSpace($csvDir) -and -not (Test-Path $csvDir)) {
        New-Item -ItemType Directory -Force -Path $csvDir | Out-Null
    }

    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $needHeader = (-not (Test-Path $resolvedCsvPath)) -or ((Get-Item $resolvedCsvPath).Length -eq 0)

    $fields = @(
        (Format-CsvField -Value $timestamp),
        (Format-CsvField -Value $targetDeviceId),
        (Format-CsvField -Value $Label),
        (Format-CsvField -Value $PackageName),
        (Format-CsvField -Value $battery.BatteryPercent),
        (Format-CsvField -Value $battery.TempCelsius),
        (Format-CsvField -Value $battery.VoltageMv),
        (Format-CsvField -Value $memory.TotalPssKb),
        (Format-CsvField -Value $memory.TotalPssMb)
    )
    $csvRow = $fields -join ","

    $writer = [System.IO.StreamWriter]::new($resolvedCsvPath, $true, $utf8NoBom)
    try {
        if ($needHeader) {
            $writer.WriteLine("Timestamp,DeviceId,Label,PackageName,BatteryPercent,TempCelsius,VoltageMv,TotalPssKb,TotalPssMb")
        }
        $writer.WriteLine($csvRow)
    }
    finally {
        $writer.Dispose()
    }

    Write-Output "Da luu snapshot vao tep: $resolvedCsvPath"
}
catch {
    Write-Error "Loi khi ghi tep CSV '$OutputCsv': $($_.Exception.Message)"
    exit 1
}