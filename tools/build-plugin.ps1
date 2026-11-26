# Builds one of our RED4ext plugins: src\<Name>\Main.cpp -> <Out>\<Name>.dll
# Needs MSVC Build Tools 2022 and the header-only RED4ext.SDK (MIT) at %USERPROFILE%\Tools\RED4ext.SDK-a34f0ad.
# Install: copy the DLL to <game>\red4ext\plugins\<Name>\ (game closed) and record it in installed\<Name>.txt.
param([Parameter(Mandatory)][ValidateSet('sdv_vram', 'sdv_prof', 'sdv_stall', 'sdv_savefix', 'sdv_barrier', 'sdv_loadfix')][string]$Name, [string]$Out = (Join-Path $env:TEMP 'sdv_build'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$sdk = "$env:USERPROFILE\Tools\RED4ext.SDK-a34f0ad"
$vc = 'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat'
New-Item -ItemType Directory -Force $Out | Out-Null
$dll = Join-Path $Out "$Name.dll"
Remove-Item $dll -ErrorAction SilentlyContinue          # never report a stale DLL as a fresh build
$libs = 'user32.lib'; if ($Name -eq 'sdv_vram') { $libs += ' dxgi.lib' }; if ($Name -eq 'sdv_stall') { $libs += ' psapi.lib' }; if ($Name -eq 'sdv_barrier') { $libs += ' dxguid.lib' }
$srcs = (Get-ChildItem (Join-Path $root "src\$Name") -Filter '*.cpp' | ForEach-Object { '"' + $_.FullName + '"' }) -join ' '   # every translation unit of the plugin
$cl = "cl /nologo /std:c++20 /EHsc /O2 /MD /LD /W3 /DWIN32_LEAN_AND_MEAN /DNOMINMAX /D_CRT_SECURE_NO_WARNINGS " +
      "/I`"$sdk\include`" $srcs /Fe:`"$dll`" /Fo:`"$Out\\`" /link /NOLOGO $libs"
$log = cmd /c "`"$vc`" >nul 2>nul && $cl 2>&1"
$log | Select-String -Pattern 'error|warning C'
if (-not (Test-Path $dll)) { throw "build failed: $Name" }
"built: $dll  sha256 $((Get-FileHash $dll).Hash.Substring(0,16))"
