# 実行ファイルの解析結果

実行ファイルを直接解析して確認した仕様。
**推測ではなく、PE ヘッダ・インポートテーブル・リソース・逆アセンブルから読んだ事実。**
確定していないことは、その場に「未確認」「未解析」と書く。

ここの事実が、[設定する値](../settings.md)・[セーブ同期](../save-sync.md)・[パッドの対処](../gamepad.md)の根拠になる。
設定のしかたを知りたいだけなら、読む必要は無い。

| | 内容 |
|---|---|
| このページ | [3 本の違い](#3-本の違い) と [共通事項](#共通事項) |
| [ed3.md](ed3.md) | 英雄伝説III「白き魔女」 `ED3_WIN.EXE` |
| [ed4.md](ed4.md) | 英雄伝説IV「朱紅い雫」 `ED4_XP.EXE` |
| [ed5.md](ed5.md) | 英雄伝説V「海の檻歌」 `ED5_XP.EXE` |

## 3 本の違い

**同じシリーズでも作りが違い、1 本の設定をほかの 2 本に流用できない。**

| | ED3 | ED4 | ED5 |
|---|---|---|---|
| `DDRAW.dll` を呼ぶもの | exe 自身 | `DLLDV\` の DLL | exe 自身 |
| 解像度 | 640x480 | 640x480 | 640x480 |
| 色深度 | 未確認 | 16bit | 8bit (256色) |
| ゲーム側の画面モード設定 | 無し | `ScreenMode`（ウィンドウ / フルスクリーン） | 無し（排他フルスクリーン固定） |
| 環境設定ツール | 無し（ゲーム内で設定） | `ED4_ENV.EXE` | `ED5_CFG.EXE` |
| 設定の保存先 | `ED3_CFG.INI`（セーブと同じフォルダ） | レジストリ `HKCU\SOFTWARE\FALCOM\ED4_XP` | レジストリ `HKCU\SOFTWARE\FALCOM\ED5_XP` |
| セーブ（`%APPDATA%\FALCOM\` の下） | `ED3_XP\SAVEDATA` | `ED4_XP\SaveData` | `ED5_XP` 直下 |
| パッドの読み方 | DirectInput とみられる（未解析） | `DLLDV\DXIDev`（DirectInput） | WinMM |

この違いから決まること:

| | ED3 | ED4 | ED5 |
|---|---|---|---|
| 互換性レイヤーの `16BITCOLOR` | 不要 | **必要** | 不要 |
| 設定ファイルを同期から外す指定 | **必要** | 不要 | 不要 |

## 共通事項

| | `ED3_WIN.EXE` | `ED4_XP.EXE` | `ED5_XP.EXE` |
|---|---|---|---|
| サイズ | 389,120 バイト | 933,888 バイト | 815,104 バイト |
| ビルド日時 | 2007-03-05 | 2007-03-05 | 2007-03-05 |
| リンカ | MSVC 6.0 | MSVC 6.0 | MSVC 6.0 |
| バージョン | Ver 1.14 | 1.0.1.0 | 1.0.1.2 |
| サブシステム | GUI (2) | GUI (2) | GUI (2) |
| DEP (`NXCOMPAT`) | **false** | **false** | **false** |
| 埋め込みマニフェスト | **なし** | **なし** | **なし** |
| ファイル名のインストーラ検出語 | なし | なし | なし |
| `QueryPerformanceCounter` の import | **なし** | **なし** | **なし** |

この表から確定すること:

| 事実 | 帰結 |
|---|---|
| `NXCOMPAT` = false | **DEP は適用されない。** DEP 関連の設定は動作に影響しない |
| マニフェストが無く、ファイル名にも `setup` / `install` を含まない | **昇格要求は実行ファイル由来ではない。** Windows のインストーラ検出でもない。昇格が起きるなら原因は互換性レイヤー側 |
| `QueryPerformanceCounter` を import していない | **`QueryPerformanceCounter` / `QueryPerformanceFrequency` の戻り値を細工する時間伸縮ツールは原理的に効かない。** タイミングは `timeGetTime` / `timeSetEvent` 系（`WINMM.dll`） |
