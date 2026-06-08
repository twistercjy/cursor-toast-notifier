try { [Console]::In.ReadToEnd() | Out-Null } catch {}

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32Fg {
    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
}
"@

$hwnd = [Win32Fg]::GetForegroundWindow()
$fgPid = [uint32]0
[Win32Fg]::GetWindowThreadProcessId($hwnd, [ref]$fgPid) | Out-Null
$proc = Get-Process -Id $fgPid -ErrorAction SilentlyContinue

if ($proc -and $proc.ProcessName -match '^(Cursor|Code)$') {
    exit 0
}

$responseFile = "$env:TEMP\cursor-last-response.txt"
$snippet = ''
if (Test-Path $responseFile) {
    $snippet = [System.IO.File]::ReadAllText($responseFile, [System.Text.Encoding]::UTF8)
    Remove-Item $responseFile -Force -ErrorAction SilentlyContinue
}

$snippetB64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($snippet))

Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSScriptRoot\notify-popup.ps1`" -Snippet `"$snippetB64`"" -WindowStyle Hidden
exit 0
