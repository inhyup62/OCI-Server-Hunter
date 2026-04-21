# ============================================================
# OCI Server Hunter - PowerShell WinForms GUI (Multi-OCID v3)
#
# [개선 내용]
# - OCID 입력: 버튼으로 행 추가/삭제 (동적 UI)
# - 클로저 문제 완전 해결: 타이머 .Tag에 슬롯 인덱스 저장,
#   Tick 핸들러에서 $this.Tag로 인덱스 읽어 $script:slots[$i] 접근
# - 각 OCID 완전 독립 동작: 성공/실패/재시도가 서로 영향 없음
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$clrBg      = [System.Drawing.Color]::FromArgb(28, 28, 30)
$clrPanel   = [System.Drawing.Color]::FromArgb(44, 44, 46)
$clrAccent  = [System.Drawing.Color]::FromArgb(10, 132, 255)
$clrInput   = [System.Drawing.Color]::FromArgb(58, 58, 60)
$clrText    = [System.Drawing.Color]::FromArgb(242, 242, 247)
$clrSubText = [System.Drawing.Color]::FromArgb(174, 174, 178)
$clrLogBg   = [System.Drawing.Color]::FromArgb(10, 10, 12)
$clrGreen   = [System.Drawing.Color]::FromArgb(48, 209, 88)
$clrRed     = [System.Drawing.Color]::FromArgb(255, 69, 58)
$clrOrange  = [System.Drawing.Color]::FromArgb(255, 159, 10)
$clrCyan    = [System.Drawing.Color]::FromArgb(100, 210, 255)
$clrGold    = [System.Drawing.Color]::FromArgb(255, 214, 10)

$form = New-Object System.Windows.Forms.Form
$form.Text            = "OCI Server Hunter"
$form.Size            = New-Object System.Drawing.Size(580, 700)
$form.StartPosition   = "CenterScreen"
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox     = $false
$form.BackColor       = $clrBg
$form.ForeColor       = $clrText

$pnlHeader = New-Object System.Windows.Forms.Panel
$pnlHeader.Location  = New-Object System.Drawing.Point(0, 0)
$pnlHeader.Size      = New-Object System.Drawing.Size(580, 56)
$pnlHeader.BackColor = $clrPanel
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text      = "OCI Server Hunter"
$lblTitle.Font      = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = $clrAccent
$lblTitle.Location  = New-Object System.Drawing.Point(14, 8)
$lblTitle.Size      = New-Object System.Drawing.Size(400, 28)
$lblSubTitle = New-Object System.Windows.Forms.Label
$lblSubTitle.Text      = "Oracle Cloud Infrastructure ARM Stack Auto-Apply (Multi-OCID)"
$lblSubTitle.Font      = New-Object System.Drawing.Font("Segoe UI", 8)
$lblSubTitle.ForeColor = $clrSubText
$lblSubTitle.Location  = New-Object System.Drawing.Point(16, 36)
$lblSubTitle.Size      = New-Object System.Drawing.Size(550, 16)
$pnlHeader.Controls.AddRange(@($lblTitle, $lblSubTitle))

