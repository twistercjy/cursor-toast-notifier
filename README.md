# Cursor Toast Notifier

When Cursor AI finishes responding, a **topmost toast notification** appears at the bottom-right corner of your screen — with a snippet of the response content.

> Smart enough to stay quiet when you're already looking at Cursor.

## Features

- **Right-corner toast** — Dark-themed, rounded, non-intrusive popup at screen bottom-right
- **Response preview** — Shows a snippet (up to 120 chars) of the AI's latest reply
- **Auto-dismiss** — 5-second countdown with animated progress bar, then auto-closes
- **Focus-aware** — Skips the popup entirely if Cursor/VS Code is the active window
- **System sound** — Plays the Windows Asterisk notification sound
- **Click to dismiss** — Click anywhere on the toast or the × button to close immediately

## Quick Install

### 1. Copy files

Copy the `hooks/` folder and `hooks.json` to your Cursor user config directory:

```powershell
# Create directory if not exists
New-Item -ItemType Directory -Path "$env:USERPROFILE\.cursor\hooks" -Force

# Copy hook scripts
Copy-Item .\hooks\*.ps1 "$env:USERPROFILE\.cursor\hooks\"
```

### 2. Merge hooks.json

If you **don't have** an existing `~/.cursor/hooks.json`:

```powershell
Copy-Item .\hooks.json "$env:USERPROFILE\.cursor\hooks.json"
```

If you **already have** one, manually merge the `afterAgentResponse` and `stop` entries into your existing file. See [hooks.json](./hooks.json) for the entries to add.

### 3. Enable Hooks in Cursor

Go to **Cursor Settings > Hooks** and make sure hooks are enabled.

### 4. Done!

