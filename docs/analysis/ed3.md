# `ED3_WIN.EXE` の解析結果

## インポート（抜粋）

```
DDRAW.dll     DirectDrawCreate                    ← DirectDraw 1 のみ。7 の API は使わない
DSOUND.dll    DirectSoundCreate
DINPUT.dll    DirectInputCreateA
WINMM.dll     timeSetEvent, timeKillEvent,
              timeBeginPeriod, timeEndPeriod, timeGetTime
```

**`ED3_WIN.EXE` 自身が `DDRAW.dll` を import している。**

## 設定・セーブの保存先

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
→ セーブ同期の際に除外指定が必要になる（[save-sync](../save-sync.md)）。

## `FRAME` = 進行速度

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

小さくするほど速くなり、アニメーションはカクつく。
