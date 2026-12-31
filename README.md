# Personal applications based on vibe coding and vibe making

Each project includes the application and the prompt that describes how it should work.

## [DeskNote](DeskNote/)

A resizable Windows desktop checklist for organizing work into sections. Keep it on top, reorder tasks, and save completed items locally.

[Setup and controls](DeskNote/README.md) · [Build prompt](DeskNote/PROMPT.md)

<img src="DeskNote/preview.png" width="408" alt="DeskNote showing two sample workshop sections and two of five tasks completed">

### Build prompt

Create a lightweight, resizable Windows desktop sticky note application for managing daily tasks.

- Support always-on-top positioning and remember window dimensions.
- Organize tasks into named sections with independently adjustable ordering.
- Allow drag-and-drop reordering of sections and individual tasks.
- Control font size using Ctrl +/−, independently of window resizing.
- Automatically save tasks and archive completed items in a local `docs` folder.
- Support undo using Ctrl + Z.
- Use the supplied photograph as the custom application icon.
- Launch without a visible terminal.
- Maintain a single application instance and a single custom taskbar icon, including when pinned.

The repository includes a generic checklist icon. To personalize it, replace `DeskNote.ico` in a local copy outside the repository.
