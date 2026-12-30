# `ED4_XP.EXE` の解析結果

英雄伝説IV「朱紅い雫」。DEP・マニフェストなどの共通仕様は[タイトル間の差異と共通仕様](README.md)を参照。
**ED3 とは構成が根本的に異なり、** 実行ファイル名の置換のみによる設定の流用はできない。

## フォルダ構成

```
ED4_XP.EXE      933,888     ← 本体
ED4_ENV.EXE      61,440     ← 環境設定ツール（別プロセス）
ED4_XP.GDF      327,680
falcom.inf        3,412
DLLDV/                      ← 描画・入力・音声のドライバ DLL
LIB/                        ← データ (*.DAT) とムービー (*.AVI)
MIDI/
WAVEDV/                     ← BGM (*.WAV + *.POS)
```

## インポート

```
WINMM.dll     timeGetTime
KERNEL32.dll  CreateDirectoryA, SetCurrentDirectoryA, LoadLibraryA, ...
USER32.dll
GDI32.dll
ADVAPI32.dll  RegCreateKeyExA, RegSetValueExA, RegQueryValueExA, RegCloseKey
SHELL32.dll   SHGetSpecialFolderLocation, SHGetPathFromIDListA, SHGetMalloc
ole32.dll
```

**DirectDraw / DirectSound / DirectInput を一切 import していない。**

## `DLLDV\`（動的ロードされるドライバ）

`LoadLibraryA` で動的にロードする。実行ファイル内に埋め込まれている名前:

| DLL | 役割 | 色深度 | `DDRAW.dll` を import |
|---|---|---|---|
| `DLLDV\Full555` / `Full565` | 排他フルスクリーン描画 | 16bit (RGB555 / RGB565) | **する** |
| `DLLDV\Win555` / `Win565` | ウィンドウ描画 | 16bit (RGB555 / RGB565) | **する** |
| `DLLDV\DXSDev` | サウンド (DSOUND) | — | — |
| `DLLDV\DXIDev` | 入力 (DINPUT) | — | — |
| `DLLDV\DXWDev` | WAVE 再生 (WINMM) | — | — |
| `DLLDV\MIDIDev` | MIDI | — | — |
| `DLLDV\NBGMDev` | BGM なし | — | — |

設定への影響:

| 仕様 | 影響 |
|---|---|
| `DDRAW.dll` の呼び出し元は `DLLDV\` 配下の DLL | **DLL の検索ではプロセスの実行ファイルがあるフォルダが優先され**、呼び出し元 DLL の場所は影響しない → **置換用の `ddraw.dll` はゲームフォルダの直下に配置する**（`DLLDV\` 配下ではない） |
| 描画ドライバは 16bit サーフェスのみを扱う | **Windows 8 以降のデスクトップは 32bit 固定。** 16bit の画面モードを提供する仕組みが必要 |

## 描画解像度

`ED4_XP.EXE` 内に `push 480; push 640` の並びが複数存在。
→ **640x480 (4:3) 固定**（ED3 も同じ）。

## 設定の保存先（レジストリ）

**`HKEY_CURRENT_USER\SOFTWARE\FALCOM\ED4_XP`**（`push 0x80000001` = HKCU を確認）

| 値名 | 型 | 意味 |
|---|---|---|
| **`ScreenMode`** | DWORD | **`0`=ウィンドウ / `1`=フルスクリーン** |
| **`PixelFormat`** | DWORD | 下記 |
| **`FrameRate`** | DWORD | 下記。既定 `3` |
| `BGM` | DWORD | BGM デバイス (WAVE / MIDI / なし) |
| `BGMVolume` / `SEVolume` | DWORD | 音量 |
| `MessageWait` | DWORD | メッセージウェイト |
| `SaveNumber` | DWORD | 最後に使ったセーブ番号 |
| `EnableMovie` | DWORD | ムービー再生 |
| `EnablePad` / `EnableDirectInput` | DWORD | ジョイパッド / DirectInput |
| `EnableDirect3D` / `IgnoreDirect3D` | DWORD | Direct3D |
| `OnVideo` | DWORD | サーフェイス（ビデオ / システム） |
| `HardwareAcceleration` | DWORD | 2D アクセラレーション |

`ED4_ENV.EXE` のダイアログリソース（UTF-16LE）から抽出した選択肢:

| 設定 | 選択肢 |
|---|---|
| スクリーンモード | `ﾌﾙｽｸﾘｰﾝ` / `ｳｲﾝﾄﾞｳ` |
| サーフェイス | `ﾋﾞﾃﾞｵ` / `ｼｽﾃﾑ` |
| Direct3D | `ON` / `OFF` |
| フレームレート | `x1,x2,x4,Fix` |
| BGM デバイス | `WAVE,MIDI,なし` |

**設定はレジストリに保存され、セーブデータのフォルダには含まれない。**
→ ED3 と異なり、セーブ同期での除外指定は不要（[`config.yaml` への追加内容](../save-sync.md#configyaml-への追加内容)）。

### `ScreenMode` の分岐（`0x00491670`）

```
ScreenMode == 0  →  Win555 を試す → 失敗時は Win565
ScreenMode != 0  →  PixelFormat に従って Full555 / Full565
```

### `PixelFormat` の分岐（同じ関数）

```
bit1 (値 2) が立っている  →  明示指定。bit0 が 0 なら 555、1 なら 565
bit1 が 0                 →  自動探索。Full555 を試し、失敗時は Full565
```

`PixelFormat=3` で「565 を明示指定」。既定は `0` = 自動探索。

### `FrameRate` の分岐（`0x004a17ae` 付近）

読み込み時の既定値は `3`。内部の描画間引き係数への変換:

| `FrameRate` | 間引き係数 | 制御フラグ |
|---|---|---|
| `0` | 1 | ON |
| `1` | 2 | ON |
| `2` | 4 | ON |
| `3`（既定）以上 | 1 | **OFF** |

`3` のみ制御フラグが OFF になる。**フレームレート制限を解除する設定**とみられる。

> `0`〜`3` の各値が体感速度に与える影響は未確認。

## セーブデータの保存先

`falcom.inf` の定義:

```
MKDIR  %UserPath%ED4_XP
MKDIR  %UserPath%ED4_XP\SaveData
```

→ **`%APPDATA%\FALCOM\ED4_XP\SaveData`**（ファイル名はセーブ枠番号）

ED3 の `SAVEDATA` とは**大文字・小文字の表記が異なる。**
