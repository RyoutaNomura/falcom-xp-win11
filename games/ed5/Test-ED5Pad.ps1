<#
.SYNOPSIS
  英雄伝説V「海の檻歌」でゲームパッドが効かないときの確認（何も変更しない）

.DESCRIPTION
  ED5_XP.EXE がパッドを選ぶ処理を、そのまま再現して表示する。
  ED5 はパッドを WinMM の joyGetPosEx だけで読み、起動時に
  ID 0 から順に試して最初に応答した 1 台に固定する（docs/analysis.md 1.4）。

  1. レジストリの Joystick / DirectInput の値と、キーの最終更新時刻
  2. WinMM から見えるジョイスティックと、ED5 が選ぶ装置
  3. 選ばれた装置の入力を数秒間表示（スティックとボタンを動かして確認）。
     Windows は前面ウィンドウを持たないプロセスに WinMM のパッド入力を渡さないので、
     小さなウィンドウを開いて前面にある間だけ読む（ターミナルからでは入力ゼロに見える）
  4. WinMM の ID と装置の対応（レジストリ）
  5. 接続中のゲームコントローラー
  6. 入力を横取りしうる常駐ソフト

  読み取りだけで、ファイル・レジストリ・設定は一切変更しない。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Test-ED5Pad.ps1
  powershell -ExecutionPolicy Bypass -File .\Test-ED5Pad.ps1 -Seconds 20
#>
[CmdletBinding()]
param(
    # 入力を表示する秒数。0 なら表示しない
    [int] $Seconds = 10
)

$ErrorActionPreference = 'Stop'

function Write-Head([string] $t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Write-Ok  ([string] $t) { Write-Host "  [OK]   $t" -ForegroundColor Green }
function Write-Ng  ([string] $t) { Write-Host "  [NG]   $t" -ForegroundColor Red }
function Write-Inf ([string] $t) { Write-Host "         $t" -ForegroundColor Gray }

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Ed5WinMM {
    [StructLayout(LayoutKind.Sequential)]
    public struct JOYINFOEX {
        public uint dwSize, dwFlags, dwXpos, dwYpos, dwZpos, dwRpos, dwUpos, dwVpos,
                    dwButtons, dwButtonNumber, dwPOV, dwReserved1, dwReserved2;
    }
    // 表示用の名前は W 版で取る。A 版は szPname が 32 バイトで、日本語名が 2 バイト文字の途中で切れて化ける
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct JOYCAPSW {
        public ushort wMid, wPid;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szPname;
        public uint wXmin, wXmax, wYmin, wYmax, wZmin, wZmax, wNumButtons, wPeriodMin, wPeriodMax,
                    wRmin, wRmax, wUmin, wUmax, wVmin, wVmax, wCaps, wMaxAxes, wNumAxes, wMaxButtons;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]  public string szRegKey;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szOEMVxD;
    }
    [DllImport("winmm.dll")] public static extern uint joyGetNumDevs();
    [DllImport("winmm.dll")] public static extern uint joyGetPosEx(uint id, ref JOYINFOEX ji);
    [DllImport("winmm.dll", CharSet = CharSet.Unicode)] public static extern uint joyGetDevCapsW(UIntPtr id, ref JOYCAPSW jc, uint cb);

    // キーの最終書き込み時刻（ED5 は終了時に設定を書き戻すので、いつ変わったかの手がかりになる）
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)]
    public static extern int RegOpenKeyEx(UIntPtr hKey, string subKey, int options, int sam, out UIntPtr result);
    [DllImport("advapi32.dll")]
    public static extern int RegQueryInfoKey(UIntPtr hKey, IntPtr a, IntPtr b, IntPtr c, IntPtr d, IntPtr e,
                                             IntPtr f, IntPtr g, IntPtr h, IntPtr i, IntPtr j, out long lastWrite);
    [DllImport("advapi32.dll")] public static extern int RegCloseKey(UIntPtr hKey);
    public static DateTime? KeyLastWrite(string subKey) {
        UIntPtr h;
        if (RegOpenKeyEx(new UIntPtr(0x80000001u), subKey, 0, 0x20019, out h) != 0) return null;   // HKCU, KEY_READ
        try {
            long ft;
            if (RegQueryInfoKey(h, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero,
                                IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, out ft) != 0) return null;
            return DateTime.FromFileTime(ft);
        } finally { RegCloseKey(h); }
    }
}
"@

