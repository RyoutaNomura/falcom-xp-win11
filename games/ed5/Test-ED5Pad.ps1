<#
.SYNOPSIS
  英雄伝説V「海の檻歌」でゲームパッドが効かないときの確認（何も変更しない）

.DESCRIPTION
  ED5_XP.EXE がパッドを選ぶ処理を、そのまま再現して表示する。
  ED5 はパッドを WinMM の joyGetPosEx だけで読み、起動時に
  ID 0 から順に試して最初に応答した 1 台に固定する（docs/analysis.md 1.4）。

  1. レジストリの Joystick / DirectInput の値
  2. WinMM から見えるジョイスティックと、ED5 が選ぶ装置
  3. 選ばれた装置の入力を数秒間表示（スティックとボタンを動かして確認）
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
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    public struct JOYCAPSA {
        public ushort wMid, wPid;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szPname;
        public uint wXmin, wXmax, wYmin, wYmax, wZmin, wZmax, wNumButtons, wPeriodMin, wPeriodMax,
                    wRmin, wRmax, wUmin, wUmax, wVmin, wVmax, wCaps, wMaxAxes, wNumAxes, wMaxButtons;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]  public string szRegKey;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szOEMVxD;
    }
    [DllImport("winmm.dll")] public static extern uint joyGetNumDevs();
    [DllImport("winmm.dll")] public static extern uint joyGetPosEx(uint id, ref JOYINFOEX ji);
    [DllImport("winmm.dll", CharSet = CharSet.Ansi)] public static extern uint joyGetDevCapsA(UIntPtr id, ref JOYCAPSA jc, uint cb);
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
    $jc = New-Object Ed5WinMM+JOYCAPSA
    $rc = [Ed5WinMM]::joyGetDevCapsA([UIntPtr]::new($id), [ref] $jc, [uint32][Runtime.InteropServices.Marshal]::SizeOf($jc))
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
    $seen = @{}
    $end = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $end) {
        $p = Get-Pos $picked ($ED5_POLL_FLAGS -bor $JOY_RETURNPOV)
        if ($p.Rc -ne 0) { Write-Ng "joyGetPosEx が失敗: $($rcName[[int]$p.Rc])"; break }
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
        $line = 'ED5 から見た入力: 方向[{0}] ボタン[{1}] その他ボタン=0x{2:X} {3}' -f ($dir -join ''), ($btn -join ' '), $other, $pov
        Write-Host ("`r  {0,-90}" -f $line) -NoNewline
        foreach ($d in $dir + $btn) { $seen[$d] = $true }
        Start-Sleep -Milliseconds 50
    }
    Write-Host ''
    if ($seen.Count -gt 0) { Write-Ok ("ED5 に届く入力を確認: " + (($seen.Keys | Sort-Object) -join ' ')) }
    else { Write-Ng 'ED5 に届く入力が一度も無かった。この装置は空か、別の装置' }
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
        Where-Object { $_.FriendlyName -match 'game ?pad|controller|xbox|joystick|wireless controller|dualsense|dualshock|ゲーム' -or $_.Class -match 'XnaComposite|XboxComposite' } |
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