$pnlSettings = New-Object System.Windows.Forms.Panel
$pnlSettings.Location  = New-Object System.Drawing.Point(10, 66)
$pnlSettings.Size      = New-Object System.Drawing.Size(554, 228)
$pnlSettings.BackColor = $clrPanel
$lblOcidHeader = New-Object System.Windows.Forms.Label
$lblOcidHeader.Text      = "Stack OCID 목록  (행마다 하나씩)"
$lblOcidHeader.Font      = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblOcidHeader.ForeColor = $clrSubText
$lblOcidHeader.Location  = New-Object System.Drawing.Point(10, 8)
$lblOcidHeader.Size      = New-Object System.Drawing.Size(420, 14)
$flpOcids = New-Object System.Windows.Forms.FlowLayoutPanel
$flpOcids.Location      = New-Object System.Drawing.Point(8, 26)
$flpOcids.Size          = New-Object System.Drawing.Size(536, 130)
$flpOcids.FlowDirection = [System.Windows.Forms.FlowDirection]::TopDown
$flpOcids.WrapContents  = $false
$flpOcids.AutoScroll    = $true
$flpOcids.BackColor     = $clrPanel
$btnAddOcid = New-Object System.Windows.Forms.Button
$btnAddOcid.Text      = "+  OCID 추가"
$btnAddOcid.Location  = New-Object System.Drawing.Point(8, 162)
$btnAddOcid.Size      = New-Object System.Drawing.Size(120, 26)
$btnAddOcid.BackColor = [System.Drawing.Color]::FromArgb(20, 80, 140)
$btnAddOcid.ForeColor = $clrText
$btnAddOcid.FlatStyle = "Flat"
$btnAddOcid.Font      = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$btnAddOcid.FlatAppearance.BorderSize = 0
$lblIntervalLbl = New-Object System.Windows.Forms.Label
$lblIntervalLbl.Text      = "재시도 간격 (초):"
$lblIntervalLbl.Font      = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$lblIntervalLbl.ForeColor = $clrSubText
$lblIntervalLbl.Location  = New-Object System.Drawing.Point(10, 198)
$lblIntervalLbl.Size      = New-Object System.Drawing.Size(100, 16)
$numInterval = New-Object System.Windows.Forms.NumericUpDown
$numInterval.Location  = New-Object System.Drawing.Point(114, 195)
$numInterval.Size      = New-Object System.Drawing.Size(72, 22)
$numInterval.Minimum   = 10
$numInterval.Maximum   = 600
$numInterval.Value     = 60
$numInterval.BackColor = $clrInput
$numInterval.ForeColor = $clrText
$numInterval.Font      = New-Object System.Drawing.Font("Segoe UI", 9)
$pnlSettings.Controls.AddRange(@($lblOcidHeader, $flpOcids, $btnAddOcid, $lblIntervalLbl, $numInterval))

$pnlStatus = New-Object System.Windows.Forms.Panel
$pnlStatus.Location  = New-Object System.Drawing.Point(10, 304)
$pnlStatus.Size      = New-Object System.Drawing.Size(554, 38)
$pnlStatus.BackColor = $clrPanel
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text      = "●  대기 중"
$lblStatus.Font      = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$lblStatus.ForeColor = $clrSubText
$lblStatus.Location  = New-Object System.Drawing.Point(10, 9)
$lblStatus.Size      = New-Object System.Drawing.Size(320, 20)
$lblAttempt = New-Object System.Windows.Forms.Label
$lblAttempt.Text      = "총 시도: 0회"
$lblAttempt.Font      = New-Object System.Drawing.Font("Segoe UI", 9)
$lblAttempt.ForeColor = $clrSubText
$lblAttempt.Location  = New-Object System.Drawing.Point(420, 10)
$lblAttempt.Size      = New-Object System.Drawing.Size(124, 18)
$lblAttempt.TextAlign = "MiddleRight"
$pnlStatus.Controls.AddRange(@($lblStatus, $lblAttempt))

$txtLog = New-Object System.Windows.Forms.RichTextBox
$txtLog.Location    = New-Object System.Drawing.Point(10, 352)
$txtLog.Size        = New-Object System.Drawing.Size(554, 244)
$txtLog.ReadOnly    = $true
$txtLog.BackColor   = $clrLogBg
$txtLog.ForeColor   = $clrGreen
$txtLog.Font        = New-Object System.Drawing.Font("Consolas", 9)
$txtLog.ScrollBars  = "Vertical"
$txtLog.BorderStyle = "None"