# ED5 が使う値（0x42c0b0 / 0x42c190 の逆アセンブルより）
$ED5_INIT_FLAGS = 0x8ff   # JOY_RETURNALL
$ED5_POLL_FLAGS = 0x883   # X | Y | BUTTONS | USEDEADZONE（POV は要求しない）
$JOY_RETURNPOV  = 0x40

function Get-Pos([uint32] $id, [uint32] $flags) {
    $ji = New-Object Ed5WinMM+JOYINFOEX
    $ji.dwSize  = 52
    $ji.dwFlags = $flags
    $rc = [Ed5WinMM]::joyGetPosEx($id, [ref] $ji)
    [pscustomobject]@{ Rc = $rc; Info = $ji }
}
function Get-Caps([uint32] $id) {
    $jc = New-Object Ed5WinMM+JOYCAPSW
    $rc = [Ed5WinMM]::joyGetDevCapsW([UIntPtr]::new($id), [ref] $jc, [uint32][Runtime.InteropServices.Marshal]::SizeOf($jc))
    if ($rc -ne 0) { return $null }
    $jc
}
$rcName = @{ 0 = 'OK'; 2 = 'BADDEVICEID'; 6 = 'NODRIVER'; 11 = 'INVALPARAM'; 165 = 'PARMS'; 167 = 'UNPLUGGED' }

# ---------------------------------------------------------------------------
Write-Head '1. レジストリ HKCU\SOFTWARE\FALCOM\ED5_XP'
$key = 'HKCU:\SOFTWARE\FALCOM\ED5_XP'
if (Test-Path -LiteralPath $key) {
    $g = Get-ItemProperty -LiteralPath $key
    foreach ($n in 'Joystick', 'DirectInput') {
        if ($g.PSObject.Properties.Name -contains $n) {
            $v = $g.$n
            if ($n -eq 'Joystick') {
                if ($v -ne 0) { Write-Ok "Joystick = $v（パッドを読む）" }
                else          { Write-Ng "Joystick = 0（パッドを読まない）。ED5_CFG.EXE かゲーム内の環境設定で「ジョイスティック」を「使用する」に" }
            } else {
                Write-Inf "DirectInput = $v（キーボードの読み方の設定。パッドとは無関係）"
            }
        } else {
            Write-Inf "$n は未設定（既定値 1 で動く）"
        }
    }
    $lw = [Ed5WinMM]::KeyLastWrite('SOFTWARE\FALCOM\ED5_XP')
    if ($lw) {
        Write-Inf ("キーの最終更新: {0:yyyy-MM-dd HH:mm:ss}（ED5_XP.EXE の終了時か ED5_CFG.EXE の保存時に書かれる）" -f $lw)
    }
} else {
    Write-Inf 'キーが無い（ED5_CFG.EXE を一度も保存していない）。既定値 Joystick=1 で動く'
}

# ---------------------------------------------------------------------------
Write-Head '2. WinMM から見えるジョイスティックと、ED5 が選ぶ装置'
$num = [Ed5WinMM]::joyGetNumDevs()
Write-Inf "joyGetNumDevs() = $num"
$picked = $null
$pickedCaps = $null
for ($id = 0; $id -lt $num; $id++) {
    $p = Get-Pos $id $ED5_INIT_FLAGS
    if ($p.Rc -ne 0) { continue }   # 応答しない ID は出さない
    $c = Get-Caps $id
    $desc = if ($c) {
        'MID={0:X4} PID={1:X4} 軸={2} ボタン={3} 名前="{4}" OEM="{5}"' -f $c.wMid, $c.wPid, $c.wNumAxes, $c.wNumButtons, $c.szPname, $c.szOEMVxD
    } else { '(joyGetDevCaps 失敗)' }
    if ($null -eq $picked) {
        $picked = $id
        $pickedCaps = $c
        Write-Host ("  ID {0,2}  ← ED5 はこれを使う  {1}" -f $id, $desc) -ForegroundColor Yellow
    } else {
        Write-Inf ("ID {0,2}  {1}" -f $id, $desc)
    }
}
if ($null -eq $picked) {
    Write-Ng '応答するジョイスティックが無い。ED5 はパッドを使わない（起動時に 1 台も無いと、その後つないでも読まない）'
} elseif ($pickedCaps -and $pickedCaps.wNumAxes -lt 2) {
    Write-Ng 'ED5 が選ぶ装置に X/Y 軸が無い。別の装置が先頭にいる'
}

