param(
    [string]$Snippet = ''
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Media.SystemSounds]::Asterisk.Play()

$contentText = ''
if ($Snippet) {
    try {
        $contentText = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Snippet))
    } catch {}
}

$mainText = 'Cursor AI ' + [char]0x5DF2 + [char]0x5B8C + [char]0x6210 + [char]0x56DE + [char]0x7B54 + '!'

$screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$formW = 380

$hasContent = $contentText.Length -gt 0
if ($hasContent) {
    $formH = 150
} else {
    $formH = 100
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Cursor AI'
$form.Size = New-Object System.Drawing.Size($formW, $formH)
$form.FormBorderStyle = 'None'
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(($screen.Right - $formW - 12), ($screen.Bottom - $formH - 12))
$form.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 48)
$form.ForeColor = [System.Drawing.Color]::White
$form.Opacity = 0.95

$gp = New-Object System.Drawing.Drawing2D.GraphicsPath
$r = 12
$gp.AddArc(0, 0, $r, $r, 180, 90)
$gp.AddArc($formW - $r - 1, 0, $r, $r, 270, 90)
$gp.AddArc($formW - $r - 1, $formH - $r - 1, $r, $r, 0, 90)
$gp.AddArc(0, $formH - $r - 1, $r, $r, 90, 90)
$gp.CloseFigure()
$form.Region = New-Object System.Drawing.Region($gp)

$iconLabel = New-Object System.Windows.Forms.Label
$iconLabel.Text = [char]0x2705
$iconLabel.Font = New-Object System.Drawing.Font('Segoe UI Emoji', 20)
$iconLabel.Size = New-Object System.Drawing.Size(40, 36)
$iconLabel.Location = New-Object System.Drawing.Point(14, 12)
$iconLabel.TextAlign = 'MiddleCenter'
$form.Controls.Add($iconLabel)

$label = New-Object System.Windows.Forms.Label
$label.Text = $mainText
$label.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 11, [System.Drawing.FontStyle]::Bold)
$label.ForeColor = [System.Drawing.Color]::White
$label.Size = New-Object System.Drawing.Size(260, 24)
$label.Location = New-Object System.Drawing.Point(56, 14)
$label.TextAlign = 'MiddleLeft'
$form.Controls.Add($label)

$sf = [char]0x79D2 + [char]0x540E + [char]0x81EA + [char]0x52A8 + [char]0x5173 + [char]0x95ED
$subLabel = New-Object System.Windows.Forms.Label
$subLabel.Text = "5 $sf"
$subLabel.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 8)
$subLabel.ForeColor = [System.Drawing.Color]::FromArgb(140, 140, 140)
$subLabel.Size = New-Object System.Drawing.Size(120, 18)
$subLabel.Location = New-Object System.Drawing.Point(56, 38)
$form.Controls.Add($subLabel)

if ($hasContent) {
    $divider = New-Object System.Windows.Forms.Panel
    $divider.BackColor = [System.Drawing.Color]::FromArgb(65, 65, 68)
    $divider.Size = New-Object System.Drawing.Size(($formW - 28), 1)
    $divider.Location = New-Object System.Drawing.Point(14, 62)
    $form.Controls.Add($divider)

    $displayText = $contentText
    if ($displayText.Length -gt 120) {
        $displayText = $displayText.Substring(0, 120) + '...'
    }

    $contentLabel = New-Object System.Windows.Forms.Label
    $contentLabel.Text = $displayText
    $contentLabel.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
    $contentLabel.ForeColor = [System.Drawing.Color]::FromArgb(210, 210, 210)
    $contentLabel.Size = New-Object System.Drawing.Size(($formW - 32), 52)
    $contentLabel.Location = New-Object System.Drawing.Point(14, 68)
    $contentLabel.TextAlign = 'TopLeft'
    $form.Controls.Add($contentLabel)
}

$closeBtn = New-Object System.Windows.Forms.Label
$closeBtn.Text = [char]0x00D7
$closeBtn.Font = New-Object System.Drawing.Font('Segoe UI', 13)
$closeBtn.ForeColor = [System.Drawing.Color]::FromArgb(160, 160, 160)
$closeBtn.Size = New-Object System.Drawing.Size(26, 26)
$closeBtn.Location = New-Object System.Drawing.Point(($formW - 34), 6)
$closeBtn.TextAlign = 'MiddleCenter'
$closeBtn.Cursor = [System.Windows.Forms.Cursors]::Hand
$closeBtn.Add_Click({ $form.Close() })
$closeBtn.Add_MouseEnter({ $closeBtn.ForeColor = [System.Drawing.Color]::White })
$closeBtn.Add_MouseLeave({ $closeBtn.ForeColor = [System.Drawing.Color]::FromArgb(160, 160, 160) })
$form.Controls.Add($closeBtn)

$bar = New-Object System.Windows.Forms.Panel
$bar.BackColor = [System.Drawing.Color]::FromArgb(0, 122, 204)
$bar.Size = New-Object System.Drawing.Size($formW, 3)
$bar.Location = New-Object System.Drawing.Point(0, ($formH - 3))
$form.Controls.Add($bar)

$script:elapsed = 0
$totalMs = 5000

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 50
$timer.Add_Tick({
    $script:elapsed += 50
    $pct = 1.0 - ($script:elapsed / $totalMs)
    if ($pct -le 0) { $pct = 0 }
    $bar.Size = New-Object System.Drawing.Size([int]($formW * $pct), 3)

    $secLeft = [math]::Ceiling(($totalMs - $script:elapsed) / 1000)
    if ($secLeft -lt 0) { $secLeft = 0 }
    $sf2 = [char]0x79D2 + [char]0x540E + [char]0x81EA + [char]0x52A8 + [char]0x5173 + [char]0x95ED
    $subLabel.Text = "$secLeft $sf2"

    if ($script:elapsed -ge $totalMs) {
        $form.Close()
    }
})
$timer.Start()

$form.Add_FormClosing({ $timer.Stop(); $timer.Dispose() })
$form.Add_Shown({ $form.Activate() })
$form.Add_Click({ $form.Close() })
[void]$form.ShowDialog()
$form.Dispose()
