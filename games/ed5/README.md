# Setup-ED5.ps1 — 英雄伝説V「海の檻歌」

| | |
|---|---|
| 実行ファイル | `ED5_XP.EXE`（環境設定は `ED5_CFG.EXE`） |
| 既定のインストール先 | `C:\FALCOM\ED5_XP` |
| 設定の保存先 | レジストリ `HKCU\SOFTWARE\FALCOM\ED5_XP` |
| セーブデータ | `%APPDATA%\FALCOM\ED5_XP`（**直下**。`SaveData` のようなサブフォルダはない） |

## 関連ドキュメント

| ドキュメント | 内容 |
|---|---|
| [セットアップ手順](../../docs/setup.md) | 導入、動作確認、アンインストール |
| [設定リファレンス](../../docs/settings.md) | 変更対象、設定項目、設定値の根拠 |
| [セーブデータの同期](../../docs/save-sync.md) | 端末間同期の構成と設定手順 |
| [トラブルシューティング](../../docs/troubleshooting.md) | 症状別の確認項目と対処 |
| [ED5 ゲームパッドのトラブルシューティング](gamepad.md) | 診断スクリプト `Test-ED5Pad.ps1` の使用方法と対処 |
| [解析結果](../../docs/analysis/ed5.md) | 実行ファイルの内部仕様 |

## 実行方法

```powershell
# 現在の設定を検証する（変更なし）
powershell -ExecutionPolicy Bypass -File .\Setup-ED5.ps1 -VerifyOnly

# 変更内容を表示する（変更なし）
powershell -ExecutionPolicy Bypass -File .\Setup-ED5.ps1 -WhatIfOnly

# セットアップを実行する
powershell -ExecutionPolicy Bypass -File .\Setup-ED5.ps1
```

このフォルダは単体で動作する。`ddraw\*.ini.tmpl` を参照するため、コピーする場合はフォルダ全体を対象とする。

## パラメータ

| パラメータ | 既定値 | 説明 |
|---|---|---|
| `-GameDir` / `-ExeName` | `C:\FALCOM\ED5_XP` / `ED5_XP.EXE` | インストール先 |
| `-GameName` | `英雄伝説V 海の檻歌` | Shiori Cloud / Playnite 上の名前。ludusavi から移行する場合は、ludusavi の登録名と完全に一致させること |
| `-SaveRelPath` | `FALCOM/ED5_XP` | セーブデータの保存先（`%APPDATA%` 起点） |
| `-Mode` | `fullscreen` | `ddraw.ini` に適用するプロファイル（`window` / `fullscreen`） |
| `-AspectRatio` | `4:3` | 空の場合、`aspect_ratio` を出力しない |
| `-WindowWidth` / `-WindowHeight` | 1440 / 1080 | ウィンドウサイズ。作業領域に収まらない場合は自動で縮小する |
| `-NoAutoFit` | off | ウィンドウサイズの自動縮小を無効にする |
| `-WindowBorder` / `-WindowResizable` | `$true` | ウィンドウの枠の有無とサイズ変更の可否 |
| `-Renderer` | 空 (auto) | 描画方式。`gdi` / `opengl` / `direct3d9` など |
| `-CompatLayer` | `~ HIGHDPIAWARE` | 互換性レイヤー。**`16BITCOLOR` は設定しない**（ED4 専用） |
| `-KeepCompat` | off | 既存の互換性レイヤーを維持する |
| `-GameSurface` | **`keep`** | VRAM の設定（`Surface`）。`video` / `main` の指定時のみ変更する |
| `-KeepExistingProfiles` | off | 既存の ini を維持する |
| `-SkipGameSettings` | off | レジストリのゲーム側設定を変更しない |
| `-CncSourceDir` | （なし） | cnc-ddraw の取得元フォルダ（未指定の場合は GitHub から取得） |
| `-ZipPath` / `-SkipDownload` | — | ローカルの zip を使用する / ダウンロードを行わない |
| `-ReplaceGameDef` | off | 登録済みのゲーム定義の内容が異なる場合に、ID を維持して書き直す（日時付きの `*.bak` を作成する） |
| `-VerifyOnly` | off | **設定を変更せず、現在値と期待値の差分を検証する** |
| `-WhatIfOnly` | off | 設定を変更せず、変更内容のみを表示する |

## 処理フロー

前提確認 → cnc-ddraw 配置 → ddraw プロファイル生成 → レジストリ（互換性レイヤー /
`Surface`）→ Shiori Cloud のゲーム定義 → Playnite の登録内容表示 → 検証。

## ED3 / ED4 との差異

- **`16BITCOLOR` を設定しない。** ED5 が要求する色深度は 8bit であり、16bit を前提とするのは ED4 の描画ドライバ。
  ED4 のスクリプトを流用する際は、この指定の混入に注意する。
- **ゲーム側に画面モードの設定がない。** `ED5_XP.EXE` は常に排他フルスクリーンを要求するため、
  ウィンドウ表示は cnc-ddraw の設定（`nonexclusive=true`）で実現する。

全タイトルの比較は[タイトル間の差異](../../docs/analysis/README.md#タイトル間の差異)。
