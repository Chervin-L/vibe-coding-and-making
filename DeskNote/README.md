# DeskNote

DeskNote is a Windows desktop checklist built with Windows PowerShell and WPF. [Read the build prompt](PROMPT.md).

## Run on Windows

1. Keep `DeskNote.ps1`, `OpenNote.vbs`, and `DeskNote.ico` together in a writable folder. The launcher uses Windows Script Host with VBScript and Windows PowerShell 5.1.
2. Double-click **OpenNote.vbs** to start DeskNote with the PowerShell window hidden. Launch it again to bring the existing note forward.
3. For a desktop shortcut, create a shortcut to **OpenNote.vbs**, name it **Desk Note**, and choose **Properties → Change Icon** to select **DeskNote.ico**. To pin the app, right-click the running Desk Note taskbar button and choose **Pin to taskbar** if available.

## Use the note

- Drag the title bar to move the note. Resize the window or toggle the pin to keep it above other windows.
- Add sections for stages of work. Type a task and press **Enter**. Drag sections or tasks to reorder them.
- Press **Ctrl + plus** or **Ctrl + minus** to adjust text size independently of the window width.
- Use **Undo** or **Ctrl + Z** to reverse a change.

DeskNote saves the checklist and window settings in `tasks.json` and writes completed tasks to `docs/Completed.txt` beside the program. Git ignores these files, their backups, and temporary copies.

## Check the app

Run this command from the DeskNote folder. It uses temporary data to check resizing, font changes, task ordering, saved state, undo, and completion history.

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File .\DeskNote.ps1 -Check
```

A successful check exits silently with code 0. Test shortcut and taskbar behavior separately on the desktop.
