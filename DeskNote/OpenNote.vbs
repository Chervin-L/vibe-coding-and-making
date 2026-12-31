Option Explicit
Dim shell, files, folder, engine, script
Set shell = CreateObject("WScript.Shell")
Set files = CreateObject("Scripting.FileSystemObject")
folder = files.GetParentFolderName(WScript.ScriptFullName)
engine = shell.ExpandEnvironmentStrings("%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe")
script = files.BuildPath(folder, "DeskNote.ps1")
shell.Run """" & engine & """ -NoProfile -STA -ExecutionPolicy RemoteSigned -File """ & script & """", 0, False
