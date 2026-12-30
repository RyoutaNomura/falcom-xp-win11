# 設定する値と、その理由

セットアップスクリプトが何をどこに書き込み、なぜその値にするのか。
手順だけを知りたいときは [setup.md](setup.md)。

根拠になる実行ファイルの仕様は [analysis/](analysis/README.md) にまとめてある。

## 仕組み

3 本とも 640x480 の古い画面モードを前提に作られていて、今の Windows ではそのまま表示できなかったり、
画面が横に伸びたりする。そこで 2 つのものを使う。

| | 役割 |
|---|---|
| **cnc-ddraw** | ゲームが使う `ddraw.dll` の代わりになり、描画をウィンドウやフルスクリーンに拡大して表示する |
| **互換性レイヤー** | Windows が exe ごとに持つ互換設定。画面のスケーリングと、ED4 の 16bit カラーのために使う |

## スクリプトが書き込むもの

### ゲームフォルダ

| ファイル | 内容 |
|---|---|
| `ddraw.dll` / `Shaders\` / `ddraw.reference.ini` / `cnc-ddraw config.exe` | cnc-ddraw 一式。GitHub の最新 Release から取得する（既にあれば何もしない） |
| `ddraw.window.ini` / `ddraw.fullscreen.ini` | 表示プロファイル 2 種（[値の一覧](#ddrawini-の値)） |
| `ddraw.ini` | `-Mode` で指定した側のコピー。cnc-ddraw が実際に読むファイル |
| `Use_Window.cmd` / `Use_Fullscreen.cmd` | プロファイルを `ddraw.ini` にコピーするだけのバッチ |

### レジストリ

互換性レイヤーは、`HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers` に
exe のフルパスを値の名前として書く。

| | 互換性レイヤー | ゲームの設定 |
|---|---|---|
| **ED3** | `~ HIGHDPIAWARE` | — |
| **ED4** | `~ 16BITCOLOR HIGHDPIAWARE` | `HKCU\SOFTWARE\FALCOM\ED4_XP` の `EnableDirect3D` を `0` にする。`ScreenMode` は `-GameScreenMode` で指定したときだけ書く |
| **ED5** | `~ HIGHDPIAWARE` | `HKCU\SOFTWARE\FALCOM\ED5_XP` の `Surface` を、`-GameSurface` で指定したときだけ書く |

### ludusavi の `config.yaml`

| 追加する内容 | 対象 |
|---|---|
| `customGames` に、セーブフォルダの場所を 1 件 | 全タイトル |
| `backup.toggledPaths` に、`ED3_CFG.INI` を同期から外す指定を 1 行 | ED3 |

内容の説明は [save-sync.md](save-sync.md#スクリプトが書き込む設定)。
`config.yaml` が無ければ、警告を出してここだけ飛ばす。

### 触らないもの

- **ゲーム本体のファイル**（`*.EXE` / `*.DAT` / `DLLDV\` など）
- **ED3 のゲーム内設定**（`ED3_CFG.INI`）
- **ED4 の音量 / `FrameRate` / メッセージウェイト**、および既定では `ScreenMode`
- **ED5 の音量 / `Frame` / `BGM` / `Flip`**、および既定では `Surface`
- **Playnite の設定** — 登録に使う引数を表示し、クリップボードにコピーするだけ。登録は手動

既存のファイルを書き換える前に `*.bak` を 1 つ作る（既にあれば上書きしない）。
`-WhatIfOnly` / `-VerifyOnly` を付けると、ファイル・レジストリ・ネットワーク・
クリップボードのいずれにも触れない。

## cnc-ddraw

配布元: <https://github.com/FunkyFr3sh/cnc-ddraw>（GPL、作者 FunkyFr3sh）

**`ddraw.dll` は 3 本とも「ゲーム直下」に置く。** ED4 で `DDRAW.dll` を呼ぶのは `DLLDV\` の中の DLL だが、
DLL の検索は「プロセスの exe があるフォルダ」が最優先なので、`DLLDV\` に置く必要は無い
（[ED4 のドライバ](analysis/ed4.md#dlldv--実行時にロードされるドライバ)）。
ED3 と ED5 は exe 自身が `DDRAW.dll` を呼ぶ。

**ED5 では事実上の必須条件。** ED5 が要求する 8bit (256色) の画面モードは、
Windows 8 以降のデスクトップに存在しない
（[ED5 の画面モード](analysis/ed5.md#画面モード--640x480--8bit-256色-の排他フルスクリーン固定)）。

> `cnc-ddraw config.exe` は使わないほうが無難。保存すると `ddraw.ini` を書き換えるので、
> スクリプトが生成するプロファイルとの二重管理になる。

## `ddraw.ini` の値

`ddraw.ini` に書くのは次のキーだけで、それ以外は cnc-ddraw の既定に任せる。
書く値が少ないほど、cnc-ddraw が更新されたときに追従しやすい。

| キー | cnc-ddraw の既定 | ウィンドウ | フルスクリーン | 理由 |
|---|---|---|---|---|
| `windowed` | `false` | `true` | `true` | — |
| `fullscreen` | `false` | `false` | **`true`** | — |
| `border` | `true` | `true` | **`false`** | — |
| `resizable` | `true` | `true` | `false` | — |
| `width` × `height` | 0 × 0 | **作業領域に収まる最大の 4:3** | 0 × 0 | [ウィンドウの大きさ](#ウィンドウの大きさ) |
| `posX` / `posY` | — | `-32000`（画面中央） | `-32000` | — |
| `maintas` | `false` | **`true`** | **`true`** | [4:3 を保つ](#43-を保つ) |
| `aspect_ratio` | （なし） | **`4:3`** | **`4:3`** | [4:3 を保つ](#43-を保つ) |
| `nonexclusive` | `true` | `true` | `true` | [4:3 を保つ](#43-を保つ) |
| `boxing` | `false` | `false` | `false` | [拡大の品質](#拡大の品質任意) |
| `adjmouse` | **`true`** | **`false`** | **`false`** | [マウス](#マウス) |
| `devmode` | `false` | `false` | `false` | [マウス](#マウス) |
| `noactivateapp` | `false` | **`true`** | **`true`** | [フォーカスを外したときの音](#フォーカスを外したときの音) |
| `savesettings` | **`1`** | **`0`** | **`0`** | [設定の書き戻し](#設定の書き戻し) |

### 4:3 を保つ

3 本とも描画は 640x480 = 4:3。**画面が横に伸びる経路は 2 つあり、どちらも塞ぐ必要がある。**

| 経路 | 対策 |
|---|---|
| **DPI スケーリングが 100% 以外**のとき | [互換性レイヤー](#互換性レイヤー)の `HIGHDPIAWARE` |
| **ゲームが排他フルスクリーンで画面モードを 640x480 に切り替える**と、拡大するのは cnc-ddraw ではなく **GPU / パネル側**になり、`maintas` も `aspect_ratio` も一切効かない | `nonexclusive=true` |

`maintas` はアスペクト比の維持を有効にするだけで、比率そのものは指定しない。
これだけでは維持されないことがあるため、`aspect_ratio=4:3` で比率を明示する。

### ウィンドウの大きさ

**cnc-ddraw は、画面の作業領域に収まらないウィンドウを画面サイズまで縮める。**
枠と表題バーを含めて収まらないサイズを指定すると、画面いっぱいの窓になり、
フルスクリーンと見分けがつかなくなる。

既定の `1440x1080` は 1080p では枠込みで収まらない。
スクリプトは実行時に作業領域と枠の高さを測り、収まる最大の 4:3 サイズに調整する
（`-NoAutoFit` で無効化）。

### マウス

このシリーズはキーボード / ジョイパッド操作なので、cnc-ddraw にカーソルを触らせない。
`adjmouse` は既定が `true` なので、明示的に切る。

それでもカーソルを掴まれる場合、cnc-ddraw 側に `lock_mouse_top_left` と
`hook_peekmessage` がある（どちらも既定 `false`。スクリプトは書き出さない）。

### フォーカスを外したときの音

古い DirectSound アプリは、非アクティブ化のメッセージでサウンドバッファを解放し、
アクティブ化のメッセージで作り直す作りになっていることが多い。ウィンドウモードで動かすと
このやり取りが本来の想定と食い違い、解放だけされて再作成されない状態に落ちる。

`noactivateapp=true` で `WM_ACTIVATEAPP` / `WM_NCACTIVATE` をゲームから隠せば、その分岐に入らない。
リファレンス ini の記述は "Hide WM_ACTIVATEAPP and WM_NCACTIVATE messages to prevent problems on alt+tab"。

### 設定の書き戻し

`savesettings` が既定の `1` だと、ゲーム終了時に cnc-ddraw が `ddraw.ini` を書き戻す。
プロファイルを設定の正本にするため `0` にする。

### 拡大の品質（任意）

`shader=` にシェーダのパスを指定する。既定は `Shaders\interpolation\catmull-rom-bilinear.glsl` で、
スクリプトは指定していない。

| 用途 | パス |
|---|---|
| くっきり（にじみなし） | `Shaders\nearest-neighbor.glsl` |
| ドット絵向け | `Shaders\xbr\xbr-lv2-noblend.glsl` |
| ドット絵向け（高品質） | `Shaders\xbrz\xbrz-freescale-multipass.glsl` |
| ブラウン管風 | `Shaders\crt\crt-lottes-fast-no-warp-bilinear.glsl` |
| シャープネス補正 | `Shaders\sharpen\rca-sharpen.glsl` |

拡大率が整数にならない環境（1080p では 2.25 倍）では、`nearest-neighbor` だとドットが不揃いに見える。
`boxing=true` で整数倍に固定するか（1080p なら 1280x960）、シェーダで補間する。

## 互換性レイヤー

| レイヤー | 判定 | 理由 |
|---|---|---|
| `HIGHDPIAWARE` | ✅ **3 本とも必要** | スケーリングが 100% 以外のとき、DPI 非対応アプリから見た画面比率がずれる。スケーリングをアプリ側に任せて防ぐ |
| **`16BITCOLOR`** | ✅ **ED4 だけに必要** | [下記](#16bitcolor-は-ed4-だけ) |
| **`WINXPSP3`** | ❌ **入れない** | [下記](#winxpsp3-は入れない) |
| `RUNASINVOKER` | ❌ 不要 | `WINXPSP3` が誘発する昇格を打ち消せない |
| `DWM8And16BitMitigation` / `640X480` | ❌ 不要 | — |

### `16BITCOLOR` は ED4 だけ

ED4 の描画ドライバは 16bit (RGB565 / RGB555) サーフェスしか扱わない
（[ED4 のドライバ](analysis/ed4.md#dlldv--実行時にロードされるドライバ)）。
Windows 8 以降のデスクトップは 32bit 固定なので、簡易カラーモード「16 ビット (65536) カラー」を
当てないと**起動しない**。

ED3 と ED5 は exe 自身が `DDRAW.dll` を呼ぶので不要。ED5 が要求するのはそもそも 8bit で、16bit の指定は的外れ。

### `WINXPSP3` は入れない

**`WINXPSP3` は UAC 昇格を誘発する。** そして `ludusavi wrap` はゲームを `CreateProcess` で
起動するが、`CreateProcess` は昇格できない。結果、Playnite 経由の起動が次のエラーで失敗する。

```
Game failed to launch.
エラー： 要求された操作には管理者特権が必要です。 (os error 740)
```

「管理者として実行」を付けた場合も、同じ理由で起動できなくなる。

実行ファイル自身は昇格を要求しない（[共通事項](analysis/README.md#共通事項)）ので、
昇格が起きるなら原因は互換性レイヤーにある。cnc-ddraw を導入すれば、互換モード自体が要らない。

### 設定したのに効かないとき

- **HKLM も確認する。** HKLM のエントリは HKCU より優先される。
  古い形式（`~` 始まりでない）のエントリが残っていることがある。削除には管理者権限が要る。
- **環境変数 `__COMPAT_LAYER` を渡すランチャーを使っている場合**、この環境変数はレジストリの値を**上書き**する。
  追加ではないので、必要なレイヤーを全部列挙し直す。

## ゲーム側の設定

### ED4 の `ScreenMode`

cnc-ddraw の一般的な案内は「ゲーム側をフルスクリーンにする」だが、
**ED4 は `ScreenMode=1`（フルスクリーン）では起動しない。`0`（ウィンドウ）にする。**

| 値 | 読み込まれる DLL | 挙動 |
|---|---|---|
| `1` | `Full555` / `Full565` | 排他モード取得 + 画面モードを 640x480x16 に変更 + ページフリップ。`16BITCOLOR` と cnc-ddraw のエミュレーションが二重にかかると通らない |
| **`0`** | `Win555` / `Win565` | **単純なウィンドウ描画。cnc-ddraw が素直に受けられる** |

（[`ScreenMode` の分岐](analysis/ed4.md#screenmode-の分岐0x00491670)）

**`ScreenMode=0` でも、フルスクリーンで遊べる。** ゲーム側の画面モードと、見た目のウィンドウ／フルスクリーンは
別の話で、見た目は `ddraw.ini` が決める。描画する `Win565.dll` が読む `DDRAW.dll` も cnc-ddraw だからだ。

スクリプトは、既定（`-GameScreenMode keep`）ではこの値を**書き換えない**。動いている設定を
黙って上書きしないという[原則](../CONTRIBUTING.md#22-動いている設定を黙って上書きしない)による。
書き換えたいときは `-GameScreenMode window` を付ける。

### ED4 の `EnableDirect3D`

**`0`（OFF）にする。** cnc-ddraw は DirectDraw だけを実装していて Direct3D を持たない。
ON だと cnc-ddraw を経由しない描画になる。

そのほかの値は [ED4 の設定一覧](analysis/ed4.md#設定の保存先はレジストリ)。

### ED5 の `Surface`

既定では書き換えない。描画が崩れるときに `-GameSurface main`（メインメモリ）を試すための逃げ道。

**ED5 には、ED4 の `ScreenMode` や `EnableDirect3D` に当たる設定が無い。** `ED5_XP.EXE` は常に
排他フルスクリーンを取りにいくので、ウィンドウ表示は cnc-ddraw 側
（`nonexclusive=true` + `windowed=true`）だけで作る。

そのほかの値は [ED5 の設定一覧](analysis/ed5.md#設定の保存先はレジストリ)。

## 参考

- [cnc-ddraw](https://github.com/FunkyFr3sh/cnc-ddraw) — 全設定は同梱の `ddraw.reference.ini`