# ---------------------------------------------------------------------------
if ($null -ne $picked -and $Seconds -gt 0) {
    Write-Head "3. ID $picked の入力を $Seconds 秒表示（左スティック・十字キー・ボタンを動かす）"
    $c = Get-Caps $picked
    $p0 = Get-Pos $picked $ED5_INIT_FLAGS
    $cx = [int64]$p0.Info.dwXpos; $cy = [int64]$p0.Info.dwYpos
    $rx = [math]::Max([int64]1, [int64]$c.wXmax - [int64]$c.wXmin); $ry = [math]::Max([int64]1, [int64]$c.wYmax - [int64]$c.wYmin)
    Write-Inf ("中心（起動時の位置として ED5 が覚える値）: X={0} Y={1}  範囲: {2} x {3}" -f $cx, $cy, $rx, $ry)
    # Windows は前面ウィンドウを持たないプロセスに WinMM のパッド入力を渡さない
    # （X=32767 / Y=32767 / ボタン 0 のまま変わらない）。ターミナルから読むと、パッドが正常でも入力ゼロに見える。
    # ED5 も前面でしか読まないので、ED5 と同じく自分のウィンドウを前面に出し、その間だけ読む。
    Write-Inf '小さなウィンドウが開く。そのウィンドウを前面に置いたまま、左スティックとボタン 1・2 を動かす'
    Add-Type -AssemblyName System.Windows.Forms
    $form = New-Object Windows.Forms.Form
    $form.Text = 'ED5 パッド確認 — このウィンドウを前面に置いたまま操作する'
    $form.Width = 640; $form.Height = 170; $form.TopMost = $true; $form.StartPosition = 'CenterScreen'
    $lbl = New-Object Windows.Forms.Label
    $lbl.Dock = 'Fill'; $lbl.Font = New-Object Drawing.Font('MS Gothic', 12)
    $form.Controls.Add($lbl)
    $st = @{ Seen = @{}; Fg = 0; Bg = 0; Err = $null; End = (Get-Date).AddSeconds($Seconds) }
    $timer = New-Object Windows.Forms.Timer
    $timer.Interval = 50
    $timer.Add_Tick({
        $p = Get-Pos $picked ($ED5_POLL_FLAGS -bor $JOY_RETURNPOV)
        if ($p.Rc -ne 0) { $st.Err = $rcName[[int]$p.Rc]; $timer.Stop(); $form.Close(); return }
        $x = [math]::Truncate((([int64]$p.Info.dwXpos - $cx) * 256) / $rx)
        $y = [math]::Truncate((([int64]$p.Info.dwYpos - $cy) * 256) / $ry)
        $dir = @()
        if ($y -lt -64) { $dir += '上' }; if ($y -gt 64) { $dir += '下' }
        if ($x -lt -64) { $dir += '左' }; if ($x -gt 64) { $dir += '右' }
        $btn = @()
        if ($p.Info.dwButtons -band 1) { $btn += '決定(ボタン1)' }
        if ($p.Info.dwButtons -band 2) { $btn += 'キャンセル(ボタン2)' }
        $other = [int64]$p.Info.dwButtons -band 4294967292   # ボタン 1・2 以外
        $pov = if ($p.Info.dwPOV -ne 0xFFFF) { "十字キー=$($p.Info.dwPOV / 100)度（ED5 は読まない）" } else { '' }
        $fg = $null -ne [Windows.Forms.Form]::ActiveForm
        # 前面にない間の値は入力が来ないので数えない
        if ($fg) { $st.Fg++; foreach ($d in $dir + $btn) { $st.Seen[$d] = $true } } else { $st.Bg++ }
        $left = [math]::Max(0, [int]($st.End - (Get-Date)).TotalSeconds)
        $lbl.Text = ("生 X={0} Y={1}  方向[{2}]  ボタン[{3}]`r`nその他ボタン=0x{4:X}  {5}`r`n残り {6} 秒  {7}" -f
            $p.Info.dwXpos, $p.Info.dwYpos, ($dir -join ''), ($btn -join ' '), $other, $pov, $left,
            $(if ($fg) { '前面: 読める' } else { '前面にない: 入力は届かない。このウィンドウをクリック' }))
        if ((Get-Date) -ge $st.End) { $timer.Stop(); $form.Close() }
    })
    $form.Add_Shown({ $form.Activate(); $timer.Start() })
    [void]$form.ShowDialog()
    $timer.Dispose(); $form.Dispose()
    if ($st.Err) { Write-Ng "joyGetPosEx が失敗: $($st.Err)" }
    elseif ($st.Fg -eq 0) { Write-Ng 'ウィンドウが一度も前面にならなかったので確認できなかった' }
    elseif ($st.Seen.Count -gt 0) { Write-Ok ("ED5 に届く入力を確認: " + (($st.Seen.Keys | Sort-Object) -join ' ')) }
    else { Write-Ng 'ウィンドウが前面にあっても入力が一度も無かった。この装置は空か、別の装置' }
}

