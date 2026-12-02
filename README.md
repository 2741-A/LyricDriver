# LyricDriver - source

Source code for **LyricDriver - Music Player and In-Game Lyrics**, a music
player and lyric overlay mod for Phantom Blade Zero.

This repository contains the source files and a portable install package
(`LyricDriver-3.8.0.zip`). The package contains the compiled `LyricPlayer.exe`
and `PadState.exe`. It does **not** contain songs, lyrics, personal
configuration, profiles, logs, or third-party assets.

## Contents

- `main.lua` (repository root; installed as `Scripts/main.lua`) - UE4SS Lua
  mod, stock Mods Menu descriptor, bindings and automatic music logic.
- `Music/LyricPlayer.cs` - small .NET Framework 4.8 WPF media player.
- `Music/PadState.cs` - small .NET Framework 4.8 XInput state reader.
- `LyricDriver-3.8.0.zip` - portable install package; this is the same build
  as the Nexus upload.

## Build

Requirements:

- Windows 10 or Windows 11.
- .NET Framework 4.8 (the `csc.exe` compiler included with Windows is enough).
- No Visual Studio project is required.

From PowerShell in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

The script writes `build\LyricPlayer.exe` and `build\PadState.exe`.

Manual commands, if preferred:

```powershell
$fx = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$wpf = "$fx\WPF"

& "$fx\csc.exe" /nologo /target:winexe /platform:anycpu `
  /out:build\PadState.exe Music\PadState.cs

& "$fx\csc.exe" /nologo /target:winexe /platform:anycpu `
  /out:build\LyricPlayer.exe Music\LyricPlayer.cs `
  /lib:"$wpf" /lib:"$fx" `
  /r:PresentationCore.dll /r:PresentationFramework.dll `
  /r:WindowsBase.dll /r:System.Xaml.dll
```

## Runtime dependencies

The published mod requires these separately installed components. They are not
included in this source repository:

- UE4SS for Phantom Blade Zero (3.0.1 or 4.0.0).
- PBZ Mods Menu 1.1.1 (Nexus mods/149).
- PBZModsMenuBridge 0.3.1.

## Notes

- Songs are user-supplied. The mod reads `.lrc` files next to the audio; no
  songs or lyric files are included.
- The controller helper only reads XInput state. It does not intercept or
  consume game input.
- The lyric overlay may remain visible while the Mods Menu is open.
- The normal-heal low-HP clear uses a 500 ms recheck only while a low-HP state
  is active, because this UE4SS build does not provide a reliable ordinary-heal
  event.
- No third-party models, textures, songs, lyrics or other assets are included.
# LyricDriver - source

Source code for **LyricDriver - Music Player and In-Game Lyrics**, a music
player and lyric overlay mod for Phantom Blade Zero.

This repository contains source only. It does **not** contain songs, lyrics,
personal configuration, profiles, logs, or compiled binaries.

## Contents

- `main.lua` (repository root) - UE4SS Lua mod, stock Mods Menu descriptor,
  bindings and automatic music logic. In the installed mod this file is placed
  at `Scripts/main.lua`.
- `Music/LyricPlayer.cs` - small .NET Framework 4.8 WPF media player.
- `Music/PadState.cs` - small .NET Framework 4.8 XInput state reader.

## Build

Requirements:

- Windows 10 or Windows 11.
- .NET Framework 4.8 (the `csc.exe` compiler included with Windows is enough).
- No Visual Studio project is required.

From PowerShell in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

The script writes `build\LyricPlayer.exe` and `build\PadState.exe`.

Manual commands, if preferred:

```powershell
$fx = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$wpf = "$fx\WPF"

& "$fx\csc.exe" /nologo /target:winexe /platform:anycpu `
  /out:build\PadState.exe Music\PadState.cs

& "$fx\csc.exe" /nologo /target:winexe /platform:anycpu `
  /out:build\LyricPlayer.exe Music\LyricPlayer.cs `
  /lib:"$wpf" /lib:"$fx" `
  /r:PresentationCore.dll /r:PresentationFramework.dll `
  /r:WindowsBase.dll /r:System.Xaml.dll
```

## Runtime dependencies

The published mod requires these separately installed components. They are not
included in this source repository:

- UE4SS for Phantom Blade Zero (3.0.1 or 4.0.0).
- PBZ Mods Menu 1.1.1 (Nexus mods/149).
- PBZModsMenuBridge 0.3.1.

## Notes

- Songs are user-supplied. The mod reads `.lrc` files next to the audio; no
  songs or lyric files are included.
- The controller helper only reads XInput state. It does not intercept or
  consume game input.
- The lyric overlay may remain visible while the Mods Menu is open.
- The normal-heal low-HP clear uses a 500 ms recheck only while a low-HP state
  is active, because this UE4SS build does not provide a reliable ordinary-heal
  event.
- No third-party models, textures, songs, lyrics or other assets are included.
