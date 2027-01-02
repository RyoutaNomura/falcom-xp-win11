# falcom-xp-win11

日本ファルコムの Windows 版タイトル（2007年 DL 版）を **Windows 11** で動かすためのセットアップスクリプトと、
その設定の根拠になった実行ファイルの解析結果。

| タイトル | 実行ファイル | スクリプト |
|---|---|---|
| 英雄伝説III「白き魔女」 | `ED3_WIN.EXE` | [`games/ed3/`](games/ed3/) |
| 英雄伝説IV「朱紅い雫」 | `ED4_XP.EXE` | [`games/ed4/`](games/ed4/) |
| 英雄伝説V「海の檻歌」 | `ED5_XP.EXE` | [`games/ed5/`](games/ed5/) |

以下、それぞれ ED3 / ED4 / ED5 と呼ぶ。

## 機能概要

- **ED4 / ED5 の起動対応**: 現行の Windows が提供しない 16bit / 8bit カラーの画面モードを補完する
- **表示モードの切り替え**: 全タイトルでウィンドウ / フルスクリーンに対応し、アスペクト比 4:3 を維持する
- **セーブデータの端末間同期**（任意）: Playnite からの起動時と終了時に自動で同期する（非公開の自作ツール Shiori Cloud が必要）

常駐プロセス・管理者権限・DLL インジェクションは使用せず、ゲーム本体のファイルも変更しない。
[アンインストール](docs/setup.md#アンインストール)は、追加したファイルと設定の削除で完了する。

## 実行方法

```powershell
# 1. 現在の設定を検証する（変更なし）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -VerifyOnly

# 2. 変更内容を表示する（変更なし）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -WhatIfOnly

# 3. セットアップを実行する
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

**初回は[セットアップ手順](docs/setup.md)に従って実施する。** スクリプトの実行後に、手動で確認する設定がある。

`games\<id>\` は単体で動作する。1 タイトルのみを別の端末で使用する場合は、フォルダごとコピーする。

## ドキュメント構成

**利用者向け**

| ドキュメント | 内容 |
|---|---|
| [セットアップ手順](docs/setup.md) | 導入、動作確認、進行速度の変更、アンインストール |
| [トラブルシューティング](docs/troubleshooting.md) | 症状別の確認項目と対処 |
| [セーブデータの同期](docs/save-sync.md) | Playnite / Shiori Cloud / rclone による端末間同期 |
| スクリプト仕様: [ED3](games/ed3/README.md) / [ED4](games/ed4/README.md) / [ED5](games/ed5/README.md) | パラメータ、処理フロー、タイトル固有の情報 |

**開発者向け**

| ドキュメント | 内容 |
|---|---|
| [設定リファレンス](docs/settings.md) | 変更対象、設定項目、設定値の根拠 |
| [実行ファイルの解析結果](docs/analysis/README.md) | 画面モード、入力、保存先などの内部仕様 |
| [開発規約](CONTRIBUTING.md) | 文字コード、設計原則、公開前チェックリスト |

## ライセンス

スクリプトとドキュメントは MIT ライセンス（[LICENSE](LICENSE)）。

このリポジトリは**ゲーム本体のファイルを含まない。** cnc-ddraw も同梱せず、
スクリプトが実行時に [公式の Releases](https://github.com/FunkyFr3sh/cnc-ddraw/releases) から取得する
（GPL、作者 FunkyFr3sh）。
