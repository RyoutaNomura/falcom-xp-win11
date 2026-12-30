# Setup-ED3.ps1 — 英雄伝説III「白き魔女」

| | |
|---|---|
| 実行ファイル | `ED3_WIN.EXE` |
| 既定のインストール先 | `C:\FALCOM\ED3_XP` |
| 設定ファイル | `%APPDATA%\FALCOM\ED3_XP\SAVEDATA\ED3_CFG.INI` |
| セーブデータ | `%APPDATA%\FALCOM\ED3_XP\SAVEDATA` |

## 関連ドキュメント

| ドキュメント | 内容 |
|---|---|
| [セットアップ手順](../../docs/setup.md) | 導入、動作確認、アンインストール |
| [設定リファレンス](../../docs/settings.md) | 変更対象、設定項目、設定値の根拠 |
| [セーブデータの同期](../../docs/save-sync.md) | 端末間同期の構成と設定手順 |
| [トラブルシューティング](../../docs/troubleshooting.md) | 症状別の確認項目と対処 |
| [解析結果](../../docs/analysis/ed3.md) | 実行ファイルの内部仕様 |

## 実行方法

```powershell
# 現在の設定を検証する（変更なし）
powershell -ExecutionPolicy Bypass -File .\Setup-ED3.ps1 -VerifyOnly

# 変更内容を表示する（変更なし）
powershell -ExecutionPolicy Bypass -File .\Setup-ED3.ps1 -WhatIfOnly

# セットアップを実行する
powershell -ExecutionPolicy Bypass -File .\Setup-ED3.ps1
```

このフォルダは単体で動作する。`ddraw\*.ini.tmpl` を参照するため、コピーする場合はフォルダ全体を対象とする。

## パラメータ

| パラメータ | 既定値 | 説明 |
|---|---|---|
| `-GameDir` / `-ExeName` | `C:\FALCOM\ED3_XP` / `ED3_WIN.EXE` | インストール先 |
| `-GameName` | `英雄伝説III 白き魔女` | ludusavi / Playnite 上の名前。**両者で完全に一致させること** |
| `-SaveRelPath` | `FALCOM/ED3_XP/SAVEDATA` | セーブデータの保存先（`<winAppData>` 起点） |
| `-ExcludeFile` | `ED3_CFG.INI` | セーブ同期から除外する設定ファイル |
| `-Mode` | `window` | `ddraw.ini` に適用するプロファイル（`window` / `fullscreen`） |
| `-AspectRatio` | `4:3` | 空の場合、`aspect_ratio` を出力しない |
| `-WindowWidth` / `-WindowHeight` | 1440 / 1080 | ウィンドウサイズ。作業領域に収まらない場合は自動で縮小する |
| `-NoAutoFit` | off | ウィンドウサイズの自動縮小を無効にする |
| `-WindowBorder` / `-WindowResizable` | `$true` | ウィンドウの枠の有無とサイズ変更の可否 |
| `-Renderer` | 空 (auto) | 描画方式。`gdi` / `opengl` / `direct3d9` など |
| `-CompatLayer` | `~ HIGHDPIAWARE` | 互換性レイヤー。**`WINXPSP3` は設定しない** |
| `-KeepCompat` | off | 既存の互換性レイヤーを維持する |
| `-KeepExistingProfiles` | off | 既存の ini を維持する |
| `-CncSourceDir` | （なし） | cnc-ddraw の取得元フォルダ（未指定の場合は GitHub から取得） |
| `-ZipPath` / `-SkipDownload` | — | ローカルの zip を使用する / ダウンロードを行わない |
| `-VerifyOnly` | off | **設定を変更せず、現在値と期待値の差分を検証する** |
| `-WhatIfOnly` | off | 設定を変更せず、変更内容のみを表示する |

## 処理フロー

前提確認 → cnc-ddraw 配置 → ddraw プロファイル生成 → 互換性レイヤー →
ludusavi（`customGames` 追加 + `ED3_CFG.INI` を `toggledPaths` で除外）→
Playnite の登録内容表示 → 検証。

ゲーム内の設定（`ED3_CFG.INI`）は変更しない。

> ⚠️ `toggledPaths` には**絶対パスの記述が必要で、値は端末ごとに異なる**。
> **セーブ同期を使用するすべての端末で、このスクリプトを実行すること**
> （[`config.yaml` への追加内容](../../docs/save-sync.md#configyaml-への追加内容)）。
