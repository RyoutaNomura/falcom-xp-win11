# 設定リファレンス

セットアップスクリプトの変更対象、設定項目、および設定値の根拠を示す。

- 導入手順: [セットアップ手順](setup.md)
- 実行ファイルの内部仕様: [実行ファイルの解析結果](analysis/README.md)

## 構成要素

全タイトルが 640x480 の画面モードを前提としており、現行の Windows では起動の失敗やアスペクト比の崩れが発生する。
これを次の 2 つで解決する。

| 構成要素 | 役割 |
|---|---|
| **cnc-ddraw** | `ddraw.dll` を置き換え、ゲームの描画をウィンドウまたはフルスクリーンに拡大表示する |
| **互換性レイヤー** | Windows が実行ファイルごとに保持する互換設定。DPI スケーリングの制御と、ED4 の 16bit カラー対応に使用する |

## 変更対象

### ゲームフォルダ

| ファイル | 内容 |
|---|---|
| `ddraw.dll` / `Shaders\` / `ddraw.reference.ini` / `cnc-ddraw config.exe` | cnc-ddraw 一式。GitHub の最新 Release から取得する（配置済みの場合は取得しない） |
| `ddraw.window.ini` / `ddraw.fullscreen.ini` | 表示プロファイル 2 種（[設定項目](#ddrawini-の設定項目)） |
| `ddraw.ini` | `-Mode` で指定した側のコピー。cnc-ddraw が実際に読むファイル |
| `Use_Window.cmd` / `Use_Fullscreen.cmd` | プロファイルを `ddraw.ini` にコピーするバッチファイル |

### レジストリ

互換性レイヤーは、`HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers` に
実行ファイルのフルパスを値の名前として登録する。

| タイトル | 互換性レイヤー | ゲーム側設定 |
|---|---|---|
| **ED3** | `~ HIGHDPIAWARE` | — |
| **ED4** | `~ 16BITCOLOR HIGHDPIAWARE` | `HKCU\SOFTWARE\FALCOM\ED4_XP` の `EnableDirect3D` を `0` に設定する。`ScreenMode` は `-GameScreenMode` の指定時のみ変更する |
| **ED5** | `~ HIGHDPIAWARE` | `HKCU\SOFTWARE\FALCOM\ED5_XP` の `Surface` を、`-GameSurface` の指定時のみ変更する |

### Shiori Cloud のゲーム定義

`%APPDATA%\shiori-cloud\games\` に、タイトルごとに 1 ファイルを作成する。登録済みの場合は変更しない
（`-ReplaceGameDef` の指定時のみ書き直す）。

| 内容 | 対象 |
|---|---|
| ID・ゲーム名・実行ファイル・セーブデータの保存先 | 全タイトル |
| `ED3_CFG.INI` の除外指定 | ED3 |

詳細は[ゲーム定義](save-sync.md#ゲーム定義)を参照。Shiori Cloud の `config.yaml` と、ludusavi の設定は変更しない。

### 変更対象外

- **ゲーム本体のファイル**（`*.EXE` / `*.DAT` / `DLLDV\` など）
- **ED3 のゲーム内設定**（`ED3_CFG.INI`）
- **ED4 の音量 / `FrameRate` / メッセージウェイト**、および既定では `ScreenMode`
- **ED5 の音量 / `Frame` / `BGM` / `Flip`**、および既定では `Surface`
- **Playnite の設定** — 登録用の引数の表示とクリップボードへのコピーのみ行う。登録は手動

既存ファイルの変更前に `*.bak` を作成する（作成済みの場合は上書きしない。ゲーム定義のみ、日時付きの名前で毎回作成する）。
`-WhatIfOnly` / `-VerifyOnly` の指定時は、ファイル・レジストリ・ネットワーク・
クリップボードのいずれも操作しない。

## cnc-ddraw

配布元: <https://github.com/FunkyFr3sh/cnc-ddraw>（GPL、作者 FunkyFr3sh）

**`ddraw.dll` は、全タイトルでゲームフォルダの直下に配置する。** ED4 で `DDRAW.dll` を呼び出すのは `DLLDV\` 配下の DLL だが、
DLL の検索ではプロセスの実行ファイルがあるフォルダが優先されるため、`DLLDV\` への配置は不要
（[ED4 のドライバ](analysis/ed4.md#dlldv動的ロードされるドライバ)）。
ED3 / ED5 では、実行ファイル自身が `DDRAW.dll` を呼び出す。

**ED5 では事実上の必須条件。** ED5 が要求する 8bit (256色) の画面モードは、
Windows 8 以降のデスクトップに存在しない
（[ED5 の画面モード](analysis/ed5.md#画面モード)）。

> `cnc-ddraw config.exe` での設定変更は推奨しない。保存時に `ddraw.ini` が書き換えられ、
> スクリプトが生成するプロファイルと内容が一致しなくなる。

## `ddraw.ini` の設定項目

`ddraw.ini` には次のキーのみを出力し、それ以外は cnc-ddraw の既定値を使用する。
出力するキーを最小限にすることで、cnc-ddraw の更新に追従しやすくする。

| キー | cnc-ddraw の既定 | ウィンドウ | フルスクリーン | 詳細 |
|---|---|---|---|---|
| `windowed` | `false` | `true` | `true` | — |
| `fullscreen` | `false` | `false` | **`true`** | — |
| `border` | `true` | `true` | **`false`** | — |
| `resizable` | `true` | `true` | `false` | — |
| `width` × `height` | 0 × 0 | **作業領域に収まる最大の 4:3** | 0 × 0 | [ウィンドウサイズ](#ウィンドウサイズ) |
| `posX` / `posY` | — | `-32000`（画面中央） | `-32000` | — |
| `maintas` | `false` | **`true`** | **`true`** | [アスペクト比の維持](#アスペクト比の維持) |
| `aspect_ratio` | （なし） | **`4:3`** | **`4:3`** | [アスペクト比の維持](#アスペクト比の維持) |
| `nonexclusive` | `true` | `true` | `true` | [アスペクト比の維持](#アスペクト比の維持) |
| `boxing` | `false` | `false` | `false` | [スケーリング品質](#スケーリング品質任意) |
| `adjmouse` | **`true`** | **`false`** | **`false`** | [マウス制御](#マウス制御) |
| `devmode` | `false` | `false` | `false` | [マウス制御](#マウス制御) |
| `noactivateapp` | `false` | **`true`** | **`true`** | [非アクティブ時の音声](#非アクティブ時の音声) |
| `savesettings` | **`1`** | **`0`** | **`0`** | [終了時の設定保存](#終了時の設定保存) |

### アスペクト比の維持

全タイトルの描画解像度は 640x480（4:3）。**アスペクト比が崩れる要因は 2 つあり、両方への対策が必要。**

| 要因 | 対策 |
|---|---|
| **DPI スケーリングが 100% 以外**である | [互換性レイヤー](#互換性レイヤー)の `HIGHDPIAWARE` |
| **ゲームが排他フルスクリーンで画面モードを 640x480 に切り替える。** 拡大処理が cnc-ddraw ではなく **GPU / パネル側**で行われ、`maintas` と `aspect_ratio` が適用されない | `nonexclusive=true` |

`maintas` はアスペクト比の維持を有効にする設定で、比率は指定しない。
`maintas` のみでは維持されない場合があるため、`aspect_ratio=4:3` で比率を明示する。

### ウィンドウサイズ

**cnc-ddraw は、画面の作業領域に収まらないウィンドウを画面サイズまで縮小する。**
枠とタイトルバーを含めて収まらないサイズを指定すると、ウィンドウが画面全体に広がり、
フルスクリーン表示と区別できなくなる。

既定の `1440x1080` は、1080p の画面では枠を含めると収まらない。
スクリプトは実行時に作業領域と枠の高さを取得し、収まる最大の 4:3 サイズに調整する
（`-NoAutoFit` で無効化）。

### マウス制御

対象タイトルはキーボード / ゲームパッドで操作するため、cnc-ddraw によるカーソル制御を無効にする。
`adjmouse` は既定値が `true` のため、明示的に `false` を指定する。

カーソルの拘束が解消しない場合は、cnc-ddraw の `lock_mouse_top_left` と
`hook_peekmessage` を検証する（いずれも既定値は `false`。スクリプトは出力しない）。

### 非アクティブ時の音声

古い DirectSound アプリは、非アクティブ化のメッセージでサウンドバッファを解放し、
アクティブ化のメッセージで再作成する実装が多い。ウィンドウモードでは
この処理が想定どおりに行われず、バッファが解放されたまま再作成されない場合がある。

`noactivateapp=true` で `WM_ACTIVATEAPP` / `WM_NCACTIVATE` をゲームに通知しないことで、この処理を回避する。
リファレンス ini の記述は "Hide WM_ACTIVATEAPP and WM_NCACTIVATE messages to prevent problems on alt+tab"。

### 終了時の設定保存

`savesettings` が既定値の `1` の場合、ゲーム終了時に cnc-ddraw が `ddraw.ini` を上書きする。
プロファイルの内容を維持するため、`0` を指定する。

### スケーリング品質（任意）

`shader=` にシェーダのパスを指定する。既定値は `Shaders\interpolation\catmull-rom-bilinear.glsl` で、
スクリプトは出力しない。

| 用途 | パス |
|---|---|
| 補間なし | `Shaders\nearest-neighbor.glsl` |
| ドット絵向け | `Shaders\xbr\xbr-lv2-noblend.glsl` |
| ドット絵向け（高品質） | `Shaders\xbrz\xbrz-freescale-multipass.glsl` |
| CRT エミュレーション | `Shaders\crt\crt-lottes-fast-no-warp-bilinear.glsl` |
| シャープネス補正 | `Shaders\sharpen\rca-sharpen.glsl` |

拡大率が整数でない環境（1080p では 2.25 倍）では、`nearest-neighbor` を使用するとドットの大きさが不均一になる。
`boxing=true` で整数倍に固定する（1080p では 1280x960）か、補間を行うシェーダを使用する。

## 互換性レイヤー

| レイヤー | 設定 | 説明 |
|---|---|---|
| `HIGHDPIAWARE` | **全タイトルで必須** | スケーリングが 100% 以外のとき、DPI 非対応アプリから見た画面比率がずれる。スケーリングをアプリケーション側の処理に切り替えて防止する |
| **`16BITCOLOR`** | **ED4 のみ必須** | [詳細](#16bitcolored4-のみ) |
| **`WINXPSP3`** | **非推奨** | Playnite 経由で起動できなくなる（[詳細](#winxpsp3非推奨)） |
| `RUNASINVOKER` | 不要 | `WINXPSP3` による昇格要求を抑止できない |
| `DWM8And16BitMitigation` / `640X480` | 不要 | — |

### `16BITCOLOR`（ED4 のみ）

ED4 の描画ドライバは 16bit (RGB565 / RGB555) サーフェスのみを扱う
（[ED4 のドライバ](analysis/ed4.md#dlldv動的ロードされるドライバ)）。
Windows 8 以降のデスクトップは 32bit 固定のため、簡易カラーモード「16 ビット (65536) カラー」を
設定しない場合は**起動しない**。

ED3 / ED5 は、実行ファイル自身が `DDRAW.dll` を呼び出すため不要。ED5 が要求する色深度は 8bit であり、16bit の指定は該当しない。

### `WINXPSP3`（非推奨）

**`WINXPSP3` は UAC 昇格を誘発する。** `shiori-cloudw.exe` はゲームを `CreateProcess` で
起動するが、`CreateProcess` は昇格に対応しないため、Playnite 経由の起動が次のエラーで失敗する。

```
Game failed to launch.
エラー： 要求された操作には管理者特権が必要です。 (os error 740)
```

「管理者として実行」を設定した場合も、同じ理由で起動に失敗する。

実行ファイル自身は昇格を要求しない（[共通仕様](analysis/README.md#共通仕様)）ため、
昇格が発生する場合の原因は互換性レイヤーにある。cnc-ddraw の導入後は、OS の互換モードは不要。

### 設定が反映されない場合

- **HKLM も確認する。** HKLM のエントリは HKCU より優先される。
  古い形式（`~` 始まりでない）のエントリが残っている場合がある。削除には管理者権限が必要。
- **環境変数 `__COMPAT_LAYER` を渡すランチャーを使用する場合**、この環境変数はレジストリの値を**上書き**する。
  追加ではないため、必要なレイヤーをすべて列挙する。

## ゲーム側設定

### ED4: `ScreenMode`

cnc-ddraw の一般的な案内は「ゲーム側をフルスクリーンにする」だが、
**ED4 は `ScreenMode=1`（フルスクリーン）では起動しない。`0`（ウィンドウ）を設定する。**

| 値 | 読み込まれる DLL | 挙動 |
|---|---|---|
| `1` | `Full555` / `Full565` | 排他モード取得 + 画面モードを 640x480x16 に変更 + ページフリップ。`16BITCOLOR` と cnc-ddraw のエミュレーションが重複すると失敗する |
| **`0`** | `Win555` / `Win565` | **ウィンドウ描画のみ。cnc-ddraw で処理できる** |

（[`ScreenMode` の分岐](analysis/ed4.md#screenmode-の分岐)）

**`ScreenMode=0` でも、フルスクリーン表示は可能。** 実際の表示モードはゲーム側の画面モードとは独立しており、
`ddraw.ini` で決まる。描画を行う `Win565.dll` が読み込む `DDRAW.dll` も cnc-ddraw であるため。

スクリプトは、既定（`-GameScreenMode keep`）ではこの値を**変更しない**。既存の設定を
暗黙に上書きしないという[設計原則](../CONTRIBUTING.md#22-既存の設定を暗黙に上書きしない)による。
変更する場合は `-GameScreenMode window` を指定する。

### ED4: `EnableDirect3D`

**`0`（OFF）を設定する。** cnc-ddraw が実装するのは DirectDraw のみで、Direct3D には対応しない。
ON の場合、描画が cnc-ddraw を経由しない。

その他の値は [ED4 の設定一覧](analysis/ed4.md#設定の保存先)。

### ED5: `Surface`

既定では変更しない。描画に異常がある場合の代替設定として、`-GameSurface main`（メインメモリ）を指定できる。

**ED5 には、ED4 の `ScreenMode` や `EnableDirect3D` に相当する設定がない。** `ED5_XP.EXE` は常に
排他フルスクリーンを要求するため、ウィンドウ表示は cnc-ddraw の設定
（`nonexclusive=true` + `windowed=true`）のみで実現する。

その他の値は [ED5 の設定一覧](analysis/ed5.md#設定の保存先)。

## 参考資料

- [cnc-ddraw](https://github.com/FunkyFr3sh/cnc-ddraw) — 全設定は同梱の `ddraw.reference.ini`
