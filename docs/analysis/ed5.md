# `ED5_XP.EXE` の解析結果

英雄伝説V「海の檻歌」。DEP・マニフェストなどの共通仕様は[タイトル間の差異と共通仕様](README.md)を参照。
**実行ファイル自身が `DDRAW.dll` を import し（ED3 と同じ）、設定はレジストリに保存する（ED4 と同じ）。**
両方の方式が混在するため、ED3 / ED4 のスクリプトは流用できない。

## フォルダ構成

```
ED5_XP.EXE      815,104     ← 本体
ED5_CFG.EXE      57,344     ← 環境設定ツール（別プロセス。ビルドは 2003-02-05、"CONFIG" 1.00）
ED5_XP.GDF      327,680
FALCOM.INF        3,661
ED5_DT00..10.DAT            ← データ
ED5_DT07/08/10.M, .W        ← BGM のループ情報 (MIDI 用 / WAVE 用)
MIDI_GM/                    ← BGM (*.MID)
WAVEDVD/                    ← BGM (*.WAV)
```

**`DLLDV\` は存在しない。** ED4 のような描画ドライバ DLL の仕組みを持たない。

## インポート（抜粋）

```
DDRAW.dll     DirectDrawCreate              ← exe 自身が import（ED3 と同じ）
DSOUND.dll    DirectSoundCreate
DINPUT.dll    DirectInputCreateA
WINMM.dll     timeSetEvent, timeGetTime, midiStream*, joyGetPosEx,
              auxGetVolume, auxSetVolume, mciSendCommandA, mmio*
MSACM32.dll   acmStreamOpen, acmStreamConvert, ...
AVIFIL32.dll  AVIFileOpenA, AVIStreamGetFrame, ...
ADVAPI32.dll  RegCreateKeyExA, RegSetValueExA, RegQueryValueExA, RegCloseKey
SHELL32.dll   SHGetSpecialFolderLocation, SHGetPathFromIDListA, SHGetMalloc
GDI32.dll     CreatePalette, SelectPalette, GetSystemPaletteEntries,
              CreateDIBSection, BitBlt, ...
```

設定への影響:

| 仕様 | 影響 |
|---|---|
| `DDRAW.dll` の呼び出し元は**実行ファイル自身** | 置換用の `ddraw.dll` はゲームフォルダの直下に配置する。ED4 のような `DLLDV\` の考慮は不要 |
| `CreatePalette` / `SelectPalette` / `GetSystemPaletteEntries` を使う | **パレット（8bit）前提の描画。** 後述の `SetDisplayMode` の指定と一致する |

## 画面モード

**640x480 (4:3) 固定 / 8bit。排他フルスクリーンのみ。**

`DirectDrawCreate` のあと `QueryInterface` で `IID_IDirectDraw2`
（`b3a6f3e0-2b43-11cf-a2de-00aa00b93356`）を取り、`0x0042a3d0` の初期化関数で:

```
SetCooperativeLevel(hwnd, 0x11)       ; DDSCL_EXCLUSIVE | DDSCL_FULLSCREEN
SetDisplayMode(640, 480, 8, 60, 0)    ; 失敗したら
SetDisplayMode(640, 480, 8,  0, 0)    ; リフレッシュレート指定なしで再試行
```

オープニング用の別経路（ウィンドウクラス名 `"Open"`、`0x0046dd` 付近）のみ、16bit を先に試す:

```
SetDisplayMode(640, 480, 16, 0, 0)    ; 失敗したら
SetDisplayMode(640, 480,  8, 0, 0)
```

どちらも失敗すると `"DirectDraw Init FAILED"` のメッセージボックスが表示される。

| 仕様 | 影響 |
|---|---|
| 本編が要求する色深度は **8bit** | **Windows 8 以降のデスクトップは 32bit 固定で、8bit の画面モードは存在しない。** cnc-ddraw が事実上の必須条件 |
| 16bit を要求するのはオープニングの経路のみ | **ED5 には `16BITCOLOR` を設定しない。** 16bit を前提とするのは ED4 の描画ドライバ（[ED4 のドライバ](ed4.md#dlldv動的ロードされるドライバ)） |
| 排他フルスクリーン (`DDSCL_EXCLUSIVE`) を要求する | `nonexclusive=true` が必要（[アスペクト比の維持](../settings.md#アスペクト比の維持)） |
| 解像度は 640x480 | **4:3 固定**（ED3 / ED4 と同じ） |

`DDSCL_NORMAL`（ウィンドウ）側の分岐もコード上は存在するが、それを選ぶフラグ
（`0x004becf9`）は WinMain で `1` に初期化されたあと、`0` を書き込む箇所が存在しない。
`ED5_CFG.EXE` のダイアログにもスクリーンモードの項目はない。
→ **ゲーム側にウィンドウモードはない。** ウィンドウ表示は cnc-ddraw で実現する。

## 入力

ED4 のような入力ドライバ DLL（`DLLDV\DXIDev`）を持たず、`ED5_XP.EXE` 自身が import している。

```
DINPUT.dll    DirectInputCreateA                        ← DirectInput 5 (dwVersion = 0x0500)。dinput8 ではない
WINMM.dll     joyGetNumDevs, joyGetPosEx, joyGetDevCapsA ← Windows 3.1 時代のジョイスティック API
```

**キーボードは DirectInput、ジョイスティックは WinMM のみを使用する**（逆アセンブルで確認済み）。

### 初期化シーケンス

`0x450660` 付近で処理する。`/LOG` を指定して起動すると、引用符内の文言がログに出力される。

```
InitInput
  DirectInput (0x4d14d0) == 0  →  "DirectInput Disable"
  else  0x42b8d0:
    DirectInputCreateA(hInst, 0x500, &lpDI, NULL)          ; 0x49f9a8 の thunk 経由
    lpDI->CreateDevice(GUID_SysKeyboard, &dev, NULL)       ; GUID_SysKeyboard (0x4ac708) しか参照しない
    dev->SetDataFormat(...)                                 ; c_dfDIKeyboard 相当
    dev->SetCooperativeLevel(hwnd, 6)                       ; DISCL_NONEXCLUSIVE | DISCL_FOREGROUND
    dev->Acquire()                                          → "Direct Input OK"