# ---------------------------------------------------------------------------
Write-Head '4. WinMM の ID と装置の対応（レジストリ）'
$mr = 'HKCU:\System\CurrentControlSet\Control\MediaResources\Joystick\DINPUT.DLL\CurrentJoystickSettings'
if (Test-Path -LiteralPath $mr) {
    $m = Get-ItemProperty -LiteralPath $mr
    $m.PSObject.Properties | Where-Object { $_.Name -match '^Joystick\d+OEMName$' } |
        ForEach-Object { Write-Inf ("{0} = {1}" -f $_.Name, $_.Value) }
} else { Write-Inf '対応表なし' }

# ---------------------------------------------------------------------------
Write-Head '5. 接続中のゲームコントローラー'
try {
    Get-PnpDevice -PresentOnly -ErrorAction Stop |
        # クラスを絞らないと USB ホストコントローラーや I2C コントローラーまで拾う
        Where-Object { $_.Class -match '^(XnaComposite|XboxComposite)$' -or
                       ($_.Class -match '^(HIDClass|Bluetooth|USB)$' -and
                        $_.FriendlyName -match 'game ?pad|xbox|joystick|wireless controller|dualsense|dualshock|gulikit|8bitdo|ゲーム' -and
                        $_.FriendlyName -notmatch 'Host Controller|Root Hub') } |
        Sort-Object Class, FriendlyName |
        ForEach-Object { Write-Inf ("[{0}] {1}  ({2})" -f $_.Status, $_.FriendlyName, $_.Class) }
} catch { Write-Inf "Get-PnpDevice が使えない: $($_.Exception.Message)" }

# ---------------------------------------------------------------------------
Write-Head '6. 入力を横取りしうる常駐ソフト'
$suspects = 'steam', 'steamwebhelper', 'DS4Windows', 'reWASD*', 'x360ce*', 'JoyToKey', 'antimicrox', 'parsecd', 'Playnite.FullscreenApp', 'ArmouryCrate*', 'HidHide*', 'DSX', 'InputMapper'
$found = Get-Process -ErrorAction SilentlyContinue | Where-Object { $n = $_.ProcessName; $suspects | Where-Object { $n -like $_ } } |
    Select-Object -ExpandProperty ProcessName -Unique
if ($found) { $found | ForEach-Object { Write-Inf $_ } } else { Write-Inf 'なし' }

Write-Host ''
Write-Host '確認だけで、何も変更していない。' -ForegroundColor Gray
