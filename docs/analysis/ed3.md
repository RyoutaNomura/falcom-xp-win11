# `ED3_WIN.EXE` の解析結果

英雄伝説III「白き魔女」。DEP・マニフェストなどの共通仕様は[タイトル間の差異と共通仕様](README.md)を参照。

ED4 / ED5 と異なり、逆アセンブルによる解析は未実施。

## インポート（抜粋）

```
DDRAW.dll     DirectDrawCreate                    ← DirectDraw 1 のみ。7 の API は使わない
DSOUND.dll    DirectSoundCreate
DINPUT.dll    DirectInputCreateA
WINMM.dll     timeSetEvent, timeKillEvent,
              timeBeginPeriod, timeEndPeriod, timeGetTime
```

**`ED3_WIN.EXE` 自身が `DDRAW.dll` を import している。**

## 画面

640x480 (4:3) 固定。色深度は未確認。

## 入力

`DirectInputCreateA` を import していて、`joyGetPosEx` は import していない。
ゲームパッドの入力は DirectInput とみられるが、詳細は未解析。[ED5 の入力方式](ed5.md#入力directinput--winmm)とは異なる。

## 設定・セーブデータの保存先

`fsetup.dll` を動的ロードして `GetUserPath` を呼ぶ。埋め込まれているベース文字列:

```
Application Data\FALCOM\
```

同梱の `FALCOM.INF` の定義:

```
%UserPath%ED3_XP\SAVEDATA
```

→ 実体は **`%APPDATA%\FALCOM\ED3_XP\SAVEDATA`**

## 設定ファイル `ED3_CFG.INI`

**`%APPDATA%\FALCOM\ED3_XP\SAVEDATA\ED3_CFG.INI`**

```ini
[新・英雄伝説 III 「白き魔女」]
BGM=WAVE
SE=ON
Joystick=ON
Video=ON
DSound=ON
BGM VOL=9  SE VOL=9
FRAME=8
```

**設定ファイルがセーブデータと同じフォルダにある。**
→ セーブ同期での除外指定が必要（[`config.yaml` への追加内容](../save-sync.md#configyaml-への追加内容)）。

## `FRAME`（進行速度）

ゲーム内「環境設定 → 画面描画」の値。**移動1歩あたりの補間コマ数。**
FPS には上限があるため:

```
体感速度  ∝  FPS ÷ FRAME
```

| `FRAME` | 相対速度 |
|---|---|
| 8（初期値） | 1.0 |
| 4 | 2.0 |
| 2 | 4.0 |

値が小さいほど進行が速くなり、アニメーションの滑らかさは低下する。
