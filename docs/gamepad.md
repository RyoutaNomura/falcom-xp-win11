# ゲームパッド

セットアップスクリプトはパッドの設定に触れない。手動で調整する。

## 1. まず確認すること（機種を問わず）

ゲームを閉じた状態で確認スクリプトを実行する。読み取りだけで、何も変更しない。

```powershell
powershell -ExecutionPolicy Bypass -File .\games\ed5\Test-ED5Pad.ps1
```

| 出力 | 意味 | 対処 |
|---|---|---|
| 手順 1 が `[NG] Joystick = 0` | ED5 はパッドを一切読まない | `ED5_CFG.EXE` かゲーム内の環境設定で「ジョイスティック」を「使用する」にする |
| 手順 2 で応答する装置が無い | ED5 はパッドを使わない | パッドをつなぐ・起こしてからゲームを起動する（起動後につないだパッドは認識しない） |
| 手順 2 の「ED5 はこれを使う」が実際のパッドでない | 空の装置や仮想パッドに固定されている | 下のハンドヘルドの節、または `joy.cpl` の「優先デバイス」。仮想パッド（Steam Input、DS4Windows、vJoy など）を止めて再確認 |
| 手順 3 で方向とボタン 1・2 が届く | パッドは ED5 から読める | ゲーム中に効かないなら、ゲームのウィンドウが前面にあるかを見る（ED5 は前面でないと入力を読まない） |

**実例（ハンドヘルドではない Windows 11 PC、GuliKit を Bluetooth の Xbox モードで接続）**:
以前は Playnite から起動して効いていたのが、効かなくなった。スクリプトの結果は次のとおり。

