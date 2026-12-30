# 実行ファイルの解析結果

実行ファイルを直接解析して確認した仕様。
**推測ではなく、PE ヘッダ・インポートテーブル・リソース・逆アセンブルから読んだ事実。**

ここで確定した事実が、[setup.md](../setup.md) の設定すべての根拠になる。

| | 内容 |
|---|---|
| [共通事項](#共通事項) | 3 本を並べた比較 |
| [ed3.md](ed3.md) | 英雄伝説III「白き魔女」 `ED3_WIN.EXE` |
| [ed4.md](ed4.md) | 英雄伝説IV「朱紅い雫」 `ED4_XP.EXE` |
| [ed5.md](ed5.md) | 英雄伝説V「海の檻歌」 `ED5_XP.EXE` |

---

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
