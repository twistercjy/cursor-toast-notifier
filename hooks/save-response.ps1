try {
    $raw = [Console]::In.ReadToEnd()
    $json = $raw | ConvertFrom-Json -ErrorAction SilentlyContinue
    if ($json -and $json.text) {
        $text = $json.text -replace '\r?\n', ' ' -replace '\s+', ' '
        if ($text.Length -gt 200) {
            $text = $text.Substring(0, 200) + '...'
        }
        [System.IO.File]::WriteAllText("$env:TEMP\cursor-last-response.txt", $text, [System.Text.Encoding]::UTF8)
    }
} catch {}
exit 0
