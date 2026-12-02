$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$fx = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$wpf = Join-Path $fx 'WPF'
$csc = Join-Path $fx 'csc.exe'
$out = Join-Path $root 'build'

if (-not (Test-Path $csc)) {
    throw "csc.exe not found: $csc"
}

New-Item -ItemType Directory -Force -Path $out | Out-Null

& $csc /nologo /target:winexe /platform:anycpu `
    "/out:$out\PadState.exe" `
    (Join-Path $root 'Music\PadState.cs')
if ($LASTEXITCODE -ne 0) { throw "PadState build failed: $LASTEXITCODE" }

& $csc /nologo /target:winexe /platform:anycpu `
    "/out:$out\LyricPlayer.exe" `
    (Join-Path $root 'Music\LyricPlayer.cs') `
    "/lib:$wpf" "/lib:$fx" `
    /r:PresentationCore.dll /r:PresentationFramework.dll `
    /r:WindowsBase.dll /r:System.Xaml.dll
if ($LASTEXITCODE -ne 0) { throw "LyricPlayer build failed: $LASTEXITCODE" }

Get-ChildItem $out | Select-Object Name, Length