$btnStart = New-Object System.Windows.Forms.Button
$btnStart.Text      = "▶  시작"
$btnStart.Location  = New-Object System.Drawing.Point(10, 606)
$btnStart.Size      = New-Object System.Drawing.Size(110, 36)
$btnStart.BackColor = [System.Drawing.Color]::FromArgb(30, 150, 60)
$btnStart.ForeColor = $clrText
$btnStart.FlatStyle = "Flat"
$btnStart.Font      = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnStart.FlatAppearance.BorderSize = 0
$btnStop = New-Object System.Windows.Forms.Button
$btnStop.Text      = "■  중지"
$btnStop.Location  = New-Object System.Drawing.Point(130, 606)
$btnStop.Size      = New-Object System.Drawing.Size(110, 36)
$btnStop.BackColor = [System.Drawing.Color]::FromArgb(180, 40, 40)
$btnStop.ForeColor = $clrText
$btnStop.FlatStyle = "Flat"
$btnStop.Font      = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$btnStop.FlatAppearance.BorderSize = 0
$btnStop.Enabled   = $false
$btnClear = New-Object System.Windows.Forms.Button
$btnClear.Text      = "로그 지우기"
$btnClear.Location  = New-Object System.Drawing.Point(438, 606)
$btnClear.Size      = New-Object System.Drawing.Size(126, 36)
$btnClear.BackColor = $clrInput
$btnClear.ForeColor = $clrSubText
$btnClear.FlatStyle = "Flat"
$btnClear.Font      = New-Object System.Drawing.Font("Segoe UI", 9)
$btnClear.FlatAppearance.BorderSize = 0
$form.Controls.AddRange(@($pnlHeader, $pnlSettings, $pnlStatus, $txtLog, $btnStart, $btnStop, $btnClear))

$script:isRunning    = $false
$script:attemptCount = 0
$script:slots        = @()
$script:runspacePool = $null
$script:ocidRows     = [System.Collections.ArrayList]::new()
$script:configPath   = "$env:APPDATA\OCI_Server_Hunter\settings.json"

function Write-Log {
    param([string]$msg, [System.Drawing.Color]$color)
    if (-not $color) { $color = $clrGreen }
    $txtLog.SelectionStart  = $txtLog.TextLength
    $txtLog.SelectionLength = 0
    $txtLog.SelectionColor  = $color
    $txtLog.AppendText("[$(Get-Date -Format 'HH:mm:ss')] $msg`n")
    $txtLog.ScrollToCaret()
}
function Set-Status {
    param([string]$text, [System.Drawing.Color]$color)
    $lblStatus.Text      = "●  $text"
    $lblStatus.ForeColor = $color
}
function Play-Beep {
    try { for ($i=0;$i-lt 3;$i++) { [Console]::Beep(1000,400); Start-Sleep -Milliseconds 150 } } catch {}
}

function Update-DeleteButtons {
    $canDelete = ($script:ocidRows.Count -gt 1)
    foreach ($r in $script:ocidRows) {
        $r.DeleteButton.Enabled = ($canDelete -and -not $script:isRunning)
    }
}

function Add-OcidRow {
    param([string]$initialText = "")
    $rowPanel = New-Object System.Windows.Forms.Panel
    $rowPanel.Size      = New-Object System.Drawing.Size(514, 28)
    $rowPanel.BackColor = $clrPanel
    $rowPanel.Margin    = New-Object System.Windows.Forms.Padding(0, 0, 0, 2)
    $txt = New-Object System.Windows.Forms.TextBox
    $txt.Location    = New-Object System.Drawing.Point(0, 3)
    $txt.Size        = New-Object System.Drawing.Size(462, 22)
    $txt.Text        = $initialText
    $txt.BackColor   = $clrInput
    $txt.ForeColor   = $clrText
    $txt.BorderStyle = "FixedSingle"
    $txt.Font        = New-Object System.Drawing.Font("Consolas", 8)
    $btnDel = New-Object System.Windows.Forms.Button
    $btnDel.Text      = "✕"
    $btnDel.Location  = New-Object System.Drawing.Point(466, 2)
    $btnDel.Size      = New-Object System.Drawing.Size(46, 24)
    $btnDel.BackColor = [System.Drawing.Color]::FromArgb(90, 30, 30)
    $btnDel.ForeColor = $clrRed
    $btnDel.FlatStyle = "Flat"
    $btnDel.Font      = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $btnDel.FlatAppearance.BorderSize = 0
    $btnDel.Enabled   = $false
    $rowPanel.Controls.AddRange(@($txt, $btnDel))
    $flpOcids.Controls.Add($rowPanel)
    $rowData = @{ Panel = $rowPanel; TextBox = $txt; DeleteButton = $btnDel }
    [void]$script:ocidRows.Add($rowData)
    $btnDel.Tag = $rowData
    $btnDel.Add_Click({
        if ($script:isRunning) { return }
        $rd = $this.Tag
        $flpOcids.Controls.Remove($rd.Panel)
        [void]$script:ocidRows.Remove($rd)
        Update-DeleteButtons
    })
    Update-DeleteButtons
}

