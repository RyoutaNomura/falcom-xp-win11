# `ED4_XP.EXE` の解析結果

英雄伝説IV「朱紅い雫」。DEP・マニフェストなど 3 本に共通する仕様は[3 本の違いと共通事項](README.md)。
**ED3 とは構成が根本的に違う。** 実行ファイル名だけ変えた流用はできない。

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

## `DLLDV\` — 実行時にロードされるドライバ

`LoadLibraryA` で動的に読む。exe 内に埋め込まれている名前:

| DLL | 役割 | 色深度 | `DDRAW.dll` を import |
|---|---|---|---|
| `DLLDV\Full555` / `Full565` | 排他フルスクリーン描画 | 16bit (RGB555 / RGB565) | **する** |
| `DLLDV\Win555` / `Win565` | ウィンドウ描画 | 16bit (RGB555 / RGB565) | **する** |
| `DLLDV\DXSDev` | サウンド (DSOUND) | — | — |
| `DLLDV\DXIDev` | 入力 (DINPUT) | — | — |
| `DLLDV\DXWDev` | WAVE 再生 (WINMM) | — | — |
| `DLLDV\MIDIDev` | MIDI | — | — |
| `DLLDV\NBGMDev` | BGM 無し | — | — |

確定すること:

| 事実 | 帰結 |
|---|---|
| `DDRAW.dll` を呼ぶのは `DLLDV\` 配下の DLL | だが **DLL 検索順序は「プロセスの exe があるフォルダ」が最優先**。呼び出し元 DLL の場所は関係ない → **差し替え用の `ddraw.dll` はゲーム直下に置く**（`DLLDV\` の中ではない） |
| 描画ドライバは 16bit サーフェスしか扱わない | **Windows 8 以降のデスクトップは 32bit 固定。** 16bit を見せる仕組みが要る |

## 描画解像度

`ED4_XP.EXE` 内に `push 480; push 640` の並びが複数存在。
→ **640x480 (4:3) 固定**（ED3 も同じ）。

## 設定の保存先は**レジストリ**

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

**設定がレジストリにあり、セーブフォルダに入っていない。**
→ ED3 と違い、セーブ同期の除外指定は不要（[スクリプトが書き込む設定](../save-sync.md#スクリプトが書き込む設定)）。

### `ScreenMode` の分岐（`0x00491670`）

```
ScreenMode == 0  →  Win555 を試す → 失敗したら Win565
ScreenMode != 0  →  PixelFormat に従って Full555 / Full565
```

### `PixelFormat` の分岐（同じ関数）

```
bit1 (値 2) が立っている  →  明示指定。bit0 が 0 なら 555、1 なら 565
bit1 が 0                 →  自動探索。Full555 を試し、駄目なら Full565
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

`3` だけ制御フラグが下りる。**フレームレート制限を外す設定**と読める。

> 逆アセンブルから確定できるのはここまで。`0`〜`3` が体感速度にどう効くかは実際に試して決める。

## セーブデータの保存先

`falcom.inf` の定義:

```
MKDIR  %UserPath%ED4_XP
MKDIR  %UserPath%ED4_XP\SaveData
```

→ **`%APPDATA%\FALCOM\ED4_XP\SaveData`**（ファイル名はセーブ枠番号）

ED3 は `SAVEDATA`、ED4 は `SaveData`。**綴りが違う。**
