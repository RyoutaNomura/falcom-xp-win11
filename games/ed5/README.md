# Setup-ED5.ps1 — 英雄伝説V「海の檻歌」

| | |
|---|---|
| 実行ファイル | `ED5_XP.EXE`（環境設定は `ED5_CFG.EXE`） |
| 既定のインストール先 | `C:\FALCOM\ED5_XP` |
| 設定の保存先 | レジストリ `HKCU\SOFTWARE\FALCOM\ED5_XP` |
| セーブデータ | `%APPDATA%\FALCOM\ED5_XP`（**直下**。`SaveData` のようなサブフォルダは無い） |

| 知りたいこと | |
|---|---|
| セットアップの手順 | [docs/setup.md](../../docs/setup.md) |
| 設定する値と、その理由 | [docs/settings.md](../../docs/settings.md) |
| セーブデータの同期 | [docs/save-sync.md](../../docs/save-sync.md) |
| うまく動かないとき | [docs/troubleshooting.md](../../docs/troubleshooting.md) |
| パッドが効かないとき（`Test-ED5Pad.ps1` の使い方） | [docs/gamepad.md](../../docs/gamepad.md) |
| 実行ファイルの解析結果 | [docs/analysis/ed5.md](../../docs/analysis/ed5.md) |

```powershell
# 現状が意図どおりか確認するだけ（何も変更しない）
powershell -ExecutionPolicy Bypass -File .\Setup-ED5.ps1 -VerifyOnly

# やろうとしている事だけ表示（何も変更しない）
powershell -ExecutionPolicy Bypass -File .\Setup-ED5.ps1 -WhatIfOnly

# 実行
powershell -ExecutionPolicy Bypass -File .\Setup-ED5.ps1
```

このフォルダを丸ごとコピーすれば単体で動く（`ddraw\*.ini.tmpl` を参照するため
`.ps1` 1つだけでは動かない）。

## パラメータ

| パラメータ | 既定 | 意味 |
|---|---|---|
| `-GameDir` / `-ExeName` | `C:\FALCOM\ED5_XP` / `ED5_XP.EXE` | インストール先 |
| `-GameName` | `英雄伝説V 海の檻歌` | ludusavi / Playnite 上の名前。**両者で1文字も違わないこと** |
| `-SaveRelPath` | `FALCOM/ED5_XP` | セーブデータの位置（`<winAppData>` 起点） |
| `-Mode` | `fullscreen` | 初期状態でどちらのプロファイルを `ddraw.ini` にするか |
| `-AspectRatio` | `4:3` | 空にすると `aspect_ratio` を書かない |
| `-WindowWidth` / `-WindowHeight` | 1440 / 1080 | 作業領域に収まらなければ自動で縮小 |
| `-NoAutoFit` | off | その自動縮小を無効化 |
| `-WindowBorder` / `-WindowResizable` | `$true` | ウィンドウの枠とリサイズ可否 |
| `-Renderer` | 空 (auto) | `gdi` / `opengl` / `direct3d9` など |
| `-CompatLayer` | `~ HIGHDPIAWARE` | 互換性レイヤー。**`16BITCOLOR` は付けない**（ED4 専用） |
| `-KeepCompat` | off | 既存の互換性レイヤーを正として書き換えない |
| `-GameSurface` | **`keep`** | `video` / `main` を明示したときだけ `Surface` を書き換える |
| `-KeepExistingProfiles` | off | 既存の ini を上書きしない |
| `-SkipGameSettings` | off | レジストリのゲーム設定を触らない |
| `-CncSourceDir` | （なし） | 既に cnc-ddraw があるフォルダから流用する（既定は GitHub から取得） |
| `-ZipPath` / `-SkipDownload` | — | 手元の zip を使う / ダウンロードしない |
| `-VerifyOnly` | off | **何も変更せず、現状が意図どおりかだけ確認する** |
| `-WhatIfOnly` | off | 何も変更せず、やろうとしている事だけ表示 |

## 処理の順序

前提確認 → cnc-ddraw 配置 → ddraw プロファイル生成 → レジストリ（互換性レイヤー /
`Surface`）→ ludusavi → Playnite の登録内容表示 → 検証。

## ED3 / ED4 との違い

- **`16BITCOLOR` を当てない。** ED5 が要求するのは 8bit で、16bit 前提なのは ED4 の描画ドライバの話。
  ED4 のスクリプトからコピーしてくると入ってしまう。
- **ゲーム側に画面モードの設定が無い。** `ED5_XP.EXE` は常に排他フルスクリーンを取りにいくので、
  ウィンドウ表示は cnc-ddraw 側（`nonexclusive=true`）で作る。

3 本を並べた比較は[3 本の違い](../../docs/analysis/README.md#3-本の違い)。
