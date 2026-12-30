# セットアップ — 必要な作業・設定

[解析結果](analysis/README.md)から導かれる、実際にやること。各項目に**根拠**を付けてある。

| | |
|---|---|
| [スクリプトが設定する内容](#スクリプトが設定する内容) | 何をどこに書き込むかの一覧。まずここ |
| [1. cnc-ddraw を置く](#1-cnc-ddraw-を置く) | [2. `ddraw.ini` の値の理由](#2-ddrawini-の値の理由) |
| [3. 互換性レイヤー](#3-互換性レイヤー) | [4. ゲーム側の設定](#4-ゲーム側の設定) |
| [5. 進行速度](#5-進行速度) | [6. 元に戻す](#6-元に戻す) |
| [7. 参考](#7-参考) | |

セーブ同期は [save-sync.md](save-sync.md)、ゲームパッドは [gamepad.md](gamepad.md)、
うまく動かないときは [troubleshooting.md](troubleshooting.md)。

---

## スクリプトが設定する内容

### ゲームフォルダに置くもの

| ファイル | 内容 |
|---|---|
| `ddraw.dll` / `Shaders\` / `ddraw.reference.ini` / `cnc-ddraw config.exe` | cnc-ddraw 一式。GitHub の最新 Release から取得する（既にあれば何もしない） |
| `ddraw.window.ini` / `ddraw.fullscreen.ini` | 表示プロファイル2種（値は下表） |
| `ddraw.ini` | `-Mode` で指定した側のコピー。cnc-ddraw が実際に読むファイル |
| `Use_Window.cmd` / `Use_Fullscreen.cmd` | プロファイルを `ddraw.ini` にコピーするだけのバッチ |

### `ddraw.ini` に書く値

**既定値から変える必要があるキーだけを書く。** それ以外は cnc-ddraw の既定のまま。
明示する値が少ないほど、cnc-ddraw が更新されたときの追従が楽になる。

| キー | cnc-ddraw の既定 | window | fullscreen |
|---|---|---|---|
| `windowed` | `false` | `true` | `true` |
| `fullscreen` | `false` | `false` | **`true`** |
| `border` | `true` | `true` | **`false`** |
| `resizable` | `true` | `true` | `false` |
| `width` × `height` | 0 × 0 | **作業領域に収まる最大の 4:3** | 0 × 0 |
| `posX` / `posY` | — | `-32000`（画面中央） | `-32000` |
| `maintas` | `false` | **`true`** | **`true`** |
| `aspect_ratio` | （なし） | **`4:3`** | **`4:3`** |
| `nonexclusive` | `true` | `true` | `true` |
| `boxing` | `false` | `false` | `false` |
| `adjmouse` | **`true`** | **`false`** | **`false`** |
| `devmode` | `false` | `false` | `false` |
| `noactivateapp` | `false` | **`true`** | **`true`** |
| `savesettings` | **`1`** | **`0`** | **`0`** |

### レジストリ

| キー / 値 | 設定値 | 対象 |
|---|---|---|
| `HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers` の `"<exe のフルパス>"` | `~ HIGHDPIAWARE` | ED3 |
| 同上 | `~ 16BITCOLOR HIGHDPIAWARE` | ED4 |
| `HKCU\SOFTWARE\FALCOM\ED4_XP` の `EnableDirect3D` | `0` | ED4 |
| `HKCU\SOFTWARE\FALCOM\ED4_XP` の `ScreenMode` | **書き換えない**（`-GameScreenMode` で明示したときだけ） | ED4 |
| `HKCU\SOFTWARE\FALCOM\ED5_XP` の `Surface` | **書き換えない**（`-GameSurface` で明示したときだけ） | ED5 |

### ludusavi の `config.yaml`

| 追加する内容 | 対象 |
|---|---|
| `customGames` にエントリ1件（セーブフォルダを `<winAppData>` 相対で指定） | 全タイトル |
| `backup.toggledPaths` に `ED3_CFG.INI` の除外を1行 | ED3 |

`config.yaml` が無ければこの項目は警告を出して飛ばす。表示まわりの設定は最後まで行われる。

### 触らないもの

- **ゲーム本体のファイル**（`*.EXE` / `*.DAT` / `DLLDV\` など）
- **ED3 のゲーム内設定**（`ED3_CFG.INI`）
- **ED4 の音量 / `FrameRate` / メッセージウェイト**、および既定では `ScreenMode`
- **ED5 の音量 / `Frame` / `BGM` / `Flip`**、および既定では `Surface`
- **Playnite の設定** — 登録に使う引数を表示してクリップボードにコピーするだけ。登録は手動

既存のファイルを書き換える前に `*.bak` を1つ作る（既にあれば上書きしない）。
`-WhatIfOnly` / `-VerifyOnly` を付けると、ファイル・レジストリ・ネットワーク・
クリップボードのいずれにも触れない。

---

## 1. cnc-ddraw を置く

`ddraw.dll` をゲームフォルダに置くだけで、640x480 の DirectDraw 描画を
ウィンドウ表示 + アップスケーリングに差し替えられる。

配布元: <https://github.com/FunkyFr3sh/cnc-ddraw>（GPL、作者 FunkyFr3sh）

**置き場所は ED3 / ED4 / ED5 とも「ゲーム直下」。** `DLLDV\` の中ではない。

> **根拠**: ED4 で `DDRAW.dll` を呼ぶのは `DLLDV\Full565.dll` などだが、DLL 検索順序は
> 「プロセスの exe があるフォルダ」が最優先で、呼び出し元 DLL の場所は関係ない
> （[analysis/ed4](analysis/ed4.md)）。
> ED3 / ED5 は exe 自身が `DDRAW.dll` を import するので、そもそも迷う余地がない
> （[analysis/ed5](analysis/ed5.md)）。

> **ED5 では cnc-ddraw が事実上の必須条件。** ED5 が要求する 8bit (256色) の画面モードは
> Windows 8 以降のデスクトップに存在しない（[analysis/ed5](analysis/ed5.md#画面モード--640x480--8bit-256色-の排他フルスクリーン固定)）。

> `cnc-ddraw config.exe` は使わないほうが無難。保存すると `ddraw.ini` を書き換えるので、
> スクリプトが生成するプロファイルとの二重管理になる。

---

## 2. `ddraw.ini` の値の理由

値そのものは[上の表](#ddrawini-に書く値)。ここでは既定から変えている理由を書く。

### 2.1 アスペクト比 — `maintas` + `aspect_ratio` + `nonexclusive`

描画は 640x480 = 4:3（[analysis/ed4](analysis/ed4.md#描画解像度)）。
**画面が横に伸びる経路は2つあり、どちらも塞ぐ必要がある。**

| 経路 | 対策 |
|---|---|
| **DPI スケーリングが 100% 以外**のとき | 互換性レイヤーの `HIGHDPIAWARE`（[3](#3-互換性レイヤー)） |
| **ゲームが排他フルスクリーンで画面モードを 640x480 に切り替える**と、拡大するのは cnc-ddraw ではなく **GPU / パネル側**になり、`maintas` も `aspect_ratio` も一切効かない | `nonexclusive=true` |

`maintas` はアスペクト比の維持を有効にするだけで、比率そのものは指定しない。
`maintas` だけでは維持されないことがあるため、`aspect_ratio=4:3` で比率を明示する。

```ini
maintas=true
aspect_ratio=4:3
nonexclusive=true
```

### 2.2 ウィンドウサイズ — 作業領域に収まること

**cnc-ddraw は、画面の作業領域に収まらないウィンドウを画面サイズまで縮める。**
枠と表題バーを含めて収まらないサイズを指定すると、画面いっぱいの窓になり、
フルスクリーンと見分けがつかなくなる。

既定の `1440x1080` は 1080p では枠込みで収まらない。
スクリプトは実行時に作業領域と枠の高さを測り、収まる最大の 4:3 サイズに調整する
（`-NoAutoFit` で無効化）。

### 2.3 マウス

このシリーズはキーボード / ジョイパッド操作なので、cnc-ddraw にカーソルを触らせない。
`adjmouse` は既定が `true` なので、明示的に切らないと有効になる。

それでもカーソルを掴まれる場合、cnc-ddraw 側に `lock_mouse_top_left` と
`hook_peekmessage` がある（どちらも既定 `false`。スクリプトは書き出さない）。

### 2.4 `noactivateapp=true`

古い DirectSound アプリは非アクティブ化のメッセージでサウンドバッファを解放し、
アクティブ化のメッセージで作り直す作りになっていることが多い。ウィンドウモードで動かすと
このやり取りが本来の想定と食い違い、解放だけされて再作成されない状態に落ちる。

`WM_ACTIVATEAPP` / `WM_NCACTIVATE` をゲームから隠せば、その分岐に入らない。
リファレンス ini の記述は "Hide WM_ACTIVATEAPP and WM_NCACTIVATE messages to prevent problems on alt+tab"。

### 2.5 `savesettings=0`

既定の `1` だと、ゲーム終了時に cnc-ddraw が `ddraw.ini` を書き戻す。
プロファイルを設定の正本にするため `0` にする。

### 2.6 拡大品質（任意）

`shader=` にシェーダのパスを指定する。既定は `Shaders\interpolation\catmull-rom-bilinear.glsl`。
スクリプトは指定していない（既定のまま）。

| 用途 | パス |
|---|---|
| くっきり（にじみなし） | `Shaders\nearest-neighbor.glsl` |
| ドット絵向け | `Shaders\xbr\xbr-lv2-noblend.glsl` |
| ドット絵向け（高品質） | `Shaders\xbrz\xbrz-freescale-multipass.glsl` |
| ブラウン管風 | `Shaders\crt\crt-lottes-fast-no-warp-bilinear.glsl` |
| シャープネス補正 | `Shaders\sharpen\rca-sharpen.glsl` |

拡大率が整数にならない環境（1080p では 2.25 倍）では `nearest-neighbor` だとドットが不揃いに見える。
`boxing=true` で整数倍に固定するか（1080p なら 1280x960）、シェーダで補間する。

---

## 3. 互換性レイヤー

| レイヤー | 判定 | 根拠 |
|---|---|---|
| `HIGHDPIAWARE` | ✅ **全タイトルに必要** | スケーリングが 100% 以外のとき、DPI 非対応アプリから見た画面比率がずれる。スケーリングをアプリ側に任せて防ぐ |
| **`16BITCOLOR`** | ✅ **ED4 に必須 / ED3・ED5 には当てない** | ED4 の描画ドライバは 16bit (RGB565 / RGB555) サーフェスしか扱わない（[analysis/ed4](analysis/ed4.md#dlldv--実行時にロードされるドライバ)）。Windows 8 以降のデスクトップは 32bit 固定なので、簡易カラーモード「16 ビット (65536) カラー」を当てないと**起動しない**。ED3 / ED5 は自身が `DDRAW.dll` を import しており不要。**ED5 が要求するのはそもそも 8bit** で、16bit のシムは的外れ（[analysis/ed5](analysis/ed5.md)） |
| **`WINXPSP3`** | ❌ **入れない** | 下記 |
| `RUNASINVOKER` | ❌ 不要 | `WINXPSP3` が誘発する昇格を打ち消せない |
| `DWM8And16BitMitigation` / `640X480` | ❌ 不要 | — |

### 3.1 `WINXPSP3` を入れてはいけない理由

**`WINXPSP3` は UAC 昇格を誘発する。** そして `ludusavi wrap` はゲームを `CreateProcess` で
起動するが、`CreateProcess` は昇格できない。結果、Playnite 経由の起動が次のエラーで失敗する。

```
Game failed to launch.
エラー： 要求された操作には管理者特権が必要です。 (os error 740)
```

実行ファイル自身はマニフェストを持たず、ファイル名もインストーラ検出に引っかからない
（[analysis](analysis/README.md#共通事項)）ので、昇格の原因はここにしかない。
**cnc-ddraw を導入すれば互換モード自体が不要。**

### 3.2 期待どおりにならないとき

> **HKLM も確認すること。** HKLM のエントリは HKCU より優先される。
> 古い形式（`~` 始まりでない）のエントリが残っていることがある。削除には管理者権限が要る。

> `__COMPAT_LAYER` 環境変数を渡すランチャーを噛ませている場合、この環境変数は
> レジストリの値を**上書き**する。**必要なレイヤーを全部列挙し直すこと**（追加ではない）。

---

## 4. ゲーム側の設定

### 4.1 ED4 — レジストリ `HKCU\SOFTWARE\FALCOM\ED4_XP`

| 値 | 設定値 | 根拠 |
|---|---|---|
| **`ScreenMode`** | **`0`（ウィンドウ）** | 下記 |
| **`EnableDirect3D`** | **`0`（OFF）** | cnc-ddraw は DirectDraw のみを実装していて Direct3D を持たない。ON だと cnc-ddraw を経由しない描画になる |

`ED4_ENV.EXE`（環境設定）からも同じ値を設定できる。値の一覧は
[analysis/ed4](analysis/ed4.md#設定の保存先はレジストリ)。

#### `ScreenMode` は `0`（ウィンドウ）

cnc-ddraw の一般的な案内は「ゲーム側をフルスクリーンにする」だが、
**ED4 は `ScreenMode=1` では起動しない。**

**根拠**（[analysis の `ScreenMode` の分岐](analysis/ed4.md#screenmode-の分岐0x00491670)）:

| 値 | 読み込まれる DLL | 挙動 |
|---|---|---|
| `1` | `Full555` / `Full565` | 排他モード取得 + 画面モードを 640x480x16 に変更 + ページフリップ。`16BITCOLOR` シムと cnc-ddraw のエミュレーションが二重にかかると通らない |
| **`0`** | `Win555` / `Win565` | **単純なウィンドウ blit。cnc-ddraw が素直に受けられる** |

**`ScreenMode=0` でも cnc-ddraw は効く。** 描画するのは `Win565.dll` だが、
それが読む `DDRAW.dll` は結局 cnc-ddraw なので、拡大・アスペクト比・フルスクリーン表示は
すべて `ddraw.ini` 側で制御できる。

> **ゲーム側の画面モードと、見た目のウィンドウ／フルスクリーンは別のレイヤーの話。**

スクリプトは既定 (`-GameScreenMode keep`) では `ScreenMode` を**書き換えない**
（[CONTRIBUTING 2.2](../CONTRIBUTING.md#22-動いている設定を黙って上書きしない)）。
明示したいときだけ `-GameScreenMode window`。

### 4.2 ED3 — `ED3_CFG.INI`

スクリプトは触らない。ゲーム内「環境設定」から設定する。

### 4.3 ED5 — レジストリ `HKCU\SOFTWARE\FALCOM\ED5_XP`

**既定では何も書き込まない。** ED4 で必要だった設定が ED5 には存在しないため。

| 値 | 設定値 | 根拠 |
|---|---|---|
| `ScreenMode` | **存在しない** | 画面モードは exe 側で排他フルスクリーン固定。`ED5_CFG.EXE` にも項目が無い |
| `EnableDirect3D` | **存在しない** | Direct3D を使う経路が無い |
| **`Surface`** | **書き換えない**（`-GameSurface` で明示したときだけ） | 描画が崩れるときに `main`（メインメモリ）を試すための逃げ道 |

値の一覧は [analysis/ed5](analysis/ed5.md#設定の保存先はレジストリ)。
設定は `ED5_CFG.EXE`（環境設定）から変更する。

> **ゲーム側にウィンドウモードは無い。** ED4 の `ScreenMode` に当たる設定が無く、
> `ED5_XP.EXE` は常に `DDSCL_EXCLUSIVE | DDSCL_FULLSCREEN` を取りにいく
> （[analysis/ed5](analysis/ed5.md#画面モード--640x480--8bit-256色-の排他フルスクリーン固定)）。
> **ウィンドウ表示は cnc-ddraw 側（`nonexclusive=true` + `windowed=true`）だけで作る。**

---

## 5. 進行速度

スクリプトは変更しない。手動で調整する。

ゲーム内の描画設定で変わる。**外部の速度変更ツールは効かない** — 実行ファイルが
`QueryPerformanceCounter` を import していないため（[analysis](analysis/README.md#共通事項)）。

| | 設定場所 | 実用値 |
|---|---|---|
| **ED3** | ゲーム内「環境設定 → 画面描画」→ `ED3_CFG.INI` の `FRAME` | `8`（初期値）→ **`4`** で 2 倍 |
| **ED4** | `ED4_ENV.EXE` の「フレームレート」→ レジストリの `FrameRate` | `x1` / `x2` / `x4` / `Fix` |
| **ED5** | `ED5_CFG.EXE` の「描画精度」→ レジストリの `Frame` | `標準` / `少し粗い` / `粗い` |

値と内部の間引き係数の対応は [analysis/ed3](analysis/ed3.md#frame--進行速度) /
[analysis/ed4](analysis/ed4.md#framerate-の分岐0x004a17ae-付近) / [analysis/ed5](analysis/ed5.md#設定の保存先はレジストリ)。

端末ごとに違う値にしたい場合:

- **ED3** — `ED3_CFG.INI` がセーブと同じフォルダにあるので、同期から除外する必要がある（[save-sync 3](save-sync.md#3-ludusavi-の設定)）
- **ED4 / ED5** — 設定がレジストリなので**何もしなくてよい**。自動的に端末ごとの値になる

---

## 6. 元に戻す

```powershell
# 1. cnc-ddraw を外す（ゲーム本体には一切変更を加えていない）
Remove-Item "C:\FALCOM\ED4_XP\ddraw.dll"

# 2. 互換性レイヤーを解除
reg delete "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "C:\FALCOM\ED4_XP\ED4_XP.EXE" /f

# 3. 書き換えたファイルを戻す（スクリプトが *.bak を作っている）
Move-Item "$env:APPDATA\ludusavi\config.yaml.bak" "$env:APPDATA\ludusavi\config.yaml" -Force
```

ED4 は `ED4_ENV.EXE` でスクリーンモード / Direct3D を好みに戻す。

---

## 7. 参考

- [cnc-ddraw](https://github.com/FunkyFr3sh/cnc-ddraw) — 全設定は同梱の `ddraw.reference.ini`
- [起動しないときの報告方法（デバッグログ版の入手先）](https://github.com/FunkyFr3sh/cnc-ddraw/issues/44)
