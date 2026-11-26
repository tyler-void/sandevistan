<#
  Keyboard input through the proper Win32 API: SendInput with hardware scancodes (KEYEVENTF_SCANCODE). Games and the
  NVIDIA overlay read scancodes / raw input, so virtual-key-only input (SendKeys, keybd_event VKs) is not reliable.
  Owner-approved use only (project rule), e.g. the NVIDIA overlay hotkey.

  Dot-source, then:
    Send-KeyChord 'Alt+R'            # press Alt, press R, release R, release Alt
    Set-ForegroundProcess 'Cyberpunk2077'
  Synthetic input moves the system idle timer (GetLastInputInfo): callers that run the presence watchdog must reset
  their baseline after sending.
#>
if (-not ('SdvInput' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SdvInput {
  [StructLayout(LayoutKind.Sequential)] public struct KEYBDINPUT { public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
  [StructLayout(LayoutKind.Sequential)] public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
  [StructLayout(LayoutKind.Explicit)] public struct InputUnion { [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public KEYBDINPUT ki; }
  [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public InputUnion u; }
  [DllImport("user32.dll", SetLastError = true)] public static extern uint SendInput(uint n, INPUT[] inputs, int size);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  public const uint INPUT_KEYBOARD = 1, KEYEVENTF_SCANCODE = 0x0008, KEYEVENTF_KEYUP = 0x0002, KEYEVENTF_EXTENDEDKEY = 0x0001;
  public static INPUT Key(ushort scan, bool up, bool extended) {
    var i = new INPUT(); i.type = INPUT_KEYBOARD;
    i.u.ki.wScan = scan; i.u.ki.dwFlags = KEYEVENTF_SCANCODE | (up ? KEYEVENTF_KEYUP : 0) | (extended ? KEYEVENTF_EXTENDEDKEY : 0);
    return i;
  }
  public static int Size() { return Marshal.SizeOf(typeof(INPUT)); }
}
'@
}
# set-1 scancodes (make codes); modifiers first
$script:SdvScan = @{
  'Alt' = 0x38; 'Ctrl' = 0x1D; 'Shift' = 0x2A; 'Tab' = 0x0F; 'Esc' = 0x01; 'Enter' = 0x1C; 'Space' = 0x39
  'F1' = 0x3B; 'F2' = 0x3C; 'F3' = 0x3D; 'F4' = 0x3E; 'F5' = 0x3F; 'F6' = 0x40; 'F7' = 0x41; 'F8' = 0x42; 'F9' = 0x43; 'F10' = 0x44; 'F11' = 0x57; 'F12' = 0x58
  'A' = 0x1E; 'B' = 0x30; 'C' = 0x2E; 'D' = 0x20; 'E' = 0x12; 'F' = 0x21; 'G' = 0x22; 'H' = 0x23; 'I' = 0x17; 'J' = 0x24; 'K' = 0x25; 'L' = 0x26; 'M' = 0x32
  'N' = 0x31; 'O' = 0x18; 'P' = 0x19; 'Q' = 0x10; 'R' = 0x13; 'S' = 0x1F; 'T' = 0x14; 'U' = 0x16; 'V' = 0x2F; 'W' = 0x11; 'X' = 0x2D; 'Y' = 0x15; 'Z' = 0x2C
}
function Send-KeyChord([Parameter(Mandatory)][string]$Chord, [int]$HoldMs = 60) {
  $keys = $Chord.Split('+') | ForEach-Object { $_.Trim() }
  foreach ($k in $keys) { if (-not $script:SdvScan.ContainsKey($k)) { throw "unknown key '$k' (add its scancode to lib-input.ps1)" } }
  $down = [SdvInput+INPUT[]]@($keys | ForEach-Object { [SdvInput]::Key([uint16]$script:SdvScan[$_], $false, $false) })
  $up = [SdvInput+INPUT[]]@($keys[($keys.Count - 1)..0] | ForEach-Object { [SdvInput]::Key([uint16]$script:SdvScan[$_], $true, $false) })
  $n1 = [SdvInput]::SendInput([uint32]$down.Count, $down, [SdvInput]::Size()); Start-Sleep -Milliseconds $HoldMs
  $n2 = [SdvInput]::SendInput([uint32]$up.Count, $up, [SdvInput]::Size())
  if ($n1 -ne $down.Count -or $n2 -ne $up.Count) { throw "SendInput inserted $n1/$($down.Count) down, $n2/$($up.Count) up (error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))" }
  "sent $Chord"
}
function Set-ForegroundProcess([Parameter(Mandatory)][string]$Name) {
  $p = Get-Process -Name $Name -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if (-not $p) { throw "no window for process $Name" }
  [void][SdvInput]::ShowWindow($p.MainWindowHandle, 9)   # SW_RESTORE
  [SdvInput]::SetForegroundWindow($p.MainWindowHandle)
}
