# セットアップ手順

インストール済みのゲームを Windows 11 で動作させるための手順。記載順に実施する。

設定項目と設定値の根拠は[設定リファレンス](settings.md)を参照。

## 1. 前提条件

| 項目 | 要件 |
|---|---|
| ゲーム本体（インストール済み） | 必須。既定の場所は `C:\FALCOM\ED3_XP` / `C:\FALCOM\ED4_XP` / `C:\FALCOM\ED5_XP` |
| [ludusavi](https://github.com/mtkennerly/ludusavi) / [rclone](https://rclone.org/) / [Playnite](https://playnite.link/) | セーブデータを端末間で同期する場合のみ |

- cnc-ddraw（DirectDraw 互換の描画 DLL）は、スクリプトが自動で取得する。
- セーブ同期を使用する場合は、事前に ludusavi を起動して `config.yaml` を生成し、rclone のリモートを設定する。
  `config.yaml` が存在しない場合、同期の設定のみスキップされる。生成後にスクリプトを再実行すれば設定できる。

## 2. スクリプトの実行

リポジトリのルートフォルダで、次の順に実行する。管理者権限は不要。

```powershell
# 現在の設定を検証する（変更なし）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -VerifyOnly

# 変更内容を表示する（変更なし）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -WhatIfOnly

# セットアップを実行する
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

複数のタイトルが検出された場合は、表示される一覧から対象を選択する。

既定以外の場所にインストールした場合は、タイトルとインストール先を指定する。

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Game ed4 -GameDir "D:\Games\ED4_XP"
```

表示モードやウィンドウサイズを変更する場合は、タイトルごとのスクリプトを直接実行する。
パラメータは [ED3](../games/ed3/README.md) / [ED4](../games/ed4/README.md) / [ED5](../games/ed5/README.md) のスクリプト仕様を参照。

## 3. ゲーム側設定の確認

| タイトル | 確認項目 |
|---|---|
| **ED3** | なし |
| **ED4** | `ED4_ENV.EXE` で、スクリーンモードを**ウィンドウ**、Direct3D を OFF に設定する。**スクリーンモードがフルスクリーンの場合は起動しない。** フルスクリーン表示で使用する場合も、この項目はウィンドウに設定する（[詳細](settings.md#ed4-screenmode)） |
| **ED5** | ゲームパッドを使用する場合は、`ED5_CFG.EXE` で「ジョイスティック」が ON であることを確認する |

## 4. 動作確認

ゲームの実行ファイルを直接起動し、アスペクト比 4:3 で表示されることを確認する。

表示モードは、ゲームフォルダに生成されるバッチファイルで切り替える。

| ファイル | 動作 |
|---|---|
| `Use_Window.cmd` | ウィンドウ表示に切り替える |
| `Use_Fullscreen.cmd` | フルスクリーン表示に切り替える |

既定の表示モードは、ED3 がウィンドウ、ED4 / ED5 がフルスクリーン。

正常に動作しない場合は[トラブルシューティング](troubleshooting.md)を参照。

## 5. Playnite への登録（セーブ同期を使用する場合）

スクリプトの終了時に表示される「パス」「引数」「作業フォルダー」を、Playnite のプレイアクションに登録する。
引数はクリップボードにもコピーされる。複数のタイトルを一括で実行した場合、クリップボードには最後のタイトルの引数のみが残る。

登録後は**必ず Playnite から起動する**。詳細は[セーブデータの同期](save-sync.md)を参照。

---

## 進行速度の変更

進行速度は、ゲーム側の設定で変更する。スクリプトはこの設定を変更しない。

| タイトル | 設定箇所 | 設定値 |
|---|---|---|
| **ED3** | ゲーム内「環境設定 → 画面描画」の `FRAME` | `8`（初期値）。**`4`** で 2 倍速（[詳細](analysis/ed3.md#frame進行速度)） |
| **ED4** | `ED4_ENV.EXE` の「フレームレート」 | `x1` / `x2` / `x4` / `Fix`（[内部値](analysis/ed4.md#framerate-の分岐0x004a17ae-付近)） |
| **ED5** | `ED5_CFG.EXE` の「描画精度」 | `標準` / `少し粗い` / `粗い` |

- ED4 / ED5 の各設定値における体感速度は未確認。実機で確認して選択する。
- `QueryPerformanceCounter` の戻り値を変更する方式の速度変更ツールは動作しない（[詳細](analysis/README.md#共通仕様)）。
- スクリプトが構成するセーブ同期では、進行速度の設定は対象外であり、端末ごとに独立して保持される。

## アンインストール

ゲーム本体のファイルは変更されないため、追加したファイルと設定の削除で導入前の動作に戻る。以下は ED4 の例。
ED3 / ED5 では、フォルダ名と実行ファイル名を読み替える。

```powershell
# 1. cnc-ddraw を無効化する
Remove-Item "C:\FALCOM\ED4_XP\ddraw.dll"

# 2. 互換性レイヤーを削除する
reg delete "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "C:\FALCOM\ED4_XP\ED4_XP.EXE" /f

# 3. ludusavi の設定を、スクリプトによる初回変更前の状態に復元する
Move-Item "$env:APPDATA\ludusavi\config.yaml.bak" "$env:APPDATA\ludusavi\config.yaml" -Force
```

- 手順 3 の対象は全タイトル共通のファイルであり、他のタイトルの登録と、初回変更後に手動で変更した設定も復元前の内容に戻る。
- ED4 では、必要に応じて `ED4_ENV.EXE` でスクリーンモードと Direct3D を元の値に戻す。