function Save-Config {
    $ocids = @()
    foreach ($r in $script:ocidRows) {
        $v = $r.TextBox.Text.Trim()
        if ($v -ne '') { $ocids += $v }
    }
    $config = @{ Ocids = $ocids; Interval = [int]$numInterval.Value }
    $dir = Split-Path $script:configPath
    if (-not (Test-Path $dir)) { New-Item -Path $dir -ItemType Directory -Force | Out-Null }
    $config | ConvertTo-Json | Set-Content -Path $script:configPath -Encoding UTF8
}

function Load-Config {
    if (-not (Test-Path $script:configPath)) { return $false }
    try {
        $config = Get-Content -Path $script:configPath -Encoding UTF8 -Raw | ConvertFrom-Json
        if ($null -ne $config.Interval) {
            $numInterval.Value = [Math]::Max(10, [Math]::Min(600, [int]$config.Interval))
        }
        if ($config.Ocids -and $config.Ocids.Count -gt 0) {
            $flpOcids.Controls.Clear()
            $script:ocidRows.Clear()
            foreach ($ocid in $config.Ocids) { Add-OcidRow $ocid }
            return $true
        }
    } catch {}
    return $false
}

if (-not (Load-Config)) {
    Add-OcidRow "ocid1.ormstack.oc1.ap-chuncheon-1.amaaaaaajnafbmqahsl4uel4wrmaxogc6agoj3rgxuo77aqic5ykfmoipvla"
}
$btnAddOcid.Add_Click({ if (-not $script:isRunning) { Add-OcidRow "" } })

