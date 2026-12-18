# Revit-EN-Lock — Windows PowerShell 5.1
# Forces English (United States) keyboard layout only while Autodesk Revit is foreground.
# Global stop hotkey: Ctrl + Alt + E + G (all four keys held together).
$ErrorActionPreference = 'Stop'
$mutexName = 'Local\BES_Revit_EN_Lock_SingleInstance'
$stopEventName = 'Local\BES_Revit_EN_Lock_Stop'
$mutex = New-Object System.Threading.Mutex($false, $mutexName)
$ownsMutex = $false
$stopEvent = $null
try {
    try { $ownsMutex = $mutex.WaitOne(0) }
    catch [System.Threading.AbandonedMutexException] { $ownsMutex = $true }
    if (-not $ownsMutex) { exit 0 }

    $stopEvent = New-Object System.Threading.EventWaitHandle(
        $false, [System.Threading.EventResetMode]::ManualReset, $stopEventName
    )
    $stopEvent.Reset() | Out-Null

    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class RevitEnWin32 {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct GUITHREADINFO {
        public uint cbSize, flags;
        public IntPtr hwndActive, hwndFocus, hwndCapture, hwndMenuOwner, hwndMoveSize, hwndCaret;
        public RECT rcCaret;
    }
    [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint idThread, ref GUITHREADINFO info);
    public static IntPtr FocusWindow(uint threadId, IntPtr fallback) {
        GUITHREADINFO info = new GUITHREADINFO();
        info.cbSize = (uint)Marshal.SizeOf(typeof(GUITHREADINFO));
        return GetGUIThreadInfo(threadId, ref info) && info.hwndFocus != IntPtr.Zero
            ? info.hwndFocus : fallback;
    }
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
    [DllImport("user32.dll")] public static extern IntPtr GetKeyboardLayout(uint threadId);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    public static extern IntPtr LoadKeyboardLayout(string layout, uint flags);
    [DllImport("user32.dll")] public static extern bool PostMessage(
        IntPtr hWnd, uint message, IntPtr wParam, IntPtr lParam);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
}
'@
    $english = [RevitEnWin32]::LoadKeyboardLayout('00000409', 0)
    if ($english -eq [IntPtr]::Zero) { throw 'English (United States) keyboard layout is unavailable.' }

    while (-not $stopEvent.WaitOne(0)) {
        # VK_CONTROL 0x11, VK_MENU/ALT 0x12, VK_E 0x45, VK_G 0x47
        if (([RevitEnWin32]::GetAsyncKeyState(0x11) -band 0x8000) -and
            ([RevitEnWin32]::GetAsyncKeyState(0x12) -band 0x8000) -and
            ([RevitEnWin32]::GetAsyncKeyState(0x45) -band 0x8000) -and
            ([RevitEnWin32]::GetAsyncKeyState(0x47) -band 0x8000)) { break }

        $hwnd = [RevitEnWin32]::GetForegroundWindow()
        if ($hwnd -ne [IntPtr]::Zero) {
            [uint32]$pidValue = 0
            $thread = [RevitEnWin32]::GetWindowThreadProcessId($hwnd, [ref]$pidValue)
            if ($thread -ne 0 -and $pidValue -ne 0) {
                $process = Get-Process -Id $pidValue -ErrorAction SilentlyContinue
                if ($process -and $process.ProcessName -ieq 'Revit') {
                    $focus = [RevitEnWin32]::FocusWindow($thread, $hwnd)
                    [uint32]$focusPid = 0
                    $focusThread = [RevitEnWin32]::GetWindowThreadProcessId($focus, [ref]$focusPid)
                    if ($focusPid -ne $pidValue -or $focusThread -eq 0) {
                        $focus = $hwnd
                        $focusThread = $thread
                    }
                    $activeLanguageId = [RevitEnWin32]::GetKeyboardLayout($focusThread).ToInt64() -band 0xffff
                    if ($activeLanguageId -ne 0x0409) {
                        # WM_INPUTLANGCHANGEREQUEST; asynchronous; no keystrokes simulated.
                        if ([RevitEnWin32]::GetForegroundWindow() -eq $hwnd) {
                            [void][RevitEnWin32]::PostMessage($focus, 0x0050, [IntPtr]::Zero, $english)
                            if ($focus -ne $hwnd) {
                                [void][RevitEnWin32]::PostMessage($hwnd, 0x0050, [IntPtr]::Zero, $english)
                            }
                        }
                    }
                }
            }
        }
        if ($stopEvent.WaitOne(40)) { break }
    }
}
finally {
    if ($null -ne $stopEvent) { $stopEvent.Dispose() }
    if ($ownsMutex) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