InitJoyStick  0x42c0b0:
  n = joyGetNumDevs()                                       → "JoyStickNum = n"
  for id in 0..n-1:
      if joyGetPosEx(id, {dwSize=0x34, dwFlags=0x8ff}) == JOYERR_NOERROR: break   ; 最初に成功した 1 台
  使う ID → 0x4d6918。初期化時の dwXpos / dwYpos を中央値として保存 (0x4d6928 / 0x4d692c)
  joyGetDevCapsA(id, &caps, 0x194)  → wXmax-wXmin, wYmax-wYmin を保存 (0x4d6948 / 0x4d694c)
  成功なら 0x4d68f1 = 1
```

`.rdata` には `GUID_SysMouse` / `GUID_Joystick` / `IID_IDirectInput2A` / `IID_IDirectInputDevice2A` も
入っているが、**コードから参照されているのは `GUID_SysKeyboard` のみ。**
DirectInput でジョイスティックを列挙する経路は存在しない。

### ポーリング

`0x42c190` の関数で処理する。

```
Joystick 設定 (0x4d14d4) == 0 or 初期化失敗 (0x4d68f1 == 0)  →  入力なし
joyGetPosEx(id, {dwFlags = 0x883})       ; JOY_RETURNX | JOY_RETURNY | JOY_RETURNBUTTONS | JOY_USEDEADZONE
x = ((dwXpos - 中央X) << 8) / Xレンジ     ; -128..128 相当
y = 同様
x < -64 → 左(0x04)   x > 64 → 右(0x08)
y < -64 → 上(0x01)   y > 64 → 下(0x02)
dwButtons bit0 → 0x20    dwButtons bit1 → 0x40
```

| 仕様 | 影響 |
|---|---|
| ジョイスティックは **WinMM の `joyGetPosEx`** のみで読み取る | DirectInput / XInput の設定やシムは影響しない。有効なのは **WinMM 層**への対処（joy.cpl の「優先デバイス」、`winmm.dll` の差し替え） |
| **最初に `joyGetPosEx` が成功した ID** を使用する。軸やボタンの有無は確認しない | 入力を持たない HID が先に応答すると、そのデバイスに固定され、以後の入力は検出されない。ハンドヘルド端末で発生する（[対処手順](../../games/ed5/gamepad.md#2-ハンドヘルド端末の設定rog-xbox-ally-など)） |
| `JOY_RETURNPOV` を要求しない | **POV ハット（十字キー）は非対応。** X/Y 軸（左スティック）のみ対応 |
| ボタンは bit0 / bit1 のみ参照する | **ボタン 1・2 のみ対応** |
| 中央値は起動時の位置 | 起動時にスティックが傾いていると、以後の判定に偏りが生じる |
| `DirectInput` 設定はキーボードの入力方式のみを切り替える | OFF にすると `GetAsyncKeyState` 経路になる。**ジョイスティックには無関係** |
| `Joystick` 設定はゲーム内メニューでも切り替わる（`0x41d3ce` 付近で 0x4d14d4 を書く） | レジストリ値と食い違っていてもゲーム内で ON にできる |

**WinMM でジョイスティックを読み取るのは ED5 のみ。**

## 設定の保存先

**`HKEY_CURRENT_USER\SOFTWARE\FALCOM\ED5_XP`**

`ED5_CFG.EXE` の設定テーブル（`0x00409110` 以降）から取得した値名・選択肢・既定値:

| 値名 | 型 | 項目 | 値 | 既定 |
|---|---|---|---|---|
| `DirectSound` | DWORD | DirectSound | `1`=ON / `0`=OFF | `1` |
| `SE` | DWORD | 効果音 | `1`=ON / `0`=OFF | `1` |
| `Joystick` | DWORD | ｼﾞｮｲｽﾃｨｯｸ | `1`=ON / `0`=OFF | `1` |
| `DirectInput` | DWORD | DirectInput | `1`=ON / `0`=OFF | `1` |
| **`Flip`** | DWORD | 描画速度固定 | `1`=自動 / `0`=同期 | `1` |
| **`Surface`** | DWORD | VRAM | `1`=ビデオ / `0`=メイン | `1` |
| `BgmVolume` / `SEVolume` | DWORD | BGM / 効果音ﾎﾞﾘｭｰﾑ | 上限 `9` | `9` |
| **`Frame`** | DWORD | 描画精度 | `0`=標準 / `1`=少し粗い / `2`=粗い | `0` |
| `BGM` | DWORD | BGM | `0`=なし / `1`=WAVE / `2`=MIDI | `1` |

ON / OFF の対応は、次の処理から確認した。テーブルの各エントリは
`{値名, 第1コントロールID, 第2コントロールID, 既定値}` の 16 バイトで、
`0x00401561` のループが

```
SendDlgItemMessage(id1, BM_SETCHECK, value)
SendDlgItemMessage(id2, BM_SETCHECK, (value == 0))
```

を呼ぶ。**非 0 ならダイアログ上の第1選択肢が選ばれる。**

**`ScreenMode` と `EnableDirect3D` は存在しない。**
画面モードは実行ファイル側で固定されており、Direct3D を使用する経路もない。

**設定はレジストリに保存され、セーブデータのフォルダには含まれない。**
→ セーブ同期での除外指定は不要（[`config.yaml` への追加内容](../save-sync.md#configyaml-への追加内容)）。

## 進行速度

設定項目は `Frame`。`ED5_CFG.EXE` の「描画精度」の値で、ED3 の `FRAME` に相当する速度・品質の設定。

| `Frame` | 描画精度 |
|---|---|
| `0`（既定） | 標準 |
| `1` | 少し粗い |
| `2` | 粗い |

> `0`〜`2` の各値が体感速度に与える影響は未確認。

## セーブデータの保存先

埋め込み文字列 `\Application Data\FALCOM\` と `ED5_XP\ED5SD000.DAT`、
および `FALCOM.INF` の `MKDIR %UserPath%ED5_XP`。

→ **`%APPDATA%\FALCOM\ED5_XP`**（フォルダ**直下**に `ED5SD000.DAT` 形式で置かれる）

ED3 / ED4 と異なり、サブフォルダを作成しない（[タイトル間の差異](README.md#タイトル間の差異)）。

スクリーンショットは `BMP\ED5_%02d-%02d-%02d-%02d-%02d.BMP` で、
**ゲームフォルダ**に保存されるため同期の対象外。

## デバッグログ

コマンドライン引数に `/LOG` があると（`0x45046e` で `strstr`）、`ED5TXT.LOG` に初期化の各段階
（`InitJoyStick` / `JoyStickNum = n` / `Direct Input OK` など）を出力する。
出力先はカレントディレクトリとみられるが未確認。`/SOUND_OFF` も同じ場所で解釈される。
