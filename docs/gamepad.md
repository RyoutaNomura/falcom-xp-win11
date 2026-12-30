# ED5 でゲームパッドが効かないとき

ED5 は 3 本の中で 1 本だけパッドの読み方が違い、ED3 / ED4 で効くパッドが効かないことがある
（[理由](#なぜ-ed5-だけ効かないのか)）。この文書は ED5 だけを扱う。

1. まず、機種を問わず[確認スクリプト](#1-確認スクリプトを実行する)を実行する
2. ROG Xbox Ally などのハンドヘルドで直らなければ、[Armoury Crate の設定](#2-rog-xbox-ally-などのハンドヘルド)をする

**ED5 で使えるのは、左スティックとボタン 1・2 だけ。** 十字キーが効かないのは故障ではなく、ゲームの仕様。

## 1. 確認スクリプトを実行する

ゲームを閉じ、パッドをつないだ状態で実行する。読み取りだけで、何も変更しない。

```powershell
powershell -ExecutionPolicy Bypass -File .\games\ed5\Test-ED5Pad.ps1
```

| 出力 | 意味 | 対処 |
|---|---|---|
| 手順 1 が `[NG] Joystick = 0` | ED5 の設定でパッドが OFF になっている | `ED5_CFG.EXE` かゲーム内の環境設定で「ジョイスティック」を「使用する」にする |
| 手順 2 で応答する装置が無い | パッドがつながっていない | パッドをつなぐ・起こしてからゲームを起動する（起動後につないだパッドは認識しない） |
| 手順 2 の「ED5 はこれを使う」が実際のパッドでない | 空の装置や仮想パッドに固定されている | 仮想パッド（Steam Input、DS4Windows、vJoy など）を止めて再確認する。直らなければ `joy.cpl` の「優先デバイス」。ハンドヘルドなら次の章 |
| 手順 3 で方向とボタン 1・2 が届く | パッドは ED5 から読める | ゲーム中に効かないなら、ゲームのウィンドウが前面にあるかを見る（ED5 は前面でないと入力を読まない） |

## 2. ROG Xbox Ally などのハンドヘルド

次の症状なら、ここの方法で直る。

- ED5 ではパッドが全く効かず、同じ端末の ED4 では効く。キーボードは効く
- `joy.cpl` に「ROG Xbox Ally Device Gamepad」が同名で 2 台並び、どちらも「テスト」タブに軸やボタンが出ない

### 直し方

**Armoury Crate SE のゲームプロファイルで、操作モードをゲームパッドに固定する。**

1. Armoury Crate SE のライブラリに **`ED5_XP.EXE` 本体**を手動で追加する
   （Playnite や `ludusavi.exe` ではなく、ゲームの exe を登録する）
2. その**ゲームプロファイル**で、操作モードを**ゲームパッド**に固定する
3. ゲームを再起動する

Playnite / ludusavi / スクリプトの設定は変えなくてよい。Armoury Crate は**前面にいるプロセス**で
プロファイルを切り替えるので、Playnite から起動しても効く。

`ED5_CFG.EXE` の「DirectInput」や `ddraw.ini` を変えても直らない。

### 推奨設定

| 項目 | 推奨 | 理由 |
|---|---|---|
| **Armoury Crate のライブラリ** | ED3 / ED4 / ED5 の **exe 本体**を全部登録する | プロファイルが確実に当たる。ED4 は現状効いているが、登録しておけば操作モードの自動切替で迷わない |
| **操作モード** | **ゲームパッドに固定** | 「自動」だと、未登録アプリの上でデスクトップモード（スティック＝マウス）に落ちることがある |
| **十字キー** | 使うなら、Armoury Crate のキーマッピングで矢印キーに割り当てる | ED5 自身は十字キーを読まない |
| **`ED5_CFG.EXE` の「ジョイスティック」** | ON のまま | OFF だとパッドを一切読まない |
| **外部コントローラー接続時のダイアログ** | 内蔵パッドを**「常に無効」にしない** | 外部パッドを抜いても内蔵パッドが復帰しなくなる[事例](https://x.com/EX10x/status/1979534655314612306)がある。復帰にはデバイスの削除と再認識が要る |
| **互換性レイヤー** | `~ HIGHDPIAWARE` のまま | 「管理者として実行」や `WINXPSP3` を足すと、[Playnite から起動できなくなる](settings.md#winxpsp3-は入れない)。入力対策に昇格は不要 |
| **表示モード** | `-Mode fullscreen`（既定） | 7 インチ 1920x1080 ではウィンドウ表示の利点が無い。ウィンドウにするなら `-WindowWidth 1280 -WindowHeight 960` 程度 |
| **DPI スケーリング** | 既定のまま | `HIGHDPIAWARE` が入っているので、100% 以外でも比率は崩れない |

### それでも直らないとき

上から順に試す。4 以外は、Playnite / ludusavi からの起動方法を変えなくてよい。

1. **同じゲームプロファイルのキーマッピング**で、スティックと各ボタンをゲームの操作キーに割り当てる。
   ドライバ層で変換されるので、ゲームがパッドをどう読むかに関係なく動く。
   このときは `ED5_CFG.EXE` の「ジョイスティック」を OFF にして、半端なパッド読みが混ざらないようにする。
2. **antimicrox** でパッドをキーボードに変換し、Playnite の「スクリプト」（起動前 / 終了後）で起動と終了を行う。
   SDL 経由で XInput を読むので Ally のパッドを拾える。JoyToKey は既定で DirectInput を使うため、
   この症状では JoyToKey 自身がパッドを見つけられない可能性がある。

   ```powershell
   # ゲーム起動前（パスは環境に合わせる）
   Start-Process "C:\Program Files\AntiMicroX\antimicrox.exe" -ArgumentList '--hidden','--profile','C:\FALCOM\ED5_XP\ed5.gamecontroller.amgp'
   # ゲーム終了後
   Stop-Process -Name antimicrox -ErrorAction SilentlyContinue
   ```

3. **Xidi の `winmm.dll` 形態**（未検証）。XInput のパッドを WinMM のジョイスティックとして見せる DLL で、
   cnc-ddraw と同じくゲーム直下に置く。置くのは `dinput.dll` ではなく `winmm.dll`。
   十字キーを使うなら、X/Y 軸に割り当てるマッパー設定（DigitalGamepad 相当）にする。
   `winmm.dll` の他の関数（`timeSetEvent` / `midiStream*` / `mciSendCommandA` など）を素通しできるかは実機確認が要る。
4. **Steam Input** は最後の手段。仮想 Xbox 360 パッドは見えるが、Steam からの起動が前提になり、
   Playnite + ludusavi の経路とプレイ時間計測が崩れる。

---

ここから先は、仕組みと調査の記録。

## なぜ ED5 だけ効かないのか

| | パッドの読み方 |
|---|---|
| **ED3** | exe 自身の DirectInput とみられる（[ED3 の入力](analysis/ed3.md#入力)） |
| **ED4** | `DLLDV\DXIDev`（DirectInput を使うドライバ DLL） |
| **ED5** | **WinMM の `joyGetPosEx` だけ。** DirectInput はキーボード専用（[ED5 の入力](analysis/ed5.md#入力--exe-自身が-directinput-と-winmm-を直接呼ぶ)） |

ED5 は、つながっている装置を ID 0 から順に試し、**最初に応答した 1 台**に固定する。
その装置が軸やボタンを持つかは見ない。Ally では同名の装置が 2 台あり、先に応答した方が
中身の無いインターフェースだと、ずっとそこを読み続けて無反応になる。
ED3 / ED4 は同じ 2 台構成でもパッドが効いていて、DirectInput で列挙するため正しい方に辿り着けると考えられる。

Armoury Crate のゲームパッドモードは、内蔵パッドを Windows にどう見せるかを切り替える。
プロファイルを当てると、WinMM から読める装置が先頭に来ると考えられる。

`joy.cpl` に同名の装置が複数出るのは Xbox Ally 系の[既知の挙動](https://rog-forum.asus.com/t5/handheld-gaming/xbox-rog-ally-x-with-updated-mcu-bios-multiple-gamepad-s/td-p/1148130)で、
ゲームパッド本体と Armoury Crate 用の制御インターフェースが別々に見えている。故障ではない。

## 自分で切り分けるとき

| 使うもの | 分かること |
|---|---|
| `joy.cpl` | Windows に見えているパッドの台数と、「テスト」タブに軸が出るか |
| `joy.cpl` →「詳細設定」→「優先デバイス」 | WinMM の ID 0 にする装置を選べる。ED5 が最初に試す ID なので、**Armoury Crate 無しで直すならここ**（Ally では未検証） |
| `dxdiag` →「入力」タブ | 同名の装置を、ベンダー ID / 製品 ID と軸・ボタン数で区別できる |
| `ED5_XP.EXE /LOG` | `ED5TXT.LOG` が出る。`JoyStickNum = n` と `Direct Input OK` があれば初期化は通っていて、読んでいる装置が違うと判断できる |
| 同じ端末で ED4 が動くか | 動けばパッド・ドライバ・Armoury Crate のモードは正常で、差はゲーム側の実装にある |

> **ターミナルから WinMM を読むと、パッドが正常でも入力ゼロに見える。**
> Windows は前面のウィンドウを持たないプロセスに WinMM（`joyGetPosEx`）のパッド入力を渡さない。
> 応答コードは成功のまま、X=32767 / Y=32767 / ボタン 0 から変わらない（XInput はこの制限を受けない）。
> `Test-ED5Pad.ps1` の手順 3 が小さなウィンドウを前面に出して読むのはこのため。

## 実例: `Joystick` が 0 になっていた

ハンドヘルドではない Windows 11 PC で、GuliKit のパッドを Bluetooth の Xbox モードで接続。
以前は Playnite から起動して効いていたのが、効かなくなった。`Joystick` を 1 に戻すと直った。

確認スクリプトの結果:

- `Joystick = 0`。キーの最終更新時刻は、`ED5_XP.EXE` の最終アクセス時刻の約 8 分後だった（終了時刻の記録は無い）
- ED5 が使う ID 0 は `VID_045E&PID_02E0`（Xbox モードのパッド自身）。ほかに応答する ID は無い
- 手順 3 で上下左右とボタン 1・2 が届いた

0 になったきっかけは未確認。ゲーム内の環境設定で「ジョイスティック」が OFF のまま保存されたと推測している
（ED5 は[ゲーム内のメニューでもこの値を切り替える](analysis/ed5.md#ポーリング0x42c190)）。
ludusavi の登録は `registry: []` なので、同期で値が戻ったのではない。

Steam（Xbox 拡張機能ドライバー入り）、Armoury Crate、`XBOX Synthetic Gamepad Bus` が入っていても、
WinMM の ID 0 は実際のパッドのままで、原因ではなかった。
