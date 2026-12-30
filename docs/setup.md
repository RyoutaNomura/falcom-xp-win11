# セットアップの手順

ゲームをインストールした状態から、遊べるようになるまでの手順。上から順に進める。

設定する値の一覧と、その値にする理由は [settings.md](settings.md) にある。読まなくても進められる。

## 1. 用意するもの

| | 必要な場合 |
|---|---|
| ゲーム本体（インストール済み） | 必須。既定の場所は `C:\FALCOM\ED3_XP` / `C:\FALCOM\ED4_XP` / `C:\FALCOM\ED5_XP` |
| [ludusavi](https://github.com/mtkennerly/ludusavi) / [rclone](https://rclone.org/) / [Playnite](https://playnite.link/) | セーブデータを端末間で同期する場合だけ |

- cnc-ddraw（画面表示を差し替える DLL）は、スクリプトが自動でダウンロードする。
- セーブ同期を使うなら、先に ludusavi を一度起動して `config.yaml` を作り、rclone のリモートを設定しておく。
  `config.yaml` が無いと、スクリプトは同期の設定だけを飛ばす。後から用意して実行し直してもよい。

## 2. スクリプトを実行する

リポジトリのフォルダで、次の順に実行する。管理者権限は要らない。

```powershell
# 現状を確認する（何も変更しない）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -VerifyOnly

# 何が変わるかを確認する（何も変更しない）
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -WhatIfOnly

# 実行する
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

タイトルが複数見つかると一覧が出るので、対象を選ぶ。

別の場所にインストールしたときは、タイトルと場所を指定する。

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Game ed4 -GameDir "D:\Games\ED4_XP"
```

表示モードやウィンドウの大きさを変えたいときは、タイトルごとのスクリプトを直接実行する。
指定できる項目は [ED3](../games/ed3/README.md) / [ED4](../games/ed4/README.md) / [ED5](../games/ed5/README.md) の README にある。

## 3. ゲーム側の設定を確認する

| | 確認すること |
|---|---|
| **ED3** | 無し |
| **ED4** | `ED4_ENV.EXE` を開き、スクリーンモードを**ウィンドウ**にする。**フルスクリーンでは起動しない。** フルスクリーンで遊ぶ場合も、ここはウィンドウのまま（[理由](settings.md#ed4-の-screenmode)）。Direct3D が OFF であることも見る |
| **ED5** | パッドを使うなら、`ED5_CFG.EXE` で「ジョイスティック」が ON であることを見る |

## 4. 起動して確認する

ゲームの exe を直接起動し、4:3 の比率で映ることを確かめる。

ウィンドウとフルスクリーンの切り替えは、ゲームのフォルダにできたバッチで行う。

| | |
|---|---|
| `Use_Window.cmd` | ウィンドウ表示にする |
| `Use_Fullscreen.cmd` | フルスクリーン表示にする |

最初の状態は、ED3 がウィンドウ、ED4 と ED5 がフルスクリーン。

うまく動かないときは [troubleshooting.md](troubleshooting.md)、ED5 でパッドが効かないときは [gamepad.md](gamepad.md)。

## 5. Playnite に登録する（セーブ同期を使う場合）

スクリプトの最後に表示された「パス」「引数」「作業フォルダー」を、Playnite のプレイアクションに登録する。
引数はクリップボードにも入っている。複数のタイトルをまとめて実行したときは、最後の 1 本の引数だけが残る。

以後は**必ず Playnite から起動する**。詳しくは [save-sync.md](save-sync.md)。

---

## 進行速度を変える

ゲームが速すぎる・遅すぎるときは、ゲームの設定で変える。スクリプトはこの値に触れない。

| | 変える場所 | 選べる値 |
|---|---|---|
| **ED3** | ゲーム内「環境設定 → 画面描画」の `FRAME` | `8`（初期値）。**`4`** にすると 2 倍速（[仕組み](analysis/ed3.md#frame--進行速度)） |
| **ED4** | `ED4_ENV.EXE` の「フレームレート」 | `x1` / `x2` / `x4` / `Fix`（[内部の値](analysis/ed4.md#framerate-の分岐0x004a17ae-付近)） |
| **ED5** | `ED5_CFG.EXE` の「描画精度」 | `標準` / `少し粗い` / `粗い` |

- ED4 と ED5 は、値ごとの体感速度を確認していない。実際に試して決める。
- `QueryPerformanceCounter` を細工する方式の速度変更ツールは効かない（[理由](analysis/README.md#共通事項)）。
- スクリプトが用意する同期の設定では、速度は端末ごとに独立している。セーブを同期しても相手の端末の速度は変わらない。

## 元に戻す

ゲーム本体のファイルは変更していないので、追加したものを外せば戻る。次は ED4 の例。
ED3 と ED5 では、フォルダと exe の名前を読み替える。

```powershell
# 1. cnc-ddraw を外す
Remove-Item "C:\FALCOM\ED4_XP\ddraw.dll"

# 2. 互換性レイヤーを外す
reg delete "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "C:\FALCOM\ED4_XP\ED4_XP.EXE" /f

# 3. ludusavi の設定を、スクリプトが最初に書き換える前の状態に戻す
Move-Item "$env:APPDATA\ludusavi\config.yaml.bak" "$env:APPDATA\ludusavi\config.yaml" -Force
```

- 3 は全タイトル共通のファイルなので、ほかのタイトルの登録や、その後に自分で変えた設定も一緒に戻る。
- ED4 は、`ED4_ENV.EXE` でスクリーンモードと Direct3D も好みの値に戻す。
