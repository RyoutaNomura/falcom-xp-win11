# `ED3_WIN.EXE` の解析結果

英雄伝説III「白き魔女」。DEP・マニフェストなどの共通仕様は[タイトル間の差異と共通仕様](README.md)を参照。
**実行ファイル自身が `DDRAW.dll` を import し、設定は INI ファイルに保存する。**
ED4 / ED5 と異なり、逆アセンブルによる解析は未実施。

## フォルダ構成

```
ED3_WIN.EXE     389,120     ← 本体
ED3_WIN.GDF     327,680
FALCOM.INF        3,437
FALCOM.BMP       72,788
ED3_DT00..21.DAT            ← データ
MIDI/                       ← BGM (*.MID)
WAVE/                       ← BGM (*.WAV)
```

環境設定ツールは付属しない。設定はゲーム内で行う。

## インポート（抜粋）

```
DDRAW.dll     DirectDrawCreate                    ← DirectDraw 1 のみ。7 の API は使わない
DSOUND.dll    DirectSoundCreate
DINPUT.dll    DirectInputCreateA
WINMM.dll     timeSetEvent, timeKillEvent,
              timeBeginPeriod, timeEndPeriod, timeGetTime
```

設定への影響:

| 仕様 | 影響 |
|---|---|
| `DDRAW.dll` の呼び出し元は**実行ファイル自身** | 置換用の `ddraw.dll` はゲームフォルダの直下に配置する |

## 画面モード

**640x480 (4:3) 固定。** 色深度は未確認。

## 入力

`DirectInputCreateA` を import していて、`joyGetPosEx` は import していない。
ゲームパッドの入力は DirectInput とみられるが、詳細は未解析。[ED5 の入力方式](ed5.md#入力)とは異なる。

## 設定の保存先

**`%APPDATA%\FALCOM\ED3_XP\SAVEDATA\ED3_CFG.INI`**

設定例:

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

**設定ファイルはセーブデータと同じフォルダに保存される。**
→ セーブ同期での除外指定が必要（[`config.yaml` への追加内容](../save-sync.md#configyaml-への追加内容)）。

## 進行速度

設定項目は `FRAME`。ゲーム内「環境設定 → 画面描画」の値で、**移動1歩あたりの補間コマ数**を表す。
FPS には上限があるため:

```
体感速度  ∝  FPS ÷ FRAME
```

| `FRAME` | 相対速度 |
|---|---|
| `8`（初期値） | 1.0 |
| `4` | 2.0 |
| `2` | 4.0 |

値が小さいほど進行が速くなり、アニメーションの滑らかさは低下する。

## セーブデータの保存先

`fsetup.dll` を動的ロードして `GetUserPath` を呼ぶ。埋め込まれているベース文字列:

```
Application Data\FALCOM\
```

`FALCOM.INF` の定義:

```
MKDIR  %UserPath%ED3_XP
MKDIR  %UserPath%ED3_XP\SAVEDATA
```

→ **`%APPDATA%\FALCOM\ED3_XP\SAVEDATA`**
