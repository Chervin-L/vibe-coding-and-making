# Build DeskNote for Windows

Create a small, movable, resizable desktop to-do note that I can keep on top of other windows. Remember its position, dimensions, pin setting, and font size between launches.

## Organize work

Divide a project into named sections, each with its own checklist of smaller tasks. Let me add, edit, delete, and reorder sections and tasks. I should be able to drag a whole section with its tasks, reorder tasks within a section, and move tasks between sections.

## Read and revise

Wrap text to fit the available width. Keep the font size fixed when I resize the note. Use Ctrl + plus and Ctrl + minus to adjust the font size. Provide an Undo button and Ctrl + Z to restore the previous state after edits, deletions, reordering, or completion changes.

## Save locally

Save my active list automatically in tasks.json beside the program. Record completed tasks with their dates and section names in docs/Completed.txt. Create the folder if needed. Keep the archive in sync when I uncheck a task or undo completion. Keep personal data and backups out of version control.

## Customize the demo

Provide a sample JSON file for the title, paper color, accent color, and starter sections. Read overrides from `settings.local.json` on launch. Preserve saved sections and tasks. Ignore local settings and personalized icons in Git.

## Launch and pin

Bundle a checklist icon and prefer an optional local `DeskNote.local.ico` for the window and pinned taskbar button. Explain how to set the same icon on a desktop shortcut.

Launch silently from `Desk Note.lnk` without a visible terminal. Give the app and its pinned shortcut the same Windows application identity. Clicking the pinned icon should open or focus a single DeskNote window, with one DeskNote icon on the taskbar. If the note is minimized, restore it.

## Acceptance checks

- Resize the note, change the font with the keyboard, and reopen it. Confirm that the chosen font size and window dimensions persist independently.
- Reorder sections and tasks, complete a task, and undo the completion. Confirm that the checklist and completion history agree after reopening.
- Pin the app, close it, and relaunch it from the taskbar. Then open the desktop shortcut twice. Confirm that only one note and one custom taskbar button appear and that no terminal flashes.
