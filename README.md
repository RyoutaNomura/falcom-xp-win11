# falcom-xp-win11

日本ファルコムの Windows 版タイトル（2007年 DL 版）を **Windows 11** で動かすためのセットアップスクリプトと、
その設定の根拠になった実行ファイルの解析結果。

| タイトル | 実行ファイル | スクリプト |
|---|---|---|
| 英雄伝説III「白き魔女」 | `ED3_WIN.EXE` | [`games/ed3/`](games/ed3/) |
| 英雄伝説IV「朱紅い雫」 | `ED4_XP.EXE` | [`games/ed4/`](games/ed4/) |
| 英雄伝説V「海の檻歌」 | `ED5_XP.EXE` | [`games/ed5/`](games/ed5/) |

以下、それぞれ ED3 / ED4 / ED5 と呼ぶ。

## できるようになること

- **ED4 と ED5 が Windows 11 で起動する。** 今の Windows に無い 16bit / 8bit カラーの画面モードを補う
- **3 本ともウィンドウ表示と全画面表示を切り替えられる。** どちらも 4:3 の比率を保つ
- **セーブデータを端末間で共有できる**（任意）。Playnite から起動するだけで、復元とバックアップが行われる

常駐プロセス・管理者権限・DLL インジェクションは使わず、ゲーム本体のファイルにも触れない。
[元に戻す](docs/setup.md#元に戻す)のも、追加したものを外すだけで済む。

## 使い方

```powershell
# 1. 現状を確認する（何も変更しない）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -VerifyOnly

# 2. 何が変わるかを確認する（何も変更しない）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -WhatIfOnly

# 3. 実行する
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

**初めて使うときは [セットアップの手順](docs/setup.md) を見ながら進める。** スクリプトの後に、手動で確認する設定がある。

`games\<id>\` フォルダを丸ごとコピーすれば、1 タイトルだけを別の端末に持ち出しても動く。

## ドキュメント

**遊ぶ人向け**

| 知りたいこと | |
|---|---|
| セットアップの手順、進行速度の変え方、元に戻す方法 | [docs/setup.md](docs/setup.md) |
| うまく動かないとき | [docs/troubleshooting.md](docs/troubleshooting.md) |
| ED5 でパッドが効かないとき（ROG Xbox Ally など） | [docs/gamepad.md](docs/gamepad.md) |
| セーブデータを端末間で同期する | [docs/save-sync.md](docs/save-sync.md) |
| スクリプトに指定できる項目 | [ED3](games/ed3/README.md) / [ED4](games/ed4/README.md) / [ED5](games/ed5/README.md) |

**仕組みを知りたい人・スクリプトを直す人向け**

| 知りたいこと | |
|---|---|
| 何をどこに設定し、なぜその値なのか | [docs/settings.md](docs/settings.md) |
| その根拠になった、実行ファイルの解析結果 | [docs/analysis/](docs/analysis/README.md) |
| スクリプトと文書を直すときの規約 | [CONTRIBUTING.md](CONTRIBUTING.md) |

## ライセンス

スクリプトとドキュメントは MIT ライセンス（[LICENSE](LICENSE)）。

このリポジトリは**ゲーム本体のファイルを一切含まない。** cnc-ddraw も同梱しておらず、
スクリプトが実行時に [公式の Releases](https://github.com/FunkyFr3sh/cnc-ddraw/releases) から取得する
（GPL、作者 FunkyFr3sh）。
