# `ED5_XP.EXE` の解析結果

**ED3 型（exe 自身が `DDRAW.dll` を import）と ED4 型（設定はレジストリ）の混在。**
ED3 / ED4 のどちらのスクリプトをそのまま流用してもいけない。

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

**`DLLDV\` が無い。** ED4 のような描画ドライバ DLL の仕組みを持たない。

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

確定すること:

| 事実 | 帰結 |
|---|---|
| `DDRAW.dll` を呼ぶのは **exe 自身** | 差し替え用の `ddraw.dll` はゲーム直下でそのまま効く。ED4 のような `DLLDV\` の考慮は要らない |
| `CreatePalette` / `SelectPalette` / `GetSystemPaletteEntries` を使う | **パレット（8bit）前提の描画。** 下の `SetDisplayMode` と一致する |

## 画面モード — 640x480 / **8bit (256色)** の排他フルスクリーン固定

`DirectDrawCreate` のあと `QueryInterface` で `IID_IDirectDraw2`
（`b3a6f3e0-2b43-11cf-a2de-00aa00b93356`）を取り、`0x0042a3d0` の初期化関数で:

```
SetCooperativeLevel(hwnd, 0x11)       ; DDSCL_EXCLUSIVE | DDSCL_FULLSCREEN
SetDisplayMode(640, 480, 8, 60, 0)    ; 失敗したら
SetDisplayMode(640, 480, 8,  0, 0)    ; リフレッシュレート指定なしで再試行
```

オープニング用の別経路（ウィンドウクラス名 `"Open"`、`0x0046dd` 付近）だけは 16bit を先に試す:

```
SetDisplayMode(640, 480, 16, 0, 0)    ; 失敗したら
SetDisplayMode(640, 480,  8, 0, 0)
```

どちらも失敗すると `"DirectDraw Init FAILED"` のメッセージボックスが出る。

| 事実 | 帰結 |
|---|---|
| 本編が要求する色深度は **8bit** | **Windows 8 以降のデスクトップは 32bit 固定で、8bit の画面モードは存在しない。** cnc-ddraw が事実上の必須条件 |
| 16bit を要求するのはオープニングの経路だけ | **`16BITCOLOR` は ED5 には当てない。** 16bit 前提なのは ED4 の描画ドライバの話（[analysis/ed4](ed4.md)） |
| 排他フルスクリーン (`DDSCL_EXCLUSIVE`) を取りにいく | `nonexclusive=true` が要る（[setup 2.1](../setup.md#21-アスペクト比--maintas--aspect_ratio--nonexclusive)） |
| 解像度は 640x480 | **4:3 固定**（ED3 / ED4 と同じ） |

`DDSCL_NORMAL`（ウィンドウ）側の分岐もコード上は存在するが、それを選ぶフラグ
（`0x004becf9`）は WinMain で `1` に初期化されたあと、`0` を書く箇所がどこにも無い。
`ED5_CFG.EXE` のダイアログにもスクリーンモードの項目が無い。
→ **ゲーム側にウィンドウモードは無い。** 表示のウィンドウ化は cnc-ddraw 側で作る。

## 設定の保存先は**レジストリ**

**`HKEY_CURRENT_USER\SOFTWARE\FALCOM\ED5_XP`**

`ED5_CFG.EXE` の設定テーブル（`0x00409110` 以降）から読んだ値名・選択肢・既定値:

| 値名 | 型 | ダイアログ上の項目 | 値 | 既定 |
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

ON/OFF の対応は推測ではない。テーブルの各エントリは
`{値名, 第1コントロールID, 第2コントロールID, 既定値}` の 16 バイトで、
`0x00401561` のループが

```
SendDlgItemMessage(id1, BM_SETCHECK, value)
SendDlgItemMessage(id2, BM_SETCHECK, (value == 0))
```

を呼ぶ。**非 0 ならダイアログ上の第1選択肢が選ばれる。**

**`ScreenMode` も `EnableDirect3D` も無い。** ED4 で必要だった設定が ED5 には存在しない
（画面モードは exe 側で固定、Direct3D を使う経路が無い）。

> `Frame`（描画精度）が ED3 の `FRAME` に当たる速度・品質の調整だが、
> `0`〜`2` が体感速度にどう効くかは実際に試して決める。

## 入力 — exe 自身が DirectInput と WinMM を直接呼ぶ

ED4 のような入力ドライバ DLL（`DLLDV\DXIDev`）を持たず、`ED5_XP.EXE` 自身が import している。

```
DINPUT.dll    DirectInputCreateA                        ← DirectInput 5 (dwVersion = 0x0500)。dinput8 ではない
WINMM.dll     joyGetNumDevs, joyGetPosEx, joyGetDevCapsA ← Windows 3.1 時代のジョイスティック API
```

**DirectInput はキーボード専用、ジョイスティックは WinMM 専用。** 逆アセンブルで確定。

### 初期化の順序（`0x450660` 付近。`/LOG` 付きで起動すると同じ文言がログに出る）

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
入っているが、**コードから参照されているのは `GUID_SysKeyboard` だけ。**
DirectInput でジョイスティックを列挙する経路は存在しない。

### ポーリング（`0x42c190`）

```
Joystick 設定 (0x4d14d4) == 0 or 初期化失敗 (0x4d68f1 == 0)  →  入力なし
joyGetPosEx(id, {dwFlags = 0x883})       ; JOY_RETURNX | JOY_RETURNY | JOY_RETURNBUTTONS | JOY_USEDEADZONE
x = ((dwXpos - 中央X) << 8) / Xレンジ     ; -128..128 相当
y = 同様
x < -64 → 左(0x04)   x > 64 → 右(0x08)
y < -64 → 上(0x01)   y > 64 → 下(0x02)
dwButtons bit0 → 0x20    dwButtons bit1 → 0x40
```

| 事実 | 帰結 |
|---|---|
| ジョイスティックは **WinMM の `joyGetPosEx`** でしか読まない | DirectInput / XInput の設定やシムは効かない。効くのは **WinMM 層**（joy.cpl の「優先デバイス」、`winmm.dll` の差し替え） |
| **最初に `joyGetPosEx` が成功した ID** を使う。軸やボタンを持つかは見ない | 空の HID が先に見えると、そこに固定されて以後の入力は読まれない。ハンドヘルド端末で起きる（[gamepad](../gamepad.md)） |
| `JOY_RETURNPOV` を要求しない | **POV ハット（十字キー）は読まない。** X/Y 軸（左スティック）だけ |
| ボタンは bit0 / bit1 のみ | **ボタン 1・2 しか使わない** |
| 中央値は起動時の位置 | 起動時にスティックを倒していると以後ずれる |
| `DirectInput` 設定はキーボード入力の方式だけを切り替える | OFF にすると `GetAsyncKeyState` 経路になる。**ジョイスティックには無関係** |
| `Joystick` 設定はゲーム内メニューでも切り替わる（`0x41d3ce` 付近で 0x4d14d4 を書く） | レジストリ値と食い違っていてもゲーム内で ON にできる |

ED3 も exe 自身が `DirectInputCreateA` を呼ぶが `joyGetPosEx` は import していないので、
ジョイスティックの読み方は ED5 と違う（ED3 の解析は未実施）。ED4 は `DLLDV\DXIDev`（[analysis/ed4](ed4.md#dlldv--実行時にロードされるドライバ)）。
**3 本のうち WinMM でジョイスティックを読むのは ED5 だけ。**

### デバッグログ

コマンドライン引数に `/LOG` があると（`0x45046e` で `strstr`）、`ED5TXT.LOG` に初期化の各段階
（`InitJoyStick` / `JoyStickNum = n` / `Direct Input OK` など）を書き出す。
出力先はカレントディレクトリと見られるが未確認。`/SOUND_OFF` も同じ場所で解釈される。

## セーブデータの保存先

埋め込み文字列 `\Application Data\FALCOM\` と `ED5_XP\ED5SD000.DAT`、
および `FALCOM.INF` の `MKDIR %UserPath%ED5_XP`。

→ **`%APPDATA%\FALCOM\ED5_XP`**（フォルダ**直下**に `ED5SD000.DAT` 形式で置かれる）

| | セーブの位置 |
|---|---|
| ED3 | `%APPDATA%\FALCOM\ED3_XP\SAVEDATA` |
| ED4 | `%APPDATA%\FALCOM\ED4_XP\SaveData` |
| **ED5** | **`%APPDATA%\FALCOM\ED5_XP`（サブフォルダ無し）** |

**設定がレジストリにあるので、ED3 のような同期の除外指定は不要**（[save-sync](../save-sync.md)）。
スクリーンショットは `BMP\ED5_%02d-%02d-%02d-%02d-%02d.BMP` で、
**ゲームフォルダ側**なので同期の対象外。
