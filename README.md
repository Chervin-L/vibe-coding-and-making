# Personal applications based on vibe coding and vibe making

A collection of Windows apps you can adapt through prompts and small code changes. Each demo includes its source, a build prompt, and a way to check your changes.

## [DeskNote](DeskNote/)

Turn a sticky note into a project board. Start with the yellow checklist or [try the mint theme and three starter sections](DeskNote/README.md#customize-the-demo). Both previews use fictional tasks.

[Setup and controls](DeskNote/README.md) · [Build prompt](DeskNote/PROMPT.md)

<img src="DeskNote/preview.png" width="46%" alt="DeskNote showing two sample workshop sections and two of five tasks completed"> <img src="DeskNote/board.png" width="46%" alt="Mint project board with Ideas, In progress, and Review sections">

### Build prompt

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
