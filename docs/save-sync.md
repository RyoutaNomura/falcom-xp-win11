# セーブデータ同期

複数の端末でセーブを共有する構成。**使わないならこの文書はまるごと不要。**

```
Playnite から起動
  → ludusavi wrap がクラウドとの差分を確認（ズレていれば3択で確認）
  → 復元 → ゲーム実行 → バックアップ → アップロード
```

手動でのダウンロード操作は不要。**Playnite 拡張も自前スクリプトも要らない。**

必要なもの: [ludusavi](https://github.com/mtkennerly/ludusavi) /
[rclone](https://rclone.org/)（リモート設定済み） / [Playnite](https://playnite.link/)

## 1. Playnite のプレイアクション

ゲームの編集 → 「操作」タブ → プレイアクション。

| 項目 | 値 |
|---|---|
| 種類 | ファイル |
| パス | `ludusavi`（PATH にある場合。無ければ `ludusavi.exe` のフルパス） |
| 作業フォルダー | ゲームのインストール先 |

```
wrap --name "英雄伝説III 白き魔女" --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED3_XP\ED3_WIN.EXE"
wrap --name "英雄伝説IV 朱紅い雫"   --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED4_XP\ED4_XP.EXE"
wrap --name "英雄伝説V 海の檻歌"    --gui --cloud-sync --ask-downgrade --force-restore --force-backup -- "C:\FALCOM\ED5_XP\ED5_XP.EXE"
```

| オプション | 効果 |
|---|---|
| `--name` | ludusavi 側のカスタムゲーム名と一致させる。**1文字も違わないこと** |
| `--gui` | 確認・通知を GUI で表示（コンソールではなくダイアログ） |
| `--cloud-sync` | バックアップ完了時にクラウドへアップロード |
| **`--ask-downgrade`** | **バックアップがライブより古いときだけ**確認する |
| **`--force-restore`** | 毎回出る定型確認「復元しますか？」を抑制 |
| **`--force-backup`** | 毎回出る定型確認「バックアップしますか？」を抑制 |

> ⚠️ **`--force`（無印）は絶対に付けない。** クラウド競合の確認まで消え、黙って進む。

`wrap` はゲームが終了するまで生き続けるので、Playnite のプレイ時間計測は既定の追跡モードのまま動く。
記録されない場合のみ、追跡モードを「フォルダー」にしてインストール先を指定する。

スクリプトがこの引数を組み立ててクリップボードにコピーする（登録自体は手動）。

## 2. 確認ダイアログの2系統

**「毎回出る定型確認」と「危ないときだけ出る確認」がある。**

| 確認 | 出る条件 | 抑制方法 |
|---|---|---|
| 「復元しますか？」 | **無条件・毎回** | `--force-restore` |
| 「バックアップしますか？」 | **無条件・毎回** | `--force-backup` |
| **クラウド競合の3択** | **差分があるときだけ** | `--force`（無印）でのみ消える |
| **ダウングレード警告** | **バックアップがライブより古いときだけ** | 抑制不可 |

前2つは差分の有無を見ていない定型確認なので抑制してよい。
**上のコマンドは、意味のある後ろ2つだけを残している。**

`--force-restore` を付けてもクラウド競合の確認は残る（判定に `--force`（無印）を使っているため）。
安全側に倒した設計になっている。

クラウド競合の3択:

- **「ダウンロード」** — その場でクラウドから引き落としてから復元に進む
- **「無視」** — 何も同期せずゲームが起動する。**押し間違えても被害は出ない**
- **「アップロード」** — ⚠️ もう一方の端末の新しいバックアップをクラウドから消す

### 端末をまたぐと必ず競合になる — これは仕様

**根拠**: ludusavi は復元の前に、**Upload 方向**でクラウド同期をプレビュー実行する。
**差分が1つでもあれば競合扱いになる。** そして端末Bのローカルバックアップフォルダは、
端末Aが使っている間ずっと更新されない。つまり切り替えた直後は常にクラウドより遅れているので、
**端末を切り替えるたびに必ず競合ダイアログが出る**（[ludusavi Discussion #436](https://github.com/mtkennerly/ludusavi/discussions/436)）。

対処は [6](#6-運用上の注意)。

恒久的に消したいなら、`backup.path` / `restore.path` をクラウドのローカル同期フォルダに
直接向けて `cloud.synchronize: false` にする方法もある（このスクリプトは対応しない）。
競合ダイアログと待ち時間は消えるが、同期の完了を自分で待つ必要がある。

## 3. ludusavi の設定

`%APPDATA%\ludusavi\config.yaml`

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

- `<winAppData>` は `%APPDATA%` に展開されるプレースホルダ。**絶対パスを書かないこと。**
  ユーザー名やドライブ構成が違う端末でも、この設定がそのまま通る
- **セーブフォルダ名は ED3 が `SAVEDATA`、ED4 が `SaveData`**（[analysis/ed4](analysis/ed4.md#セーブデータの保存先)）。
  **ED5 はサブフォルダを作らず `ED5_XP` の直下に置く**（[analysis/ed5](analysis/ed5.md#セーブデータの保存先)）
- `registry: []` なので**ゲーム設定は同期されない。** ED4 / ED5 の画面設定や音量が
  端末ごとに独立するのはこのため（意図的）
- **ED3 の除外が要る理由**: `ED3_CFG.INI` は速度設定を含み、**セーブデータと同じフォルダにある**
  （[analysis/ed3](analysis/ed3.md#設定ファイル-ed3_cfgini)）

> ⚠️ `toggledPaths` は**絶対パスで書く必要がある**（ここだけ `<winAppData>` が使えない）。
> つまり端末ごとに値が違う。`Setup-ED3.ps1` は実行時のユーザー名から生成する。
> **もう一方の端末でも必ずスクリプトを実行すること。**

### 同期速度の調整（任意）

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
| **`--fast-list` を付けない** | ディレクトリ全体を一括列挙するオプション。ファイル数が万単位のとき有効で、**数ファイルでは余計な列挙が1回増えるだけの損** |
| **`zip` 形式にする** | `simple` だと世代ごとに深い階層ができる。zip なら**1世代 = 1ファイル**で列挙対象が激減 |
| **世代を減らす** | 最大 12 世代 → 4 世代 |

> `zip` に変えると既存の `simple` 形式のバックアップとは別扱いになり、初回に再アップロードが発生する。

ゲーム単位の絞り込みは**すでに効いている。** `wrap --name` を指定すると、ludusavi が rclone に
そのゲームだけを対象にする `--include` を渡す。

## 4. Playnite 拡張（Ludusavi for Playnite）は使わない

`wrap` が復元・バックアップ・クラウド同期をすべて担うため、役割が完全に重複する。
併用すると二重に走り、実行順も保証されない。

**残す場合は、自動化を必ず全部切ること**（`DoRestoreOnGameStarting` /
`DoBackupOnGameStopped` / `DoBackupDuringPlay` をすべて `false`）。

## 5. もう一方の端末への展開

1. ludusavi と rclone を導入
2. `config.yaml` のカスタムゲーム・クラウド設定を同じ内容にする（`<winAppData>` のおかげでパスは無修正）
3. rclone のリモートを同じフォルダに向ける
4. Playnite のプレイアクションを [1](#1-playnite-のプレイアクション) の `wrap` コマンドにする
5. **ED3 の場合、`toggledPaths` の絶対パスをその端末のユーザー名に直す**（スクリプトを実行すればよい）

初回だけ手動でダウンロードしてから起動すると確実。以降は `wrap` が差分を検出する。

## 6. 運用上の注意

- **必ず Playnite から起動する。** exe を直接叩くと `wrap` を経由せず、同期されない
- **両端末で同時にプレイしない**
- 端末を切り替えた直後の競合ダイアログでは、**必ず「ダウンロード」**を選ぶ
- 迷ったら「無視」を選べば何も起きない

---

## 参考

- [Game launch wrapping — ludusavi docs](https://github.com/mtkennerly/ludusavi/blob/master/docs/help/game-launch-wrapping.md)
- [ludusavi CLI reference（`wrap` の全オプション）](https://github.com/mtkennerly/ludusavi/blob/master/docs/cli.md)
- [What is the intended behavior of Cloud Sync? — ludusavi Discussion #436](https://github.com/mtkennerly/ludusavi/discussions/436)
