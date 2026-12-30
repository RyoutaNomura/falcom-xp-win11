# うまく動かないとき

**まず `-VerifyOnly` を実行する。** 何も変更せず、現状と期待値の差分だけを出す。

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -VerifyOnly
```

`[警告]` が出ていれば、症状に関係しそうなものから確認する。問題なく遊べているなら、警告があっても直さなくてよい。
手がかりが無ければ、下の症状から探す。
番号付きの項目は、上から順に試す。

| 分類 | 症状 |
|---|---|
| **起動** | [ED4 が起動しない](#ed4-が起動しない) / [ED5 が起動しない、一瞬で落ちる](#ed5-が起動しない一瞬で落ちる) / [「DirectDraw Init FAILED」が出る](#ed5-でdirectdraw-init-failedが出る) / [UAC や `os error 740` が出る](#uac-や-os-error-740-が出る) / [砂時計のまま固まる](#砂時計のまま固まる) |
| **表示** | [画面が横に伸びる](#画面が横に伸びる) / [ウィンドウにならない](#ウィンドウにしたのにフルスクリーンのまま) / [描画が崩れる、色がおかしい](#描画が崩れる色がおかしい) |
| **操作・音** | [パッドが効かない](#ゲームパッドが効かない) / [マウスが捕まる](#マウスがウィンドウに捕まる) / [BGM が止まる](#フォーカスを外すと-bgm-が止まる) / [速すぎる、遅すぎる](#進行が速すぎる遅すぎる) |
| **セーブ同期** | [競合ダイアログが出る](#端末を切り替えるたびに競合ダイアログが出る) / [起動が遅い](#playnite-からの起動が遅い) / [セーブが戻らない](#セーブが復元されない古いデータに戻る) |

---

## 起動

### ED4 が起動しない

1. 互換性レイヤーが `~ 16BITCOLOR HIGHDPIAWARE` か（[互換性レイヤー](settings.md#互換性レイヤー)）
2. `ED4_ENV.EXE` で、スクリーンモードが**ウィンドウ**、Direct3D が OFF か（[理由](settings.md#ed4-の-screenmode)）
3. `ddraw.dll` の名前を変えて、cnc-ddraw 無しで起動するか
4. `ED4_ENV.EXE` で、サーフェイスを「システム」、2D/3D アクセラレーションを OFF にする
5. `ED4_ENV.EXE` で、ムービー再生を OFF にする
6. レジストリの `PixelFormat` を明示する（`2`=555 / `3`=565 / `0`=自動）

**最後の手段**: 互換性レイヤーに `WINXPSP3` を足すと起動することがある。
ただし、[Playnite 経由では起動できなくなる](settings.md#winxpsp3-は入れない)。

```powershell
reg add "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" /v "C:\FALCOM\ED4_XP\ED4_XP.EXE" /t REG_SZ /d "~ WINXPSP3 16BITCOLOR HIGHDPIAWARE" /f
```

### ED5 が起動しない、一瞬で落ちる

1. `ddraw.dll` がゲーム直下にあるか。**無いと 8bit の画面モードが取れない**（[cnc-ddraw](settings.md#cnc-ddraw)）
2. 互換性レイヤーが `~ HIGHDPIAWARE` か。**`16BITCOLOR` は入れない**
3. `ED5_CFG.EXE` で、VRAM を「メイン」にする（`-GameSurface main` でも同じ）
4. `-Renderer gdi` を付けて `Setup-ED5.ps1` を実行する
5. `ED5_CFG.EXE` で BGM を「なし」にして、音まわりの問題かどうかを分ける

### ED5 で「DirectDraw Init FAILED」が出る

`ddraw.dll` が読まれていない。ゲーム直下にあるか、別のフォルダに置いていないかを見る。

### UAC や `os error 740` が出る

互換性レイヤーから `WINXPSP3` と「管理者として実行」を外す（[理由](settings.md#winxpsp3-は入れない)）。
**HKLM 側のエントリも見る。** HKCU より優先される（[設定したのに効かないとき](settings.md#設定したのに効かないとき)）。

### 砂時計のまま固まる

Windows を起動した直後に、砂時計カーソルのままウィンドウが出ないことがある。
しばらく待てば起動する。サウンドデバイスの列挙待ちと見られる。

出にくくするには、Windows 側の設定を変える。

- **高速スタートアップを無効化する** — 起動状態が毎回一定になる
- **未使用の HDMI / DisplayPort 音声出力を無効化する** — 列挙対象を減らす

---

## 表示

### 画面が横に伸びる

1. Windows の画面のスケーリングが 100% か
2. 互換性レイヤーに `HIGHDPIAWARE` が入っているか
3. `ddraw.ini` に `maintas` **と** `aspect_ratio` の両方があるか
4. `ddraw.ini` に `nonexclusive=true` があるか
5. `cnc-ddraw config.exe` を開き、上の設定が反映されているか（無ければ ini が読まれていない。確認だけで、保存はしない）
6. ED4 は、`ED4_ENV.EXE` で Direct3D が ON に戻っていないか
7. GPU 側のスケーリング設定

2 があれば、1 は 100% でなくてもよい。仕組みは [4:3 を保つ](settings.md#43-を保つ)。

### ウィンドウにしたのにフルスクリーンのまま

ウィンドウが、枠込みで画面の作業領域に収まっていない。`-WindowWidth 1280 -WindowHeight 960` などで
小さくする（[ウィンドウの大きさ](settings.md#ウィンドウの大きさ)）。

### 描画が崩れる、色がおかしい

1. `-Renderer gdi` を付けて `Setup-*.ps1` を実行する（ほかの候補は `opengl` / `direct3d9`）
2. ED4 は、`ED4_ENV.EXE` でサーフェイスを「システム」、アクセラレーションとムービーを OFF にする
3. ED5 は、`ED5_CFG.EXE` で VRAM を「メイン」にする

---

## 操作・音

### ゲームパッドが効かない

ED5 で効かないときは [gamepad.md](gamepad.md)。確認スクリプトで原因を分けられる。

### マウスがウィンドウに捕まる

`ddraw.ini` の `adjmouse` と `devmode` が `false` か。それでも掴まれるなら、ゲーム側（`DINPUT`）の動作。
cnc-ddraw で試せる設定は[マウス](settings.md#マウス)の項にある。

### フォーカスを外すと BGM が止まる

`ddraw.ini` に `noactivateapp=true` があるか（[理由](settings.md#フォーカスを外したときの音)）。

### 進行が速すぎる、遅すぎる

ゲームの設定で変える。外部ツールは要らない（[進行速度を変える](setup.md#進行速度を変える)）。

---

## セーブ同期

### 端末を切り替えるたびに競合ダイアログが出る

仕様どおりの動作。**必ず「ダウンロード」**を選ぶ。迷ったら「無視」
（[競合ダイアログの選び方](save-sync.md#競合ダイアログの選び方)）。

### Playnite からの起動が遅い

rclone がクラウドと何度も通信している。`--fast-list` を外す、`zip` 形式にする、世代を減らす
（[同期を速くする](save-sync.md#同期を速くする任意)）。

### セーブが復元されない、古いデータに戻る

1. exe を直接起動していないか。**Playnite から起動しないと同期されない**
2. 競合ダイアログで「ダウンロード」を選んだか
3. Playnite 拡張（Ludusavi for Playnite）を併用していないか（[理由](save-sync.md#playnite-拡張は使わない)）

---

## 参考

- [cnc-ddraw: 起動しないときの報告方法（デバッグログ版の入手先）](https://github.com/FunkyFr3sh/cnc-ddraw/issues/44)
