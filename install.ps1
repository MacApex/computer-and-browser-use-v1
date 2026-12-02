param(
  [switch]$IncludeAll
)

$ErrorActionPreference = "Stop"

$PluginName = "computer-and-browser-use-v1"
$RepoSlug = "MacApex/computer-and-browser-use-v1"
$TargetDir = Join-Path $env:USERPROFILE ".gemini\config\plugins\$PluginName"

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { "" }
$TempDir = $null

try {
  if ($ScriptDir -and (Test-Path (Join-Path $ScriptDir "plugin.json"))) {
    $SrcDir = $ScriptDir
  } else {
    $TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("$PluginName-install-" + [System.Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null
    $ZipPath = Join-Path $TempDir "repo.zip"
    Write-Host "Downloading $RepoSlug..."
    Invoke-WebRequest -Uri "https://github.com/$RepoSlug/archive/refs/heads/main.zip" -OutFile $ZipPath
    Expand-Archive -Path $ZipPath -DestinationPath $TempDir -Force
    $PluginJson = Get-ChildItem -Path $TempDir -Filter "plugin.json" -Recurse | Select-Object -First 1
    if (-not $PluginJson) { throw "Failed to locate plugin.json in downloaded archive." }
    $SrcDir = $PluginJson.Directory.FullName
  }

  Write-Host "Installing $PluginName to $TargetDir..."
  $PluginsRoot = Join-Path $env:USERPROFILE ".gemini\config\plugins"
  New-Item -ItemType Directory -Path $PluginsRoot -Force | Out-Null
  if (Test-Path $TargetDir) { Remove-Item -Path $TargetDir -Recurse -Force }
  New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null

  foreach ($item in @("plugin.json", "README.md", "assets", "rules", "skills", "install.sh", "install.ps1", "LICENSE")) {
    $srcPath = Join-Path $SrcDir $item
    if (Test-Path $srcPath) {
      Copy-Item -Path $srcPath -Destination $TargetDir -Recurse -Force
    }
  }

  $CuaCmd = Get-Command "cua-driver" -ErrorAction SilentlyContinue
  $CuaBin = if ($CuaCmd) { $CuaCmd.Source } else { $null }

  $BlenderMcpCmd = Get-Command "blender-mcp" -ErrorAction SilentlyContinue
  $BlenderMcpBin = if ($BlenderMcpCmd) { $BlenderMcpCmd.Source } else { $null }

  $ChromeProfile = Join-Path $env:USERPROFILE ".cache\chrome-devtools-mcp\chrome-profile"

  $Servers = [ordered]@{}

  if ($CuaBin -or $IncludeAll) {
    $Servers["cua-driver"] = [ordered]@{
      command = if ($CuaBin) { $CuaBin } else { "cua-driver" }
      args = @("mcp")
      env = @{}
    }
  }

  $Servers["chrome-devtools-mcp"] = [ordered]@{
    command = "npx"
    args = @(
      "-y",
      "chrome-devtools-mcp@latest",
      "--userDataDir=$ChromeProfile",
      "--backgroundNewPages",
      "--categoryExtensions"
    )
    env = @{}
  }

  if ($BlenderMcpBin -or $IncludeAll) {
    $Servers["blender-mcp"] = [ordered]@{
      command = if ($BlenderMcpBin) { $BlenderMcpBin } else { "blender-mcp" }
      args = @()
      env = @{}
    }
  }

  $McpConfig = [ordered]@{ mcpServers = $Servers }
  $McpConfig | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $TargetDir "mcp_config.json") -Encoding UTF8

  $AgyCmd = Get-Command "agy" -ErrorAction SilentlyContinue
  if ($AgyCmd) {
    & $AgyCmd.Source plugin validate $TargetDir
    & $AgyCmd.Source plugin enable $PluginName
  }

  Write-Host "Done! Restart Antigravity (or start a new session) to load $PluginName."
} finally {
  if ($TempDir -and (Test-Path $TempDir)) {
    Remove-Item -Path $TempDir -Recurse -Force -ErrorAction SilentlyContinue
  }
}
