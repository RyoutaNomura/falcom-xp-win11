# セーブデータの同期

複数の端末間でセーブデータを共有するための構成と設定手順。1 台のみで使用する場合は不要。

```
Playnite から起動
  → ludusavi がクラウドとの差分を確認（差分がある場合は 3 択で確認）
  → 復元 → ゲーム実行 → バックアップ → アップロード
```

| ソフトウェア | 役割 |
|---|---|
| [Playnite](https://playnite.link/) | ゲームの起動 |
| [ludusavi](https://github.com/mtkennerly/ludusavi) | ゲームの起動前の復元と終了後のバックアップ（`wrap` コマンド） |
| [rclone](https://rclone.org/) | クラウドストレージとの転送 |

## 運用上の制約

- **必ず Playnite から起動する。** 実行ファイルを直接起動した場合は同期されない
- **複数の端末で同時に起動しない**
- 端末の切り替え直後に競合ダイアログが表示された場合は、**「ダウンロード」を選択する**
- 判断できない場合は「無視」を選択する。同期を行わずにゲームが起動する

## 設定手順

すべての端末で、次の手順を実施する。

1. ludusavi と rclone を導入し、ludusavi を起動して `config.yaml` を生成する
2. rclone のリモートと ludusavi のクラウド設定に、**全端末で同一のフォルダ**を指定する
3. [セットアップスクリプト](setup.md#2-スクリプトの実行)を実行する。`config.yaml` にゲームが登録される
4. Playnite にプレイアクションを登録する（[Playnite への登録](#playnite-への登録)）
5. 2 台目以降では、初回のみ手動でセーブデータをダウンロードしてから起動することを推奨する。以後は `wrap` が差分を検出する

> ED3 では `config.yaml` に端末固有のパスを記述するため、**すべての端末でスクリプトを実行する**。
> `config.yaml` のコピーでは対応できない。

### Playnite への登録

ゲームの編集 → 「操作」タブ → プレイアクション。値はスクリプトの終了時にも表示され、引数はクリップボードにコピーされる。

| 項目 | 値 |
|---|---|
| 種類 | ファイル |
| パス | `ludusavi`（PATH に含まれる場合。含まれない場合は `ludusavi.exe` のフルパス） |
| 引数 | 下記のとおり |
| 作業フォルダー | ゲームのインストール先 |

```
wrap --name "英雄伝説III 白き魔女" --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED3_XP\ED3_WIN.EXE"
wrap --name "英雄伝説IV 朱紅い雫"   --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED4_XP\ED4_XP.EXE"
wrap --name "英雄伝説V 海の檻歌"    --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED5_XP\ED5_XP.EXE"
```

> ⚠️ **単独の `--force` は指定しないこと**（`--force-restore` / `--force-backup` とは別のオプション）。クラウド競合の確認も省略され、警告なしで処理が続行される。

`wrap` はゲームが終了するまで動作し続けるため、Playnite のプレイ時間は既定の追跡モードのまま記録される。
記録されない場合のみ、追跡モードを「フォルダー」に変更してインストール先を指定する。

### Playnite 拡張の併用（非推奨）

Ludusavi for Playnite は `wrap` と機能が重複する。併用すると処理が二重に実行され、実行順も保証されない。

**拡張をインストールしたまま使用する場合は、自動処理をすべて無効にする**（`DoRestoreOnGameStarting` /
`DoBackupOnGameStopped` / `DoBackupDuringPlay` をすべて `false`）。

## クラウド競合時の操作

| 選択肢 | 動作 |
|---|---|
| **「ダウンロード」** | クラウドのセーブデータを取得して復元する。**端末の切り替え時はこれを選択する** |
| **「無視」** | 同期を行わずにゲームを起動する。誤って選択した場合も損失は生じない |
| **「アップロード」** | ⚠️ 他の端末がアップロードした新しいバックアップが、クラウドから削除される |

**競合ダイアログは端末の切り替え時に毎回表示される（仕様どおりの動作）。** ludusavi は復元の前に、**アップロード方向**で差分を調べ、
1 つでも違いがあれば競合とみなす。他の端末での使用中はローカルのバックアップが更新されないため、
切り替え直後は必ずクラウドより古い状態になる（[ludusavi Discussion #436](https://github.com/mtkennerly/ludusavi/discussions/436)）。

> ダイアログを表示しない構成として、`backup.path` / `restore.path` をクラウドのローカル同期フォルダに
> 直接指定し、`cloud.synchronize: false` に設定する方法もある（本スクリプトは非対応）。
> 競合ダイアログと待ち時間はなくなるが、同期の完了を利用者が確認する必要がある。

---

## `wrap` のオプション

| オプション | 効果 |
|---|---|
| `--name` | ludusavi に登録したゲーム名。**完全に一致させること** |
| `--gui` | 確認・通知をダイアログで表示する |
| `--cloud-sync` | バックアップ完了時にクラウドへアップロードする |
| `--ask-downgrade` | バックアップが現在のセーブデータより古い場合のみ確認する |
| `--force-restore` | 起動時の復元確認を省略する |
| `--force-backup` | 終了時のバックアップ確認を省略する |

毎回表示される定型の確認のみを省略し、データ損失のおそれがある場合の確認は維持する。

| 確認項目 | 表示条件 | 上記の引数での動作 |
|---|---|---|
| 復元の確認 | 毎回 | 省略 |
| バックアップの確認 | 毎回 | 省略 |
| **クラウド競合の 3 択** | 差分がある場合のみ | **表示**（単独の `--force` の指定時のみ省略） |
| **ダウングレード警告** | バックアップが現在のセーブデータより古い場合のみ | **表示** |

## `config.yaml` への追加内容

`%APPDATA%\ludusavi\config.yaml` に、スクリプトが次の内容を追加する。**手動での編集は不要。**

```yaml
customGames:
  - name: 英雄伝説III 白き魔女
    integration: override
    files:
      - "<winAppData>/FALCOM/ED3_XP/SAVEDATA"
    registry: []
    installDir: []
    winePrefix: []

  - name: 英雄伝説IV 朱紅い雫
    integration: override
    files:
      - "<winAppData>/FALCOM/ED4_XP/SaveData"
    registry: []
    installDir: []
    winePrefix: []

  - name: 英雄伝説V 海の檻歌
    integration: override
    files:
      - "<winAppData>/FALCOM/ED5_XP"
    registry: []
    installDir: []
    winePrefix: []

# ED3 のみ。速度設定 FRAME を端末ごとに変えるための除外
backup:
  toggledPaths:
    英雄伝説III 白き魔女:
      "C:/Users/<ユーザー名>/AppData/Roaming/FALCOM/ED3_XP/SAVEDATA/ED3_CFG.INI": false
```

- **`<winAppData>`** は `%APPDATA%` に展開される。ユーザー名が異なる端末でも同じ設定を使用できる。
- **保存先の構成はタイトルごとに異なる。** ED3 は `SAVEDATA`、ED4 は `SaveData`、ED5 はサブフォルダなし
  （[タイトル間の差異](analysis/README.md#タイトル間の差異)）。
- **`registry: []`** のため、レジストリに保存される ED4 / ED5 の設定は同期されない。
  画面設定と音量を端末ごとに保持するための仕様。
- **ED3 のみ除外指定が必要。** 設定ファイル `ED3_CFG.INI` がセーブデータと同じフォルダにあり、
  除外しない場合は速度設定も同期される。`toggledPaths` では `<winAppData>` が使えず、
  絶対パスで記述するため、値は端末ごとに異なる。

## 同期の高速化（任意）

スクリプトの対象外。`config.yaml` を手動で編集する。

`wrap` の起動時／終了時の待ち時間は、**転送量ではなくクラウド API の往復回数**で決まる
（セーブデータは 15KB 程度）。次の設定で往復回数を削減する。

```yaml
apps:
  rclone:
    path: "<rclone.exe のフルパス>"
    arguments: "--ignore-checksum --transfers=2 --checkers=4"   # --fast-list は指定しない

backup:
  format:
    chosen: zip          # simple → zip
  retention:
    full: 1
    differential: 3
```

| 変更内容 | 説明 |
|---|---|
| **`--fast-list` を指定しない** | ディレクトリ全体を一括列挙するオプション。ファイル数が万単位のとき有効で、**数ファイルの場合は不要な列挙が 1 回増える** |
| **`zip` 形式に変更する** | `simple` は世代ごとに深い階層を作成する。`zip` は **1 世代 = 1 ファイル**のため、列挙対象を大幅に削減できる |
| **保持世代数を減らす** | 最大 12 世代 → 4 世代 |

> `zip` に変更すると既存の `simple` 形式のバックアップとは別扱いになり、初回に再アップロードが発生する。

ゲーム単位の絞り込みは適用済み。`wrap --name` を指定すると、ludusavi が rclone に
そのゲームのみを対象とする `--include` を渡す。

## 参考資料

- [Game launch wrapping — ludusavi docs](https://github.com/mtkennerly/ludusavi/blob/master/docs/help/game-launch-wrapping.md)
- [ludusavi CLI reference（`wrap` の全オプション）](https://github.com/mtkennerly/ludusavi/blob/master/docs/cli.md)
- [What is the intended behavior of Cloud Sync? — ludusavi Discussion #436](https://github.com/mtkennerly/ludusavi/discussions/436)