- `Joystick = 0`。キーの最終更新時刻は、`ED5_XP.EXE` の最終アクセス時刻の約 8 分後だった（終了時刻の記録は無い）。
  ゲーム内の環境設定で「ジョイスティック」が OFF のまま保存されたと推測しているが、きっかけは未確認
  （ED5 はゲーム内のメニューでもこの値を切り替える。[analysis/ed5](analysis/ed5.md#ポーリング0x42c190)）
- ED5 が使う ID 0 は `VID_045E&PID_02E0`（Xbox モードのパッド自身）。ほかに応答する ID は無い
- 手順 3 で上下左右とボタン 1・2 が届いた
- ludusavi の ED5 のカスタムゲームは `registry: []` なので、同期で値が戻ったのではない

原因は `Joystick = 0` だけだった。Steam（Xbox 拡張機能ドライバー入り）、Armoury Crate、
`XBOX Synthetic Gamepad Bus` が入っていても、WinMM の ID 0 は実際のパッドのままだった。

> **ターミナルから WinMM を読むと、パッドが正常でも入力ゼロに見える。**
> Windows は前面のウィンドウを持たないプロセスに WinMM（`joyGetPosEx`）のパッド入力を渡さない。
> 応答コードは成功のまま、X=32767 / Y=32767 / ボタン 0 から変わらない（XInput はこの制限を受けない）。
> `Test-ED5Pad.ps1` の手順 3 が小さなウィンドウを前面に出して読むのはこのため。
> ED5 自身も前面でしか入力を読まないので、遊ぶときには影響しない。

## 2. ROG Xbox Ally などのハンドヘルド

**症状**: ED5 でゲームパッドが全く効かない。同じ端末の ED4 では効く。キーボードは効く。
`joy.cpl` には **「ROG Xbox Ally Device Gamepad」が 2 台**同名で並び、どちらもプロパティの
「テスト」タブに軸やボタンが表示されない（説明文だけ）。

**対処（これで直った）**: **Armoury Crate SE のゲームプロファイルで解決する。**

1. Armoury Crate SE のライブラリに **`ED5_XP.EXE` 本体**を手動で追加する
   （Playnite や `ludusavi.exe` ではなく、ゲームの exe を登録する）
2. その **ゲームプロファイル**で操作モードを**ゲームパッド**に固定する
3. ゲームを再起動する

Armoury Crate は**前面にいるプロセス**でプロファイルを切り替えるので、
Playnite → `ludusavi wrap` → `ED5_XP.EXE` という起動経路のままで効く。
Playnite / ludusavi / スクリプトの設定は何も変えなくてよい。

### なぜ ED3 / ED4 は効いて ED5 だけ効かないのか

| | ジョイスティックの読み方 | 根拠 |
|---|---|---|
| **ED3** | exe 自身の DirectInput（`joyGetPosEx` は import しない） | [analysis/ed3](analysis/ed3.md) |
| **ED4** | `DLLDV\DXIDev`（入力ドライバ DLL） | [analysis/ed4](analysis/ed4.md#dlldv--実行時にロードされるドライバ) |
| **ED5** | **WinMM の `joyGetPosEx` だけ。** DirectInput はキーボード専用 | [analysis/ed5](analysis/ed5.md#入力--exe-自身が-directinput-と-winmm-を直接呼ぶ) |

ED5 は `joyGetNumDevs()` で得た数だけ ID 0 から順に `joyGetPosEx` を試し、**最初に成功した 1 台**に固定する。
その装置が軸やボタンを持つかは見ない。Ally では同名の HID が 2 台あり、先に成功した方が
中身の無いインターフェースだと、以後ずっとそこを読み続けて無反応になる。
ED3 / ED4 は DirectInput で列挙するため、同じ 2 台構成でも正しい方に辿り着ける。

Armoury Crate のゲームパッドモードは内蔵パッドが HID として何を出すかを切り替えるので、
プロファイルを当てると WinMM 側から読める装置が先頭に来る、という説明になる。

**ゲーム側の設定では直らない。** `ED5_CFG.EXE` の「DirectInput」はキーボード入力方式の切り替えで
ジョイスティックとは無関係、「ジョイスティック」は ON でないと読まないだけ。`ddraw.ini` も無関係。

> ED5 は `JOY_RETURNPOV` を要求しないので、**十字キー（POV ハット）は読まない。左スティックで操作する。**
> ボタンも 1・2 番しか使わない（[analysis/ed5](analysis/ed5.md#ポーリング0x42c190)）。

> `joy.cpl` に同名デバイスが複数出るのは Xbox Ally 系の既知の挙動で、ゲームパッド本体と
> Armoury Crate 用の制御インターフェースが別の HID として見えている。故障ではない。

> 切り分けには `ED5_XP.EXE /LOG` で起動すると出る `ED5TXT.LOG` が使える。`JoyStickNum = n` と
> `Direct Input OK` が出ていれば、初期化は通っていて読んでいる装置が違う、と判断できる。

### ROG Xbox Ally での推奨設定

| 項目 | 推奨 | 理由 |
|---|---|---|
| **Armoury Crate のライブラリ** | ED3 / ED4 / ED5 の **exe 本体**を全部登録する | プロファイルが確実に当たる。ED4 は現状効いているが、登録しておけば操作モードの自動切替で迷わない |
| **操作モード** | ゲームプロファイルで**ゲームパッドに固定** | 「自動」だと未登録アプリの上でデスクトップモード（スティック＝マウス）に落ちることがある |
| **互換性レイヤー** | `~ HIGHDPIAWARE` のまま。**`WINXPSP3` と「管理者として実行」は足さない** | 昇格すると `ludusavi wrap` が `os error 740` で起動できない（[setup 3.1](setup.md#31-winxpsp3-を入れてはいけない理由)）。入力対策に昇格は不要 |
| **表示モード** | `-Mode fullscreen`（既定） | 7 インチ 1920x1080 ではウィンドウ表示の利点が無い。ウィンドウにするなら作業領域に収まる `-WindowWidth 1280 -WindowHeight 960` 程度 |
| **DPI スケーリング** | 既定のままでよい | `HIGHDPIAWARE` が入っているので 100% 以外でも比率は崩れない（[setup 2.1](setup.md#21-アスペクト比--maintas--aspect_ratio--nonexclusive)） |
| **外部コントローラー接続時のダイアログ** | 内蔵パッドを**「常に無効」にしない** | 外部パッドを抜いても内蔵パッドが復帰しなくなる事例がある。復帰にはデバイスの削除と再認識が要る |
| **ED5_CFG.EXE の「ジョイスティック」** | ON のまま | プロファイルで直った後は触る必要が無い |
| **十字キー** | 使うなら Armoury Crate のキーマッピングで矢印キーに割り当てる | ED5 は POV ハットを読まないので、設定だけでは十字キーは効かない。左スティックは効く |

### プロファイルで直らないときの代替

上から順に。いずれも Playnite / ludusavi の起動経路は変えない。

1. **同じゲームプロファイルのキーマッピング**でスティックと各ボタンをゲームの操作キーに割り当てる。
   ドライバ層で変換されるので、ゲームが何の API で読んでいるかに関係なく動く。
   このときは `ED5_CFG.EXE` の「ジョイスティック」を OFF にして、半端なパッド読みが混ざらないようにする。
2. **antimicrox** をキーボード変換に使い、Playnite の「スクリプト」（起動前 / 終了後）で起動と終了を行う。
   SDL 経由で XInput を読むので Ally のパッドを拾える。JoyToKey は既定で DirectInput を使うため、
   この症状では JoyToKey 自身がパッドを見つけられない可能性がある。

   ```powershell
   # ゲーム起動前（パスは環境に合わせる）
   Start-Process "C:\Program Files\AntiMicroX\antimicrox.exe" -ArgumentList '--hidden','--profile','C:\FALCOM\ED5_XP\ed5.gamecontroller.amgp'
   # ゲーム終了後
   Stop-Process -Name antimicrox -ErrorAction SilentlyContinue
   ```

3. **Xidi の `winmm.dll` 形態**（未検証）。XInput のパッドを WinMM のジョイスティックとして見せる既製のシム DLL で、
   cnc-ddraw と同じくゲーム直下に置くだけ。ED5 は WinMM でしか読まないので、置くなら `dinput.dll` ではなく `winmm.dll`。
   ED5 は POV を読まないため、十字キーを X/Y 軸に割り当てるマッパー設定（DigitalGamepad 相当）にする。
   `winmm.dll` の他の関数（`timeSetEvent` / `midiStream*` / `mciSendCommandA` など）を素通しできるかは実機確認が要る。
4. **Steam Input** は最後の手段。仮想 Xbox 360 パッドは旧 DirectInput からも見えるが、Steam からの
   起動が前提になり、Playnite + ludusavi の経路とプレイ時間計測が崩れる。

### 切り分けに使ったもの

- `joy.cpl` — Windows に見えているパッドの台数と、「テスト」タブに軸が出るか
- `joy.cpl` →「詳細設定」→「優先デバイス」 — WinMM のジョイスティック ID 0 にする装置を選ぶ。ED5 が最初に試す ID なので、
  **Armoury Crate 無しで直すならここ**（同名 2 台なので 2 択を試す）。今回は Armoury Crate で先に直ったため未検証
- `dxdiag` →「入力」タブ — 同名デバイスをベンダー ID / 製品 ID と軸・ボタン数で区別できる
- ED4 が同じ端末で動くか — 動けばパッド・ドライバ・Armoury Crate のモードは正常で、差はゲーム側の実装にある

---

## 参考

- [Xbox ROG Ally X: joy.cpl に複数のゲームパッドが出る — ROG Forum](https://rog-forum.asus.com/t5/handheld-gaming/xbox-rog-ally-x-with-updated-mcu-bios-multiple-gamepad-s/td-p/1148130)（[2](#2-rog-xbox-ally-などのハンドヘルド) の「同名デバイスが 2 台」の根拠）
- [外部コントローラー接続時に内蔵パッドを「常に無効」にすると復帰しなくなる事例](https://x.com/EX10x/status/1979534655314612306)
