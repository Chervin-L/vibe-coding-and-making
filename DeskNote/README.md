# DeskNote

DeskNote is a Windows PowerShell and WPF demo. Try the default checklist or [customize it](#customize-the-demo) as a project board. Both previews use fictional tasks. [Read the build prompt](PROMPT.md).

<img src="preview.png" width="46%" alt="DeskNote showing two sample workshop sections and two of five tasks completed"> <img src="board.png" width="46%" alt="Mint project board with Ideas, In progress, and Review sections">

## Build prompt

Create a lightweight, resizable Windows desktop sticky note application for managing daily tasks.

- Support always-on-top positioning and remember window dimensions.
- Organize tasks into named sections with independently adjustable ordering.
- Allow drag-and-drop reordering of sections and individual tasks.
- Control font size using Ctrl +/−, independently of window resizing.
- Automatically save tasks and archive completed items in a local `docs` folder.
- Support undo using Ctrl + Z.
- Bundle a default icon and let users supply their own photo as a local icon.
- Launch without a visible terminal.
- Maintain a single application instance and a single custom taskbar icon, including when pinned.

Let users change the title, colors, and starter sections through a local settings file. Preserve existing lists when the settings change.

## Run on Windows

1. Keep `DeskNote.ps1`, `OpenNote.vbs`, and `DeskNote.ico` together in a writable folder. The launcher uses Windows Script Host with VBScript and Windows PowerShell 5.1.
2. Double-click **OpenNote.vbs** to start DeskNote with the PowerShell window hidden. Launch it again to bring the existing note forward.
3. For a desktop shortcut, create a shortcut to **OpenNote.vbs**, name it **Desk Note**, and choose **Properties → Change Icon** to select **DeskNote.ico**. To pin the app, right-click the running Desk Note taskbar button and choose **Pin to taskbar** if available.

## Customize the demo

For the mint project board, copy [settings.example.json](settings.example.json) to `settings.local.json` in this folder before the first launch. Use a text editor to adapt it, then restart DeskNote.

```json
{
  "title": "Project board",
  "paper": "#EEF8F5",
  "accent": "#A9E3D5",
  "sections": ["Ideas", "In progress", "Review"]
}
```

Choose light colors so the dark text stays readable. The title and colors update on launch. Starter sections apply to a new list. Rename existing sections in the app to keep your tasks intact.

To use your own icon, save a Windows icon as `DeskNote.local.ico` next to the script and select it for any desktop shortcut. Remove the local icon to return to the bundled checklist. Git ignores the local icon, settings, tasks, and completion history.

## Try a follow-up prompt

> Add a button to hide completed tasks without deleting them. Show all tasks again when clicked a second time. Keep the completion count and archive unchanged. Extend the built-in check to verify both views.

Run the check below before and after making the change. Then try it with two sample tasks, one checked and one unchecked.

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
