# Setup-ED4.ps1 — 英雄伝説IV「朱紅い雫」

| | |
|---|---|
| 実行ファイル | `ED4_XP.EXE`（環境設定は `ED4_ENV.EXE`） |
| 既定のインストール先 | `C:\FALCOM\ED4_XP` |
| 設定の保存先 | レジストリ `HKCU\SOFTWARE\FALCOM\ED4_XP` |
| セーブデータ | `%APPDATA%\FALCOM\ED4_XP\SaveData` |

## 関連ドキュメント

| ドキュメント | 内容 |
|---|---|
| [セットアップ手順](../../docs/setup.md) | 導入、動作確認、アンインストール |
| [設定リファレンス](../../docs/settings.md) | 変更対象、設定項目、設定値の根拠 |
| [セーブデータの同期](../../docs/save-sync.md) | 端末間同期の構成と設定手順 |
| [トラブルシューティング](../../docs/troubleshooting.md) | 症状別の確認項目と対処 |
| [解析結果](../../docs/analysis/ed4.md) | 実行ファイルの内部仕様 |

## 実行方法

```powershell
# 現在の設定を検証する（変更なし）
powershell -ExecutionPolicy Bypass -File .\Setup-ED4.ps1 -VerifyOnly

# 変更内容を表示する（変更なし）
powershell -ExecutionPolicy Bypass -File .\Setup-ED4.ps1 -WhatIfOnly

# セットアップを実行する
powershell -ExecutionPolicy Bypass -File .\Setup-ED4.ps1
```

このフォルダは単体で動作する。`ddraw\*.ini.tmpl` を参照するため、コピーする場合はフォルダ全体を対象とする。

## パラメータ

| パラメータ | 既定値 | 説明 |
|---|---|---|
| `-GameDir` / `-ExeName` | `C:\FALCOM\ED4_XP` / `ED4_XP.EXE` | インストール先 |
| `-GameName` | `英雄伝説IV 朱紅い雫` | Shiori Cloud / Playnite 上の名前。ludusavi から移行する場合は、ludusavi の登録名と完全に一致させること |
| `-SaveRelPath` | `FALCOM/ED4_XP/SaveData` | セーブデータの保存先（`%APPDATA%` 起点） |
| `-Mode` | `fullscreen` | `ddraw.ini` に適用するプロファイル（`window` / `fullscreen`） |
| `-AspectRatio` | `4:3` | 空の場合、`aspect_ratio` を出力しない |
| `-WindowWidth` / `-WindowHeight` | 1440 / 1080 | ウィンドウサイズ。作業領域に収まらない場合は自動で縮小する |
| `-NoAutoFit` | off | ウィンドウサイズの自動縮小を無効にする |
| `-WindowBorder` / `-WindowResizable` | `$true` | ウィンドウの枠の有無とサイズ変更の可否 |
| `-Renderer` | 空 (auto) | 描画方式。`gdi` / `opengl` / `direct3d9` など |
| `-CompatLayer` | `~ 16BITCOLOR HIGHDPIAWARE` | 互換性レイヤー |
| `-KeepCompat` | off | 既存の互換性レイヤーを維持する |
| `-GameScreenMode` | **`keep`** | ゲーム側の画面モード。`window` / `fullscreen` の指定時のみ変更する |
| `-KeepExistingProfiles` | off | 既存の ini を維持する |
| `-SkipGameSettings` | off | レジストリのゲーム側設定を変更しない |
| `-CncSourceDir` | （なし） | cnc-ddraw の取得元フォルダ（未指定の場合は GitHub から取得） |
| `-ZipPath` / `-SkipDownload` | — | ローカルの zip を使用する / ダウンロードを行わない |
| `-ReplaceGameDef` | off | 登録済みのゲーム定義の内容が異なる場合に、ID を維持して書き直す（日時付きの `*.bak` を作成する） |
| `-VerifyOnly` | off | **設定を変更せず、現在値と期待値の差分を検証する** |
| `-WhatIfOnly` | off | 設定を変更せず、変更内容のみを表示する |

## 処理フロー

前提確認 → cnc-ddraw 配置 → ddraw プロファイル生成 → レジストリ（互換性レイヤー /
`EnableDirect3D`）→ Shiori Cloud のゲーム定義 → Playnite の登録内容表示 → 検証。

> **`ScreenMode` は既定では変更しない。** ED4 の起動には `0`（ウィンドウ）が必要だが、
> 既存の設定を暗黙に上書きしない設計としている
> （[ED4: `ScreenMode`](../../docs/settings.md#ed4-screenmode)）。
> 変更する場合は `-GameScreenMode window` を指定する。
