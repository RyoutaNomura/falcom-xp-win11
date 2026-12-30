# セーブデータを端末間で同期する

複数の端末で、同じセーブデータの続きを遊ぶための設定。1 台だけで遊ぶなら要らない。

```
Playnite から起動
  → ludusavi がクラウドとの差分を確認（ズレていれば 3 択で確認）
  → 復元 → ゲーム実行 → バックアップ → アップロード
```

| | 役割 |
|---|---|
| [Playnite](https://playnite.link/) | ゲームを起動する |
| [ludusavi](https://github.com/mtkennerly/ludusavi) | ゲームの前後でセーブを復元・バックアップする（`wrap` コマンド） |
| [rclone](https://rclone.org/) | クラウドとやり取りする |

## 使うときの約束

- **必ず Playnite から起動する。** exe を直接起動すると同期されない
- **2 台で同時に遊ばない**
- 端末を切り替えた直後に競合ダイアログが出たら、**「ダウンロード」を選ぶ**
- 迷ったら「無視」を選ぶ。何も同期せずにゲームが起動する

## 設定の手順

端末ごとに行う。2 台目も同じ手順でよい。

1. ludusavi と rclone を導入し、ludusavi を一度起動して `config.yaml` を作る
2. rclone のリモートと ludusavi のクラウド設定を、**どの端末でも同じフォルダ**に向ける
3. [セットアップスクリプト](setup.md#2-スクリプトを実行する)を実行する。`config.yaml` にゲームが登録される
4. Playnite に起動方法を登録する（次の節）
5. 2 台目以降は、最初の 1 回だけ、手動でセーブをダウンロードしてから起動すると確実。以後は `wrap` が差分を検出する

> ED3 は `config.yaml` に端末ごとに違うパスを書くので、**2 台目でも必ずスクリプトを実行する**。
> `config.yaml` をコピーするだけでは足りない。

### Playnite に登録する

ゲームの編集 → 「操作」タブ → プレイアクション。値はスクリプトの最後にも表示され、引数はクリップボードに入る。

| 項目 | 値 |
|---|---|
| 種類 | ファイル |
| パス | `ludusavi`（PATH にある場合。無ければ `ludusavi.exe` のフルパス） |
| 引数 | 下記 |
| 作業フォルダー | ゲームのインストール先 |

```
wrap --name "英雄伝説III 白き魔女" --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED3_XP\ED3_WIN.EXE"
wrap --name "英雄伝説IV 朱紅い雫"   --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED4_XP\ED4_XP.EXE"
wrap --name "英雄伝説V 海の檻歌"    --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED5_XP\ED5_XP.EXE"
```

> ⚠️ **`--force`（無印）は絶対に付けない。** クラウド競合の確認まで消え、黙って進む。

`wrap` はゲームが終了するまで動き続けるので、Playnite のプレイ時間は既定の追跡モードのまま記録される。
記録されない場合だけ、追跡モードを「フォルダー」にしてインストール先を指定する。

### Playnite 拡張は使わない

Ludusavi for Playnite は、`wrap` と役割が完全に重なる。併用すると二重に走り、実行順も保証されない。

**残す場合は、自動化を必ず全部切る**（`DoRestoreOnGameStarting` /
`DoBackupOnGameStopped` / `DoBackupDuringPlay` をすべて `false`）。

## 競合ダイアログの選び方

| 選択肢 | 何が起きるか |
|---|---|
| **「ダウンロード」** | クラウドのセーブを引き落としてから復元に進む。**端末を切り替えたときはこれ** |
| **「無視」** | 何も同期せずゲームが起動する。押し間違えても被害は出ない |
| **「アップロード」** | ⚠️ もう一方の端末の新しいバックアップをクラウドから消す |

**端末を切り替えるたびに必ず出る。故障ではない。** ludusavi は復元の前に、**アップロード方向**で差分を調べ、
1 つでも違いがあれば競合とみなす。別の端末で遊んでいる間、こちらのバックアップは更新されないので、
切り替えた直後は必ずクラウドより古い（[ludusavi Discussion #436](https://github.com/mtkennerly/ludusavi/discussions/436)）。

> 恒久的に消したいなら、`backup.path` / `restore.path` をクラウドのローカル同期フォルダに
> 直接向けて `cloud.synchronize: false` にする方法もある（このスクリプトは対応しない）。
> 競合ダイアログと待ち時間は消えるが、同期の完了を自分で待つ必要がある。

---

ここから先は、設定の中身を知りたいとき、変えたいときに読む。

## `wrap` のオプション

| オプション | 効果 |
|---|---|
| `--name` | ludusavi に登録したゲーム名。**1 文字も違わないこと** |
| `--gui` | 確認・通知をダイアログで表示する |
| `--cloud-sync` | バックアップ完了時にクラウドへアップロードする |
| `--ask-downgrade` | バックアップが今のセーブより古いときだけ確認する |
| `--force-restore` | 毎回出る「復元しますか？」を省く |
| `--force-backup` | 毎回出る「バックアップしますか？」を省く |

毎回出る定型の確認だけを省き、危ないときだけ出る確認を残す組み合わせにしている。

| 確認 | 出る条件 | 上の引数では |
|---|---|---|
| 「復元しますか？」 | 無条件・毎回 | 省く |
| 「バックアップしますか？」 | 無条件・毎回 | 省く |
| **クラウド競合の 3 択** | 差分があるときだけ | **残る**（消えるのは `--force`（無印）を付けたときだけ） |
| **ダウングレード警告** | バックアップが今のセーブより古いときだけ | **残る** |

## スクリプトが書き込む設定

`%APPDATA%\ludusavi\config.yaml` に、次の内容を追加する。**手で書く必要は無い。**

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

- **`<winAppData>`** は `%APPDATA%` に展開される。ユーザー名が違う端末でも同じ設定で通る。
- **フォルダの形は 3 本とも違う。** ED3 は `SAVEDATA`、ED4 は `SaveData`、ED5 はサブフォルダ無し
  （[3 本の違い](analysis/README.md#3-本の違い)）。
- **`registry: []`** なので、レジストリにある ED4 / ED5 の設定は同期されない。
  画面設定や音量を端末ごとに変えられるように、意図してこうしている。
- **ED3 だけ除外が要る。** 設定ファイル `ED3_CFG.INI` がセーブと同じフォルダにあり、
  そのままでは速度設定まで同期される。`toggledPaths` では `<winAppData>` が使えず、
  絶対パスで書くので端末ごとに値が違う。

## 同期を速くする（任意）

スクリプトは設定しない。`config.yaml` を自分で編集する。

`wrap` の起動時／終了時の待ち時間は、**転送量ではなくクラウド API の往復回数**で決まる
（セーブは 15KB 程度）。往復を減らす設定:

```yaml
apps:
  rclone:
    path: "<rclone.exe のフルパス>"
    arguments: "--ignore-checksum --transfers=2 --checkers=4"   # --fast-list は付けない

backup:
  format:
    chosen: zip          # simple → zip
  retention:
    full: 1
    differential: 3
```

| 変更 | 理由 |
|---|---|
| **`--fast-list` を付けない** | ディレクトリ全体を一括列挙するオプション。ファイル数が万単位のとき有効で、**数ファイルでは余計な列挙が 1 回増えるだけの損** |
| **`zip` 形式にする** | `simple` だと世代ごとに深い階層ができる。zip なら**1 世代 = 1 ファイル**で列挙対象が激減する |
| **世代を減らす** | 最大 12 世代 → 4 世代 |

> `zip` に変えると既存の `simple` 形式のバックアップとは別扱いになり、初回に再アップロードが発生する。

ゲーム単位の絞り込みは、もう効いている。`wrap --name` を指定すると、ludusavi が rclone に
そのゲームだけを対象にする `--include` を渡す。

## 参考

- [Game launch wrapping — ludusavi docs](https://github.com/mtkennerly/ludusavi/blob/master/docs/help/game-launch-wrapping.md)
- [ludusavi CLI reference（`wrap` の全オプション）](https://github.com/mtkennerly/ludusavi/blob/master/docs/cli.md)
- [What is the intended behavior of Cloud Sync? — ludusavi Discussion #436](https://github.com/mtkennerly/ludusavi/discussions/436)
