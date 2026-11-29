$
ErrorActionPreference = "Stop"

# Build Quiddre Flash (native) into a single small exe.
# Usage:  pwsh -File build.ps1

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

# The repo carries source only, so a fresh clone has no binary icon.
# tools\make_icon.py redraws it from the same geometry used by src/ui.cpp.
if (-not (Test-Path "$Root\res\app.ico")) {
    if (Test-Path "$Root\tools\make_icon.py") {
        python "$Root\tools\make_icon.py" "$Root\res\app.ico"
        if (-not (Test-Path "$Root\res\app.ico")) { throw "icon generation failed" }
    } else {
        throw "missing res\app.ico and tools\make_icon.py"
    }
}

$VcVars = "D:\VSBuildTools\VC\Auxiliary\Build\vcvars64.bat"
if (-not (Test-Path $VcVars)) {
    $found = Get-ChildItem "D:\VSBuildTools" -Recurse -Filter vcvars64.bat -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
    if ($found) { $VcVars = $found }
    else { throw "vcvars64.bat not found; install VS Build Tools with the C++ workload" }
}

New-Item -ItemType Directory -Force -Path "$Root\build", "$Root\dist" | Out-Null

$Script = @"
@echo off
call "$VcVars" >nul
if errorlevel 1 exit /b 1
rc /nologo /fo "build\app.res" "res\app.rc"
if errorlevel 1 exit /b 1
cl /nologo /O2 /MT /GL /std:c++20 /utf-8 /EHsc /W3 /DUNICODE /D_UNICODE ^
   /Fo"build\\" /Fd"build\\" ^
   src\main.cpp src\ui.cpp src\device.cpp build\app.res ^
   /Fe:"dist\QuiddreFlash.exe" ^
   /link /SUBSYSTEM:WINDOWS /ENTRY:wWinMainCRTStartup ^
   /OPT:REF /OPT:ICF /LTCG ^
   d2d1.lib dwrite.lib setupapi.lib dwmapi.lib user32.lib gdi32.lib ole32.lib
exit /b %errorlevel%
"@

Set-Content -Path "$Root\build_temp.bat" -Value $Script -Encoding ASCII
cmd /c "$Root\build_temp.bat"
$code = $LASTEXITCODE
Remove-Item "$Root\build_temp.bat" -ErrorAction SilentlyContinue

if ($code -ne 0) { throw "build failed with exit code $code" }

$exe = Join-Path $Root "dist\QuiddreFlash.exe"
$kb = [math]::Round((Get-Item $exe).Length / 1KB, 1)
Write-Output "Built: $kb KB"
