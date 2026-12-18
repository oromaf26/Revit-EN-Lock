# Revit-EN-Lock

A standalone Windows utility that automatically switches the keyboard input layout to **English (United States)** when **Autodesk Revit** is the foreground application. It does **not** change Revit's interface language.

## Usage

1. Download **all four program files** (`Revit_English.bat`, `Revit-EN-Lock.ps1`, `Stop_Revit_English.bat`) and `Stop_Revit_English.ps1` into the **same folder**.
2. Double-click **Revit_English.bat** to start in the background.
3. When Revit is active, the script requests the EN-US keyboard layout if another layout is selected. Other applications are unaffected.
4. Stop it by holding **Ctrl + Alt + E + G** simultaneously, or double-click **Stop_Revit_English.bat**.
5. Start it again with **Revit_English.bat**. A single-instance mutex prevents duplicates.

The start script runs Windows PowerShell 5.1 in a hidden window and needs no administrator rights. Keep the BAT and PS1 files together. If Windows blocks a downloaded PowerShell script, inspect and unblock it only if you trust the source.

To start at Windows login, create a shortcut to `Revit_English.bat` inside `Win + R` → `shell:startup`.

## Implementation notes

- Uses Win32 `GetForegroundWindow`, `GetWindowThreadProcessId`, `GetKeyboardLayout`, `LoadKeyboardLayout`, and `PostMessage(WM_INPUTLANGCHANGEREQUEST)`.
- Polls approximately every 40 ms and targets the focused control via GetGUIThreadInfo, including Revit dialog input fields. Polling is not an absolute input lock; a brief interval or a rejected Windows layout request can still allow non-English input.
- Only targets the process named `Revit.exe`; it does not modify the registry, install hooks or change permanent Windows language settings.
- EN-US should be available in Windows input languages. Windows/Revit can reject a layout change in some UI contexts.
- The hotkey is detected by polling; it is **not swallowed** and may also reach the foreground application.
- The stop script uses a named event rather than terminating arbitrary PowerShell processes.

## Requirements

Windows 10 or 11, Windows PowerShell 5.1, Autodesk Revit. No Revit API assembly is required.

## Test status

The scripts have not been executed on a Windows/Revit installation in this environment.
