# 症状別の確認手順

> **まず `-VerifyOnly` を実行する。** 何も変更せず、現状と期待値の差分だけを出す。
>
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\setup.ps1 -VerifyOnly
> ```

| 症状 | 上から順に確認する | 詳細 |
|---|---|---|
| **ED5 が起動しない / 一瞬で落ちる** | ① `ddraw.dll` がゲーム直下にあるか（**無いと 8bit モードが取れない**） ② 互換性レイヤーが `~ HIGHDPIAWARE` か（**`16BITCOLOR` は入れない**） ③ `ED5_CFG.EXE` で VRAM=**メイン**（`-GameSurface main`）を試す ④ `-Renderer gdi` を試す ⑤ BGM を「なし」にして音まわりを切り分ける | [setup 1](setup.md#1-cnc-ddraw-を置く) / [setup 4.3](setup.md#43-ed5--レジストリ-hkcusoftwarefalcomed5_xp) |
| **ED5 で「DirectDraw Init FAILED」が出る** | `ddraw.dll` が読まれていない。ゲーム直下にあるか、別フォルダの `ddraw.ini` を見ていないか | [setup 1](setup.md#1-cnc-ddraw-を置く) |
| **ED4 が起動しない** | ① 互換性レイヤーが `~ 16BITCOLOR HIGHDPIAWARE` か ② `ED4_ENV.EXE` で スクリーンモード=**ウィンドウ**、Direct3D=OFF ③ `ddraw.dll` をリネームして素で起動するか ④ サーフェイス=システム、2D/3D アクセラレーション OFF ⑤ ムービー再生 OFF ⑥ `PixelFormat` を明示（`2`=555 / `3`=565 / `0`=自動） | [setup 3](setup.md#3-互換性レイヤー) / [setup 4.1](setup.md#41-ed4--レジストリ-hkcusoftwarefalcomed4_xp) |
| **起動時に砂時計のまま固まる** | しばらく待つ / 高速スタートアップを無効化 / 未使用の HDMI・DP 音声出力を無効化 | [下記](#起動直後に砂時計のまま固まる) |
| **UAC が出る / `os error 740`** | 互換性レイヤーから `WINXPSP3` を外す。**HKLM 側も見る**（HKCU より優先） | [setup 3.1](setup.md#31-winxpsp3-を入れてはいけない理由) |
| **画面が横に伸びる** | ① DPI スケーリングが 100% か ② `HIGHDPIAWARE` が入っているか ③ `ddraw.ini` に `maintas` **と** `aspect_ratio` の両方があるか ④ `nonexclusive=true` があるか ⑤ `cnc-ddraw config.exe` に反映されているか（無ければ ini が読まれていない） ⑥ ED4 は Direct3D が ON に戻っていないか ⑦ GPU 側のスケーリング設定 | [setup 2.1](setup.md#21-アスペクト比--maintas--aspect_ratio--nonexclusive) |
| **ウィンドウにしたのにフルスクリーンのまま** | 枠込みで作業領域に収まっていない。`-WindowWidth 1280 -WindowHeight 960` などで小さくする | [setup 2.2](setup.md#22-ウィンドウサイズ--作業領域に収まること) |
| **フォーカスを外すと BGM が止まる** | `ddraw.ini` の `noactivateapp=true` | [setup 2.4](setup.md#24-noactivateapptrue) |
| **マウスがウィンドウに捕まる** | `ddraw.ini` の `adjmouse` / `devmode` が `false` か。それでも掴まれるならゲーム側（`DINPUT`） | [setup 2.3](setup.md#23-マウス) |
| **描画が崩れる / 色がおかしい** | `-Renderer gdi` を試す（auto → opengl → direct3d9 → gdi）。ED4 は `ED4_ENV.EXE` でサーフェイス=システム、アクセラレーション OFF、ムービー OFF | [setup 2](setup.md#2-ddrawini-の値の理由) |
| **進行が速すぎる / 遅すぎる** | ED3 は `FRAME`、ED4 は「フレームレート」、ED5 は「描画精度」。外部ツールは要らない | [setup 5](setup.md#5-進行速度) |
| **ED5 でゲームパッドが効かない（以前は効いていた / 機種を問わず）** | ゲームを閉じて `games\ed5\Test-ED5Pad.ps1` を実行する。① `Joystick = 0` なら `ED5_CFG.EXE` かゲーム内の環境設定で「ジョイスティック」を「使用する」に戻す ② ED5 が選ぶ装置（ID 0 から最初に応答したもの）が実際のパッドか ③ 手順 3 のウィンドウで方向とボタン 1・2 が届くか ④ ゲーム起動時にパッドがつながっていたか（起動後の接続は認識しない） | [gamepad 1](gamepad.md#1-まず確認すること機種を問わず) |
| **ゲームパッドが効かない（ED5 だけ。ED4 は効く）** | まず上の行の `Test-ED5Pad.ps1`。ハンドヘルド端末（ROG Xbox Ally など）なら Armoury Crate のライブラリに `ED5_XP.EXE` を登録し、ゲームプロファイルで操作モードをゲームパッドに固定する。ゲーム側（`ED5_CFG.EXE`）や `ddraw.ini` では直らない | [gamepad](gamepad.md) |
| **端末切り替えのたびに競合ダイアログ** | 仕様。**必ず「ダウンロード」**を選ぶ。迷ったら「無視」 | [save-sync 2](save-sync.md#2-確認ダイアログの2系統) |
| **Playnite からの起動が遅い** | rclone のクラウド API 往復。`--fast-list` を外す / `zip` 形式 / 世代を減らす | [save-sync](save-sync.md#同期速度の調整任意) |
| **セーブが復元されない / 古いデータが戻る** | exe を直接起動していないか / 競合ダイアログで「ダウンロード」を選んだか / Playnite 拡張を併用していないか | [save-sync 4](save-sync.md#4-playnite-拡張ludusavi-for-playniteは使わない) |

**最後の手段**: 互換性レイヤーに `WINXPSP3` を足すと起動することがある。
ただし [setup 3.1](setup.md#31-winxpsp3-を入れてはいけない理由) のとおり Playnite 経由の起動を諦めることになる。

```
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" ^
    /v "C:\FALCOM\ED4_XP\ED4_XP.EXE" /t REG_SZ /d "~ WINXPSP3 16BITCOLOR HIGHDPIAWARE" /f
```

---

## 起動直後に砂時計のまま固まる

Windows 側の設定なので、スクリプトは変更しない。手動で調整する。

Windows を起動した直後に、砂時計カーソルのままウィンドウが出ないことがある。
しばらく待てば起動する。サウンドデバイスの列挙待ちと見られる。

出にくくするには:

- **高速スタートアップを無効化する** — 起動状態が毎回一定になる
- **未使用の HDMI / DisplayPort 音声出力を無効化する** — 列挙対象を減らす