function Start-Hunting {
    $ocids = @()
    foreach ($r in $script:ocidRows) {
        $v = $r.TextBox.Text.Trim()
        if ($v -ne '') { $ocids += $v }
    }
    if ($ocids.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("OCID를 하나 이상 입력해주세요.", "입력 오류",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
        return
    }
    $script:isRunning    = $true
    $script:attemptCount = 0
    $script:slots = for ($i = 0; $i -lt $ocids.Count; $i++) {
        [PSCustomObject]@{
            Index         = $i
            Label         = "OCID-$($i+1)"
            StackId       = $ocids[$i]
            AttemptCount  = 0
            PsInstance    = $null
            AsyncResult   = $null
            CheckTimer    = $null
            RetryTimer    = $null
            RetryElapsed  = 0
            RetryInterval = 0
        }
    }
    $script:runspacePool = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspacePool(1, $ocids.Count)
    $script:runspacePool.Open()
    $btnStart.Enabled    = $false
    $btnStop.Enabled     = $true
    $btnAddOcid.Enabled  = $false
    $numInterval.Enabled = $false
    foreach ($r in $script:ocidRows) {
        $r.TextBox.Enabled      = $false
        $r.DeleteButton.Enabled = $false
    }
    Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" $clrAccent
    Write-Log " OCI 서버 헌팅 시작!  ($($ocids.Count)개 OCID 독립 실행)" $clrCyan
    Write-Log " 재시도 간격 : $($numInterval.Value)초" $clrSubText
    for ($i = 0; $i -lt $ocids.Count; $i++) {
        $short = if ($ocids[$i].Length -gt 52) { $ocids[$i].Substring(0,52)+"..." } else { $ocids[$i] }
        Write-Log " OCID-$($i+1) : $short" $clrSubText
    }
    Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" $clrAccent
    Set-Status "실행 중... ($($ocids.Count)개 OCID)" $clrGreen
    for ($i = 0; $i -lt $script:slots.Count; $i++) {
        Invoke-SlotCommand $i
    }
}

function Invoke-SlotCommand {
    param([int]$idx)
    if (-not $script:isRunning) { return }
    $s = $script:slots[$idx]
    $s.AttemptCount++
    $script:attemptCount++
    $lblAttempt.Text = "총 시도: $($script:attemptCount)회"
    Write-Log "[$($s.Label)] #$($s.AttemptCount) Apply Job 요청 중..." $clrText
    $s.PsInstance = [System.Management.Automation.PowerShell]::Create()
    $s.PsInstance.RunspacePool = $script:runspacePool
    [void]$s.PsInstance.AddScript({
        param($sid)
        $null = oci resource-manager job create-apply-job `
            --stack-id $sid --execution-plan-strategy FROM_PLAN 2>&1
        return $LASTEXITCODE
    })
    [void]$s.PsInstance.AddArgument($s.StackId)
    $s.AsyncResult = $s.PsInstance.BeginInvoke()
    $checkTimer          = New-Object System.Windows.Forms.Timer
    $checkTimer.Interval = 500
    $checkTimer.Tag      = $idx
    $checkTimer.Add_Tick({
        $i  = $this.Tag
        $sl = $script:slots[$i]
        if ($sl.AsyncResult -and $sl.AsyncResult.IsCompleted) {
            $this.Stop()
            try {
                $results  = $sl.PsInstance.EndInvoke($sl.AsyncResult)
                $exitCode = if ($results.Count -gt 0) { [int]$results[0] } else { 1 }
            } catch { $exitCode = 1 }
            finally { try { $sl.PsInstance.Dispose() } catch {} }
            if ($exitCode -eq 0) { On-SlotSuccess $i }
            else                 { On-SlotFailure $i }
        }
    })
    $s.CheckTimer = $checkTimer
    $checkTimer.Start()
}

function On-SlotSuccess {
    param([int]$idx)
    $s = $script:slots[$idx]
    Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" $clrGold
    Write-Log " [$($s.Label)] 서버 생성 성공! OCI 콘솔을 확인하세요." $clrGold
    Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" $clrGold
    Set-Status "성공! ($($s.Label))" $clrGold
    Stop-Hunting
    Play-Beep
    [System.Windows.Forms.MessageBox]::Show(
        "[$($s.Label)] 서버가 성공적으로 생성되었습니다!`n`nOCI 콘솔에서 인스턴스를 확인해주세요.",
        "OCI 서버 생성 성공",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
}

function On-SlotFailure {
    param([int]$idx)
    if (-not $script:isRunning) { return }
    $s               = $script:slots[$idx]
    $interval        = [int]$numInterval.Value
    $s.RetryInterval = $interval
    $s.RetryElapsed  = 0
    Write-Log "  [$($s.Label)] 용량 부족. ${interval}초 후 재시도합니다." $clrOrange
    $retryTimer          = New-Object System.Windows.Forms.Timer
    $retryTimer.Interval = 1000
    $retryTimer.Tag      = $idx
    $retryTimer.Add_Tick({
        $i  = $this.Tag
        $sl = $script:slots[$i]
        $sl.RetryElapsed++
        $remaining = $sl.RetryInterval - $sl.RetryElapsed
        if ($remaining -le 0 -or -not $script:isRunning) {
            $this.Stop()
            if ($script:isRunning) { Invoke-SlotCommand $i }
        }
    })
    $s.RetryTimer = $retryTimer
    $retryTimer.Start()
}

function Stop-Hunting {
    $script:isRunning = $false
    foreach ($s in $script:slots) {
        if ($s.CheckTimer) { try { $s.CheckTimer.Stop() } catch {} }
        if ($s.RetryTimer) { try { $s.RetryTimer.Stop() } catch {} }
    }
    if ($script:runspacePool) { try { $script:runspacePool.Close() } catch {} }
    $btnStart.Enabled    = $true
    $btnStop.Enabled     = $false
    $btnAddOcid.Enabled  = $true
    $numInterval.Enabled = $true
    foreach ($r in $script:ocidRows) { $r.TextBox.Enabled = $true }
    Update-DeleteButtons
}

$btnStart.Add_Click({ Start-Hunting })
$btnStop.Add_Click({
    Stop-Hunting
    Set-Status "중지됨" $clrRed
    Write-Log "헌팅이 중지되었습니다." $clrRed
})
$btnClear.Add_Click({ $txtLog.Clear() })
$form.Add_FormClosing({ Stop-Hunting; Save-Config })

[System.Windows.Forms.Application]::Run($form)
