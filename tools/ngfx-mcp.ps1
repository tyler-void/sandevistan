<#
  Minimal client for NVIDIA's Nsight Graphics MCP server (Workflow profile, Streamable HTTP on 127.0.0.1:7661), so a GPU
  Trace can be queried from scripts. Start the server first:
    & '<Nsight>\host\windows-desktop-nomad-x64\ngfx-mcp.exe' --profile workflow --transport http
  Usage (one call per invocation; the session id is kept in $env:TEMP\ngfx-mcp-session.txt):
    .\ngfx-mcp.ps1 -Init
    .\ngfx-mcp.ps1 -Tool ngfx_open_artifact -Arguments @{ path = 'C:\...\x.ngfx-gputrace' }
    .\ngfx-mcp.ps1 -Tool ngfx_describe_artifact -Arguments @{ artifactId = '...' }
  Prints the tool result's text content (JSON). Docs: <Nsight>\host\windows-desktop-nomad-x64\docs\ngfx-mcp\.
#>
param([switch]$Init, [switch]$ListTools, [string]$Tool, [hashtable]$Arguments = @{}, [string]$Url = 'http://127.0.0.1:7661/mcp', [int]$Depth = 20)
$ErrorActionPreference = 'Stop'
$sessFile = Join-Path $env:TEMP 'ngfx-mcp-session.txt'
$verFile = Join-Path $env:TEMP 'ngfx-mcp-protocol.txt'
$script:proto = if (Test-Path $verFile) { (Get-Content $verFile -Raw).Trim() } else { '2025-06-18' }
$script:id = [int](Get-Random -Maximum 100000)
function Send-Rpc([string]$method, $params, [switch]$Notify) {
  $body = @{ jsonrpc = '2.0'; method = $method }
  if ($params -ne $null) { $body.params = $params }
  if (-not $Notify) { $script:id++; $body.id = $script:id }
  $h = @{ 'Accept' = 'application/json, text/event-stream'; 'MCP-Protocol-Version' = $script:proto }
  if (Test-Path $sessFile) { $h['Mcp-Session-Id'] = (Get-Content $sessFile -Raw).Trim() }
  $r = Invoke-WebRequest -Uri $Url -Method Post -Headers $h -ContentType 'application/json' -Body ($body | ConvertTo-Json -Depth $Depth -Compress) -UseBasicParsing
  $sid = $r.Headers['Mcp-Session-Id']; if ($sid) { Set-Content $sessFile $sid }
  if ($Notify) { return $null }
  $txt = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
  if ($r.Headers['Content-Type'] -match 'event-stream') {
    $data = ($txt -split "`n" | Where-Object { $_ -like 'data:*' } | ForEach-Object { $_.Substring(5).Trim() }) | Select-Object -Last 1
    $txt = $data
  }
  $txt | ConvertFrom-Json
}
if ($Init) {
  Remove-Item $sessFile, $verFile -ErrorAction SilentlyContinue
  $res = Send-Rpc 'initialize' @{ protocolVersion = '2025-06-18'; capabilities = @{}; clientInfo = @{ name = 'sandevistan-ngfx-client'; version = '0.1' } }
  Send-Rpc 'notifications/initialized' $null -Notify | Out-Null
  if ($res.result.protocolVersion) { Set-Content $verFile $res.result.protocolVersion }
  if ($res.error) { "initialize error $($res.error.code): $($res.error.message)"; return }
  "server: $($res.result.serverInfo.name) $($res.result.serverInfo.version), protocol $($res.result.protocolVersion)"
  return
}
if ($ListTools) { (Send-Rpc 'tools/list' @{}).result.tools | ForEach-Object { "$($_.name): $($_.description.Split("`n")[0])" }; return }
$res = Send-Rpc 'tools/call' @{ name = $Tool; arguments = $Arguments }
if ($res.error) { "RPC error $($res.error.code): $($res.error.message)"; return }
foreach ($c in $res.result.content) { if ($c.type -eq 'text') { $c.text } }
if ($res.result.isError) { 'TOOL REPORTED AN ERROR' }
