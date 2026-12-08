$root = "C:\Users\sobyo\.gemini\antigravity\scratch\service-center\web"
$port = 8787
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $port)
$listener.Start()

$lanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" -and $_.PrefixOrigin -ne "WellKnown" } | Select-Object -First 1 -ExpandProperty IPAddress)
Write-Output "Serving $root"
Write-Output "Local: http://127.0.0.1:$port/"
if ($lanIp) { Write-Output "LAN:   http://${lanIp}:$port/" }

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $stream.ReadTimeout = 3000
      $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
      $reqLine = $reader.ReadLine()
      if ([string]::IsNullOrEmpty($reqLine)) { $client.Close(); continue }
      while ($true) {
        $h = $reader.ReadLine()
        if ([string]::IsNullOrEmpty($h)) { break }
      }

      $parts = $reqLine.Split(' ')
      $rawPath = if ($parts.Length -ge 2) { $parts[1] } else { "/" }
      $qIdx = $rawPath.IndexOf('?')
      if ($qIdx -ge 0) { $rawPath = $rawPath.Substring(0, $qIdx) }
      $relPath = $rawPath.TrimStart('/')
      if ([string]::IsNullOrEmpty($relPath)) { $relPath = "index.html" }
      $relPath = $relPath -replace '\.\.', ''
      $file = Join-Path $root ($relPath -replace '/', '\')

      if (Test-Path $file -PathType Leaf) {
        $bytes = [System.IO.File]::ReadAllBytes($file)
        $ct = "application/octet-stream"
        if ($file.EndsWith(".html")) { $ct = "text/html; charset=utf-8" }
        elseif ($file.EndsWith(".json")) { $ct = "application/json; charset=utf-8" }
        elseif ($file.EndsWith(".svg")) { $ct = "image/svg+xml" }
        elseif ($file.EndsWith(".js")) { $ct = "application/javascript; charset=utf-8" }
        elseif ($file.EndsWith(".css")) { $ct = "text/css; charset=utf-8" }

        $hdr = "HTTP/1.1 200 OK`r`nContent-Type: $ct`r`nContent-Length: $($bytes.Length)`r`nCache-Control: no-cache`r`nConnection: close`r`n`r`n"
        $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdr)
        $stream.Write($hdrBytes, 0, $hdrBytes.Length)
        $stream.Write($bytes, 0, $bytes.Length)
      } else {
        $hdr = "HTTP/1.1 404 Not Found`r`nContent-Length: 0`r`nConnection: close`r`n`r`n"
        $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdr)
        $stream.Write($hdrBytes, 0, $hdrBytes.Length)
      }
      $stream.Flush()
    } catch {
    } finally {
      $client.Close()
    }
  }
} finally {
  $listener.Stop()
}
