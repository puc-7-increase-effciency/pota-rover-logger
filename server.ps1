# POTA早回りロガー 起動用サーバー（このパソコンの中だけで動きます。外部からは接続できません）
param([switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8765
$url = "http://localhost:$port/"
$host.UI.RawUI.WindowTitle = 'POTA早回りロガー（このウィンドウを閉じると停止）'
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add($url)
try { $l.Start() } catch {
  Write-Host "ポート $port は使用中です。すでに起動している可能性があるため、ブラウザだけ開きます。"
  if (-not $NoBrowser) { Start-Process $url }
  Start-Sleep -Seconds 4; exit
}
Write-Host "POTA早回りロガーを起動しました: $url"
Write-Host "このウィンドウを閉じるとロガーが止まります（記録したログは消えません）。"
if (-not $NoBrowser) { Start-Process $url }
$types = @{ '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'; '.css' = 'text/css; charset=utf-8';
            '.json' = 'application/json; charset=utf-8'; '.png' = 'image/png'; '.ico' = 'image/x-icon'; '.svg' = 'image/svg+xml' }
$base = $root.TrimEnd('\') + '\'
while ($l.IsListening) {
  $c = $l.GetContext()
  try {
    $p = [Uri]::UnescapeDataString($c.Request.Url.AbsolutePath).TrimStart('/')
    if ($p -eq '') { $p = 'index.html' }
    $f = [IO.Path]::GetFullPath((Join-Path $root $p))
    if ($f.StartsWith($base, [StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $f -PathType Leaf) -and $p -notmatch '\.(ps1|bat)$') {
      $b = [IO.File]::ReadAllBytes($f)
      $t = $types[[IO.Path]::GetExtension($f).ToLower()]
      $c.Response.ContentType = $(if ($t) { $t } else { 'application/octet-stream' })
      $c.Response.Headers['Cache-Control'] = 'no-cache'
      $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
  } catch { } finally { $c.Response.Close() }
}