Next time the AI finishes answering (and you're in another app), a toast will appear at the bottom-right of your screen.

## File Structure

```
.
├── hooks.json              # Cursor hooks config (user-level)
├── hooks/
│   ├── save-response.ps1   # Captures AI response text (afterAgentResponse)
│   ├── notify-done.ps1     # Entry point: focus check + launch popup (stop)
│   └── notify-popup.ps1    # The toast UI (WinForms)
└── README.md
```

## How It Works

```
┌─────────────────────────────────────────────────────────┐
│  Cursor Agent responding...                              │
└──────────────────────────┬──────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────┐
│  afterAgentResponse hook                                  │
│  → save-response.ps1                                      │
│  → Extracts response text, saves to %TEMP% file          │
└──────────────────────────┬───────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────┐
│  stop hook                                                │
│  → notify-done.ps1                                        │
│  → Check: Is Cursor in foreground?                        │
│     YES → exit silently                                   │
│     NO  → Read saved response, launch popup              │
└──────────────────────────┬───────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────┐
│  notify-popup.ps1 (separate process)                      │
│  → Render WinForms toast at bottom-right                  │
│  → Show response snippet                                  │
│  → Auto-close after 5 seconds                             │
└──────────────────────────────────────────────────────────┘
```

## Configuration

### Adjust auto-close time

In `hooks/notify-popup.ps1`, change:

```powershell
$totalMs = 5000   # milliseconds, change to 8000 for 8 seconds
```

### Adjust snippet length

In `hooks/save-response.ps1`:

```powershell
if ($text.Length -gt 200) {       # max chars saved
    $text = $text.Substring(0, 200) + '...'
}
```

In `hooks/notify-popup.ps1`:

```powershell
if ($displayText.Length -gt 120) {  # max chars displayed
    $displayText = $displayText.Substring(0, 120) + '...'
}
```

### Adjust toast size and position

In `hooks/notify-popup.ps1`:

```powershell
$formW = 380   # width in pixels
$formH = 150   # height (with content) or 100 (without)

# Position offset from bottom-right corner
$form.Location = New-Object System.Drawing.Point(
    ($screen.Right - $formW - 12),   # 12px from right edge
    ($screen.Bottom - $formH - 12)   # 12px above taskbar
)
```

### Change colors

```powershell
$form.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 48)   # background
$bar.BackColor = [System.Drawing.Color]::FromArgb(0, 122, 204)   # progress bar (blue)
$label.ForeColor = [System.Drawing.Color]::White                   # title text
$contentLabel.ForeColor = [System.Drawing.Color]::FromArgb(210, 210, 210)  # snippet text
```

---

## Development Guide

### Architecture

The system is composed of 3 scripts connected via Cursor's hook lifecycle:

| Script | Hook Event | Role |
|--------|-----------|------|
| `save-response.ps1` | `afterAgentResponse` | Data capture — saves response text |
| `notify-done.ps1` | `stop` | Controller — decides whether to notify |
| `notify-popup.ps1` | (launched by notify-done) | View — renders the toast UI |

### Data Flow

1. **save-response.ps1** reads stdin JSON `{"text": "..."}` from Cursor
2. Strips newlines, truncates to 200 chars, writes to `%TEMP%\cursor-last-response.txt`
3. **notify-done.ps1** reads stdin (discards `stop` event data)
4. Calls Win32 `GetForegroundWindow()` + `GetWindowThreadProcessId()` to detect active app
5. If Cursor is focused → exits immediately
6. Otherwise reads the temp file, Base64-encodes it, spawns popup as a detached process
7. **notify-popup.ps1** decodes the Base64 snippet, builds a WinForms `Form` and shows it

### Extending: Add Hardware Notification (e.g., blink(1), Yeelight)

In `notify-done.ps1`, before the `Start-Process` line, add your hardware call:

```powershell
# Example: blink(1) USB LED - flash green 3 times
& blink1-tool --green --blink 3

# Example: Yeelight smart bulb - flash green
$client = New-Object System.Net.Sockets.TcpClient("192.168.1.100", 55443)
$writer = New-Object System.IO.StreamWriter($client.GetStream())
$writer.AutoFlush = $true
$writer.WriteLine('{"id":1,"method":"set_rgb","params":[65280,"smooth",300]}')
Start-Sleep -Milliseconds 500
$writer.WriteLine('{"id":2,"method":"set_rgb","params":[16777215,"smooth",300]}')
$client.Close()
```

### Extending: Send to Phone (ntfy.sh)

```powershell
# In notify-done.ps1, add before Start-Process:
$ntfyTopic = "my-cursor-notify"
Invoke-RestMethod -Uri "https://ntfy.sh/$ntfyTopic" -Method Post -Body "Cursor AI done: $snippet"
```

### Extending: Change Icon Based on Status

Modify `notify-done.ps1` to read the `stop` event status:

```powershell
# Instead of discarding stdin, parse it:
$raw = [Console]::In.ReadToEnd()
$stopJson = $raw | ConvertFrom-Json -ErrorAction SilentlyContinue
$status = if ($stopJson) { $stopJson.status } else { 'completed' }

# Pass status to popup:
$statusB64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($status))
# Add -Status $statusB64 to the ArgumentList
```

Then in `notify-popup.ps1`, change the icon based on status:

```powershell
# Green checkmark for success, red X for error
if ($statusText -eq 'error') {
    $iconLabel.Text = [char]0x274C   # red cross
    $bar.BackColor = [System.Drawing.Color]::FromArgb(220, 50, 50)
} elseif ($statusText -eq 'aborted') {
    $iconLabel.Text = [char]0x26A0   # warning
    $bar.BackColor = [System.Drawing.Color]::FromArgb(255, 165, 0)
}
```

### Extending: macOS / Linux Support

This project is Windows-only (WinForms + Win32 API). For cross-platform:

- **macOS**: Replace popup with `osascript -e 'display notification "..." with title "Cursor"'`
- **Linux**: Replace popup with `notify-send "Cursor AI" "Response complete"`

### Extending: Disable for Specific Projects

Add a `.cursor-no-notify` file to a project root, then check in `notify-done.ps1`:

```powershell
if (Test-Path ".cursor-no-notify") {
    exit 0
}
```

## Requirements

- Windows 10/11
- PowerShell 5.1+ (pre-installed on Windows)
- Cursor IDE with Hooks enabled

## License

MIT
