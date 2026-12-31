param([switch]$Check)
$ErrorActionPreference = 'Stop'
if (!$Check) {
    # Give this window its own taskbar group instead of the PowerShell host group.
    Add-Type -Namespace DeskNote -Name Taskbar -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);

[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
private struct PropertyKey {
    public Guid format;
    public uint id;
}
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Explicit, Size=24)]
private struct PropVariant {
    [System.Runtime.InteropServices.FieldOffset(0)] public ushort type;
    [System.Runtime.InteropServices.FieldOffset(8)] public IntPtr value;
}
[System.Runtime.InteropServices.ComImport, System.Runtime.InteropServices.Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"),
 System.Runtime.InteropServices.InterfaceType(System.Runtime.InteropServices.ComInterfaceType.InterfaceIsIUnknown)]
private interface IPropertyStore {
    void GetCount(out uint count);
    void GetAt(uint index, out PropertyKey key);
    void GetValue(ref PropertyKey key, out PropVariant value);
    void SetValue(ref PropertyKey key, ref PropVariant value);
    void Commit();
}
[System.Runtime.InteropServices.DllImport("shell32.dll", PreserveSig=false)]
private static extern void SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid iid, out IPropertyStore store);

public static void ConfigurePin(IntPtr hwnd, string command, string icon, string appId) {
    Guid iid = typeof(IPropertyStore).GUID;
    IPropertyStore store;
    SHGetPropertyStoreForWindow(hwnd, ref iid, out store);
    try {
        // Windows reads these relaunch properties when creating a taskbar pin.
        PropertyKey key = new PropertyKey { format = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"), id = 2 };
        foreach (string text in new string[] { command, icon, "Desk Note", appId }) {
            PropVariant value = new PropVariant { type = 31, value = System.Runtime.InteropServices.Marshal.StringToCoTaskMemUni(text) };
            try { store.SetValue(ref key, ref value); }
            finally { System.Runtime.InteropServices.Marshal.FreeCoTaskMem(value.value); }
            key.id++;
        }
        store.Commit();
    } finally { System.Runtime.InteropServices.Marshal.ReleaseComObject(store); }
}
'@
    $appId = 'DeskNote.Local.Checklist'
    [void][DeskNote.Taskbar]::SetCurrentProcessExplicitAppUserModelID($appId)
}
Add-Type -AssemblyName PresentationFramework
$folder = $PSScriptRoot
if ($Check) { $folder = Join-Path $env:TEMP ([guid]::NewGuid().ToString()) }
$file = Join-Path $folder 'tasks.json'
$docs = Join-Path $folder 'docs'
$history = Join-Path $docs 'Completed.txt'
function Read-NoteSettings($path) {
    $options = @{ title = 'My to-do list'; paper = '#FFF4BE'; accent = '#FFDE78'; sections = @('Section 1') }
    if (!(Test-Path -LiteralPath $path)) { return $options }
    try {
        $config = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($config.title -is [string] -and $config.title.Trim()) { $options.title = $config.title.Trim() }
        foreach ($key in 'paper','accent') {
            if ($config.$key -is [string] -and $config.$key -match '^#[0-9a-f]{6}$') {
                $options[$key] = $config.$key
            }
        }
        $names = @($config.sections | Where-Object { $_ -is [string] -and $_.Trim() })
        if ($names.Count) { $options.sections = $names }
    } catch { Write-Warning 'Could not read DeskNote settings. Using defaults.' }
    return $options
}
$settings = Read-NoteSettings (Join-Path $folder 'settings.local.json')
$area = [Windows.SystemParameters]::WorkArea
$state = @{
    left = $area.Right - 366
    top = $area.Top + 42
    pinned = $true
    fontSize = 15
    tasks = @()
}
if (Test-Path -LiteralPath $file) {
    $saved = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($property in $saved.PSObject.Properties) {
        $state[$property.Name] = $property.Value
    }
}
$window = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 Title="Desk Note" Width="340" Height="362" MinWidth="260" MinHeight="210" WindowStyle="None" ResizeMode="CanResize"
 Background="#FFF4BE" Foreground="#322D22" FontFamily="Segoe UI" FontSize="15">
 <Window.Resources>
  <Style TargetType="Thumb">
   <Setter Property="Width" Value="21"/>
   <Setter Property="Cursor" Value="SizeNS"/>
   <Setter Property="Background" Value="Transparent"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="Thumb">
      <Border Background="{TemplateBinding Background}" CornerRadius="3">
       <TextBlock Text="&#x283F;" FontFamily="Segoe UI Symbol" FontSize="16" Foreground="#65562C" HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
   <Style.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="#F4CE61"/></Trigger>
   </Style.Triggers>
  </Style>
  <Style TargetType="Button">
   <Setter Property="BorderThickness" Value="0"/>
   <Setter Property="Background" Value="Transparent"/>
   <Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Padding" Value="7,4"/>
   <Setter Property="Foreground" Value="#50472D"/>
  </Style>
 </Window.Resources>
 <Grid>
 <DockPanel Name="Pad">
  <DockPanel Name="Bar" DockPanel.Dock="Top" Background="#FFDE78" Height="46">
   <Button Name="CloseNote" DockPanel.Dock="Right" Content="&#x2715;" Width="36" ToolTip="Save and close"/>
   <Button Name="Minimize" DockPanel.Dock="Right" Content="&#x2014;" Width="32" ToolTip="Minimize"/>
   <Button Name="Pin" DockPanel.Dock="Right" FontSize="13"/>
   <Image Source="{Binding Icon, RelativeSource={RelativeSource AncestorType=Window}}" Width="24" Height="24" Margin="9,0,5,0"/>
   <TextBlock Name="NoteTitle" TextTrimming="CharacterEllipsis" VerticalAlignment="Center" FontWeight="SemiBold" FontSize="18" Cursor="SizeAll"/>
  </DockPanel>
  <DockPanel DockPanel.Dock="Top" Margin="16,6,12,4">
   <Button Name="AddSection" DockPanel.Dock="Right" Content="+ Section" Background="#274D42" Foreground="White" FontSize="13"/>
   <Button Name="UndoButton" DockPanel.Dock="Right" Content="Undo" Margin="0,0,5,0" FontSize="13" Background="#FFE493" ToolTip="Undo last change (Ctrl+Z)" IsEnabled="False"/>
   <TextBlock Name="Count" VerticalAlignment="Center" FontSize="13" Foreground="#6A5832"/>
  </DockPanel>
  <ScrollViewer Name="Scroll" VerticalScrollBarVisibility="Auto" Margin="12,0,6,8">
   <StackPanel Name="Sections"/>
  </ScrollViewer>
 </DockPanel>
 <ResizeGrip HorizontalAlignment="Right" VerticalAlignment="Bottom" Width="16" Height="16" Cursor="SizeNWSE"/>
 </Grid>
</Window>
'@)
$window.FindName('NoteTitle').Text = $settings.title
$window.Background = $settings.paper
$window.FindName('Bar').Background = $settings.accent
$iconPath = Join-Path $folder 'DeskNote.local.ico'
if (!(Test-Path -LiteralPath $iconPath)) { $iconPath = Join-Path $PSScriptRoot 'DeskNote.ico' }
if (Test-Path -LiteralPath $iconPath) {
    $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([uri]$iconPath)
    if (!$Check) {
        $launchCommand = '"{0}\System32\wscript.exe" "{1}\OpenNote.vbs"' -f $env:SystemRoot, $PSScriptRoot
        $window.Add_SourceInitialized({
            $handle = [Windows.Interop.WindowInteropHelper]::new($window).Handle
            [DeskNote.Taskbar]::ConfigurePin($handle, $launchCommand, "$iconPath,0", $appId)
        })
    }
}
$chrome = New-Object Windows.Shell.WindowChrome
$chrome.CaptionHeight = 0
$chrome.GlassFrameThickness = '0'
$chrome.ResizeBorderThickness = '6'
$chrome.CornerRadius = '0'
[Windows.Shell.WindowChrome]::SetWindowChrome($window, $chrome)
$grip = $window.Content.Children[1]
[Windows.Shell.WindowChrome]::SetResizeGripDirection($grip, 'BottomRight')
function Set-NoteFont([double]$size) {
    $window.FontSize = [Math]::Max(10.0, [Math]::Min(36.0, $size))
}
function Get-FontStep($key) {
    if ($key -in 'OemPlus','Add') { return 1 }
    if ($key -in 'OemMinus','Subtract') { return -1 }
    return 0
}
if ($state.width) { $window.Width = [Math]::Min([double]$state.width, $area.Width) }
if ($state.height) { $window.Height = [Math]::Min([double]$state.height, $area.Height) }
Set-NoteFont $state.fontSize
foreach ($name in 'Bar','Pin','CloseNote','Minimize','AddSection','UndoButton','Count','Scroll','Sections') {
    Set-Variable -Name $name -Value $window.FindName($name)
}
$window.Left = [Math]::Max($area.Left, [Math]::Min([double]$state.left, $area.Right - $window.Width))
$window.Top = [Math]::Max($area.Top, [Math]::Min([double]$state.top, $area.Bottom - $window.Height))
$window.Topmost = $state.pinned
function Update-Pin {
    if ($window.Topmost) {
        $Pin.Content = 'Unpin'
        $Pin.ToolTip = 'Stop keeping on top'
    } else {
        $Pin.Content = 'Pin'
        $Pin.ToolTip = 'Keep on top'
    }
}
function Update-List {
    $done = 0
    $total = 0
    foreach ($section in $Sections.Children) {
        $rows = $section.FindName('Tasks')
        $finished = 0
        foreach ($row in $rows.Children) {
            $label = $row.Children[2]
            if ($row.Children[0].IsChecked) {
                $finished++
                $label.TextDecorations = [Windows.TextDecorations]::Strikethrough
                $label.Opacity = 0.55
            } else {
                $label.TextDecorations = $null
                $label.Opacity = 1
            }
            $row.Children[3].IsEnabled = $Sections.Children.Count -gt 1
        }
        $section.FindName('Progress').Text = "$finished/$($rows.Children.Count)"
        $section.FindName('Remove').IsEnabled = !$rows.Children.Count -and $Sections.Children.Count -gt 1
        $done += $finished
        $total += $rows.Children.Count
    }
    $Count.Text = "$done of $total done"
}
$delay = New-Object Windows.Threading.DispatcherTimer
$delay.Interval = [TimeSpan]::FromMilliseconds(350)
function Export-Completed {
    $lines = @('Completed tasks', '===============', '')
    $lines += @(foreach ($item in $state.completed) {
        $prefix = if ($item.section) { "[$($item.section)] " } else { '' }
        "[$($item.date)] $prefix$($item.text)"
    })
    [void][IO.Directory]::CreateDirectory($docs)
    $lines | Set-Content -LiteralPath "$history.tmp" -Encoding UTF8
    if ([IO.File]::Exists($history)) {
        [IO.File]::Replace("$history.tmp", $history, "$history.bak")
    } else {
        [IO.File]::Move("$history.tmp", $history)
    }
}
$script:historyDirty = $true
$undoStack = [Collections.Generic.List[string]]::new()
$script:lastSnapshot = $null
function Save-Checkpoint {
    # Keep checklist history independent of window size, pinning and font changes.
    $snapshot = [ordered]@{
        sections = $state.sections
        tasks = $state.tasks
        completed = $state.completed
    } | ConvertTo-Json -Depth 4 -Compress
    if ($script:lastSnapshot -and $snapshot -cne $script:lastSnapshot) {
        $undoStack.Add($script:lastSnapshot)
        if ($undoStack.Count -gt 50) { $undoStack.RemoveAt(0) }
    }
    $script:lastSnapshot = $snapshot
    $UndoButton.IsEnabled = $undoStack.Count -gt 0
}
function Undo-Note {
    if ($dragTimer.IsEnabled) { return }
    if ($delay.IsEnabled) { Save-Note }
    if (!$undoStack.Count) { return }
    $index = $undoStack.Count - 1
    $previous = $undoStack[$index] | ConvertFrom-Json
    $undoStack.RemoveAt($index)
    $state.sections = $previous.sections
    $state.tasks = $previous.tasks
    $state.completed = $previous.completed
    $offset = $Scroll.VerticalOffset
    $Sections.Children.Clear()
    Restore-Sections
    $script:lastSnapshot = $null
    $script:historyDirty = $true
    Save-Note
    $Scroll.ScrollToVerticalOffset($offset)
}
function Queue-Edit {
    $UndoButton.IsEnabled = $true
    $delay.Stop()
    $delay.Start()
}
function Save-Note {
    $delay.Stop()
    $state.left = $window.Left
    $state.top = $window.Top
    $state.width = $window.Width
    $state.height = $window.Height
    $state.fontSize = $window.FontSize
    $state.pinned = $window.Topmost
    $titles = @{}
    $state.sections = @(foreach ($section in $Sections.Children) {
        $title = $section.FindName('Heading').Text.Trim()
        if (!$title) { $title = 'Untitled' }
        $titles[$section.Tag] = $title
        @{ id = $section.Tag; title = $title; draft = $section.FindName('Entry').Text }
    })
    $state.tasks = @(foreach ($section in $Sections.Children) {
        foreach ($row in $section.FindName('Tasks').Children) {
            @{ id = $row.Tag; text = $row.Children[2].Text; done = $row.Children[0].IsChecked; sectionId = $section.Tag }
        }
    })
    foreach ($task in $state.tasks) {
        $title = $titles[$task.sectionId]
        $record = $state.completed | Where-Object { $_.id -eq $task.id }
        if ($task.done -and !$record) {
            $state.completed = @($state.completed | Where-Object { $_ }) + @{
                id = $task.id; date = (Get-Date -Format 'yyyy-MM-dd HH:mm'); text = $task.text; section = $title
            }
            $script:historyDirty = $true
        } elseif ($record -and !$task.done) {
            $state.completed = @($state.completed | Where-Object { $_.id -ne $task.id })
            $script:historyDirty = $true
        } elseif ($record -and ($record.text -cne $task.text -or $record.section -cne $title)) {
            $record.text = $task.text
            if ($record -is [hashtable]) { $record.section = $title }
            else { $record | Add-Member -NotePropertyName section -NotePropertyValue $title -Force }
            $script:historyDirty = $true
        }
    }
    Save-Checkpoint
    try {
        $state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$file.tmp" -Encoding UTF8
        if ([IO.File]::Exists($file)) {
            [IO.File]::Replace("$file.tmp", $file, "$file.bak")
        } else {
            [IO.File]::Move("$file.tmp", $file)
        }
        if ($script:historyDirty) {
            Export-Completed
            $script:historyDirty = $false
        }
        Update-List
    } catch {
        $Count.Text = 'Could not save. Check folder permissions.'
    }
}
function Set-ItemOrder($item, [int]$index) {
    $siblings = $item.Parent.Children
    $old = $siblings.IndexOf($item)
    if ($index -lt 0 -or $index -ge $siblings.Count -or $index -eq $old) { return }
    $siblings.RemoveAt($old)
    $siblings.Insert($index, $item)
    Save-Note
    $item.FindName('Handle').BringIntoView()
}
function Get-DropIndex($item, [double]$y) {
    $panel = $item.Parent
    $index = 0
    foreach ($candidate in $panel.Children) {
        if ($candidate.TranslatePoint([Windows.Point]::new(0,0), $panel).Y -gt $y) { break }
        $index = $panel.Children.IndexOf($candidate)
    }
    return $index
}
$dragTimer = New-Object Windows.Threading.DispatcherTimer
$dragTimer.Interval = [TimeSpan]::FromMilliseconds(40)
$dragTimer.Add_Tick({
    $y = [Windows.Input.Mouse]::GetPosition($Scroll).Y
    if ($y -lt 18) { $Scroll.ScrollToVerticalOffset($Scroll.VerticalOffset - 10) }
    elseif ($y -gt $Scroll.ActualHeight - 18) { $Scroll.ScrollToVerticalOffset($Scroll.VerticalOffset + 10) }
    $panel = $dragItem.Parent
    $index = Get-DropIndex $dragItem ([Windows.Input.Mouse]::GetPosition($panel).Y)
    $target = $panel.Children[$index].FindName('Handle')
    if ($target -ne $script:dragTarget) {
        if ($script:dragTarget) { $script:dragTarget.ClearValue([Windows.Controls.Control]::BackgroundProperty) }
        $script:dragTarget = $target
        $target.Background = '#86D6B9'
    }
    $kind = if ($panel -eq $Sections) { 'Section' } else { 'Task' }
    $Count.Text = "$kind $($index + 1) of $($panel.Children.Count)"
})
function Enable-Reorder($item) {
    $handle = $item.FindName('Handle')
    $handle.Tag = $item
    $handle.Add_DragStarted({
        $script:dragItem = $this.Tag
        $dragTimer.Start()
    })
    $handle.Add_DragCompleted({
        $dragTimer.Stop()
        $item = $this.Tag
        if ($script:dragTarget) { $script:dragTarget.ClearValue([Windows.Controls.Control]::BackgroundProperty) }
        $script:dragTarget = $null
        $script:dragItem = $null
        Update-List
        if (!$_.Canceled) {
            $index = Get-DropIndex $item ([Windows.Input.Mouse]::GetPosition($item.Parent).Y)
            Set-ItemOrder $item $index
        }
    })
    $item.Add_PreviewKeyDown({
        if ([Windows.Input.Keyboard]::Modifiers -ne 'Alt' -or $_.SystemKey -notin 'Up','Down') { return }
        if ($this.Parent -eq $Sections -and !$this.FindName('Heading').IsKeyboardFocused) { return }
        $_.Handled = $true
        $focused = [Windows.Input.Keyboard]::FocusedElement
        $step = if ($_.SystemKey -eq 'Up') { -1 } else { 1 }
        Set-ItemOrder $this ($this.Parent.Children.IndexOf($this) + $step)
        [void]$focused.Focus()
    })
}
function New-TaskRow($section, $text, $done, $taskId) {
    $row = [Windows.Markup.XamlReader]::Parse(@'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Margin="4,2">
 <Grid.ColumnDefinitions>
  <ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/>
 </Grid.ColumnDefinitions>
 <CheckBox Grid.Column="1" VerticalAlignment="Center" Margin="5,0,7,0" ToolTip="Mark complete"/>
 <Button Grid.Column="4" Content="&#x00D7;" FontSize="17" ToolTip="Remove task"/>
 <TextBox Grid.Column="2" Background="Transparent" BorderThickness="0" TextWrapping="Wrap" VerticalContentAlignment="Center" Padding="0,5"/>
 <Button Grid.Column="3" Content="&#x2192;" ToolTip="Move to another section"/>
 <Thumb Name="Handle" ToolTip="Drag to reorder tasks or use Alt + Up/Down in the task"/>
</Grid>
'@)
    $row.Tag = if ($taskId) { $taskId } else { [guid]::NewGuid().ToString() }
    $row.Children[0].IsChecked = $done
    $row.Children[2].Text = $text
    $row.Children[0].Add_Click({ Save-Note })
    $row.Children[1].Add_Click({
        if ($this.Parent.Children[0].IsChecked) { Save-Note }
        $this.Parent.Parent.Children.Remove($this.Parent)
        Save-Note
    })
    $row.Children[2].Add_TextChanged({ Queue-Edit })
    $row.Children[2].Add_KeyDown({ if ($_.Key -eq 'Return') { [void]$this.Parent.Parent.Parent.FindName('Entry').Focus() } })
    $row.Children[3].Add_Click({
        $menu = New-Object Windows.Controls.ContextMenu
        $menu.PlacementTarget = $this
        foreach ($target in $Sections.Children) {
            if ($target -eq $this.Parent.Parent.Parent) { continue }
            $option = New-Object Windows.Controls.MenuItem
            $option.Header = $target.FindName('Heading').Text
            $option.Tag = $target
            $option.Add_Click({
                Move-Task $this.Parent.PlacementTarget.Parent $this.Tag
            })
            [void]$menu.Items.Add($option)
        }
        $menu.IsOpen = $true
    })
    Enable-Reorder $row
    [void]$section.FindName('Tasks').Children.Add($row)
}
function Move-Task($row, $target) {
    $row.Parent.Children.Remove($row)
    [void]$target.FindName('Tasks').Children.Add($row)
    Save-Note
    $row.BringIntoView()
}
function Submit-Task($section) {
    $Entry = $section.FindName('Entry')
    if ($Entry.Text.Trim()) {
        if ($delay.IsEnabled) { Save-Note }
        New-TaskRow $section $Entry.Text.Trim() $false
        $Entry.Clear()
        Save-Note
        $Entry.BringIntoView()
    }
    [void]$Entry.Focus()
}
function New-Section($title, $sectionId, $draft) {
    $section = [Windows.Markup.XamlReader]::Parse(@'
<StackPanel xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Margin="0,5,6,9">
 <DockPanel Background="#FFE493">
  <Thumb Name="Handle" DockPanel.Dock="Left" ToolTip="Drag to reorder sections or use Alt + Up/Down in the heading"/>
  <Button Name="Remove" DockPanel.Dock="Right" Content="&#x00D7;" ToolTip="Remove empty section"/>
  <TextBlock Name="Progress" DockPanel.Dock="Right" VerticalAlignment="Center" FontSize="12" Margin="5,0"/>
  <TextBox Name="Heading" FontWeight="SemiBold" Background="Transparent" BorderThickness="0" Padding="6,5" ToolTip="Edit section name"/>
 </DockPanel>
 <StackPanel Name="Tasks"/>
 <DockPanel Background="#FFFCED" Margin="6,3,2,0">
  <Button Name="Add" DockPanel.Dock="Right" Content="+ Add" FontSize="13" Foreground="#274D42"/>
  <TextBox Name="Entry" Background="Transparent" BorderThickness="0" Padding="6,4" ToolTip="Type a task and press Enter"/>
 </DockPanel>
</StackPanel>
'@)
    $section.Tag = if ($sectionId) { $sectionId } else { [guid]::NewGuid().ToString() }
    $section.Children[0].Background = $settings.accent
    $section.FindName('Heading').Text = $title
    $section.FindName('Entry').Text = $draft
    foreach ($field in 'Heading','Entry') {
        $section.FindName($field).Add_TextChanged({ Queue-Edit })
    }
    $section.FindName('Heading').Add_KeyDown({
        if ($_.Key -eq 'Return') { [void]$this.Parent.Parent.FindName('Entry').Focus() }
    })
    $section.FindName('Entry').Add_KeyDown({ if ($_.Key -eq 'Return') { Submit-Task $this.Parent.Parent } })
    $section.FindName('Add').Add_Click({ Submit-Task $this.Parent.Parent })
    $section.FindName('Remove').Add_Click({
        $Sections.Children.Remove($this.Parent.Parent)
        Save-Note
    })
    Enable-Reorder $section
    [void]$Sections.Children.Add($section)
}
function Restore-Sections {
    $byId = @{}
    foreach ($group in $state.sections) {
        New-Section $group.title $group.id $group.draft
        $byId[$group.id] = $Sections.Children[$Sections.Children.Count - 1]
    }
    if (!$Sections.Children.Count) {
        foreach ($name in $settings.sections) { New-Section $name }
    }
    foreach ($task in $state.tasks) {
        $target = $byId[[string]$task.sectionId]
        if (!$target) { $target = $Sections.Children[0] }
        New-TaskRow $target $task.text $task.done $task.id
    }
}
Restore-Sections
Update-Pin
Update-List
$delay.Add_Tick({ Save-Note })
$UndoButton.Add_Click({ Undo-Note })
$window.Add_PreviewMouseDown({
    if ($delay.IsEnabled) { Save-Note }
})
$window.Add_PreviewKeyDown({
    $modifiers = [Windows.Input.Keyboard]::Modifiers
    if ($modifiers -eq 'Control' -and $_.Key -eq 'Z') {
        $_.Handled = $true
        if (!$_.IsRepeat) { Undo-Note }
        return
    }
    if ($delay.IsEnabled -and ($_.Key -eq 'Tab' -or $_.SystemKey -in 'Up','Down')) { Save-Note }
    if (!($modifiers -band [Windows.Input.ModifierKeys]::Control) -or
        ($modifiers -band [Windows.Input.ModifierKeys]::Alt)) { return }
    $step = Get-FontStep $_.Key
    if (!$step) { return }
    $_.Handled = $true
    Set-NoteFont ($window.FontSize + $step)
    $delay.Stop()
    $delay.Start()
})
$window.Add_SizeChanged({
    if ($window.WindowState -eq 'Normal') {
        $delay.Stop()
        $delay.Start()
    }
})
$Pin.Add_Click({ $window.Topmost = !$window.Topmost; Update-Pin; Save-Note })
$Bar.Add_MouseLeftButtonDown({ $window.DragMove(); Save-Note })
$Minimize.Add_Click({ $window.WindowState = 'Minimized' })
$CloseNote.Add_Click({ $window.Close() })
$AddSection.Add_Click({
    New-Section "Section $($Sections.Children.Count + 1)"
    Save-Note
    $heading = $Sections.Children[$Sections.Children.Count - 1].FindName('Heading')
    [void]$heading.Focus()
    $heading.SelectAll()
    $Scroll.ScrollToEnd()
})
$window.Add_Closing({ Save-Note })
if ($Check) {
    [void][IO.Directory]::CreateDirectory($folder)
    $testPath = Join-Path $folder 'settings.local.json'
    '{"title":"Test","sections":["Plan","Build"],"paper":"#EEF8F5","accent":"invalid"}' | Set-Content $testPath
    $sample = Read-NoteSettings $testPath
    if ($sample.title -ne 'Test' -or $sample.sections.Count -ne 2 -or $sample.paper -ne '#EEF8F5' -or $sample.accent -ne $settings.accent) {
        throw 'Local settings or fallback failed'
    }
    Save-Note
    foreach ($key in 'OemPlus','Add','Subtract','OemMinus','OemPlus') {
        Set-NoteFont ($window.FontSize + (Get-FontStep ([Windows.Input.Key]$key)))
    }
    $window.Width = 510
    $window.Height = 543
    $first = $Sections.Children[0]
    $Rows = $first.FindName('Tasks')
    $first.FindName('Entry').Text = 'Test'
    Submit-Task $first
    if ($Rows.Children[0].Children[2].FontSize -ne 16 -or $first.FindName('Heading').FontSize -ne 16) { throw 'Font shortcut failed' }
    $window.Width = 280
    $window.Content.Measure([Windows.Size]::new(280,543))
    if ($Rows.Children[0].Children[2].FontSize -ne 16) { throw 'Resize changed font' }
    $window.Width = 510
    $Rows.Children[0].Children[0].IsChecked = $true
    Save-Note
    if ($Count.Text -notlike '1 of * done') { throw 'Checkbox test failed' }
    $Rows.Children[0].Children[0].IsChecked = $false
    Save-Note
    if (Select-String -LiteralPath $history -Pattern 'Test') { throw 'Undo failed' }
    $Rows.Children[0].Children[0].IsChecked = $true
    Save-Note
    New-Section 'Review'
    Move-Task $Rows.Children[0] $Sections.Children[1]
    if (!(Select-String -LiteralPath $history -SimpleMatch '[Review] Test')) { throw 'Section archive failed' }
    $Sections.Children.Clear()
    $state = Get-Content $file -Raw | ConvertFrom-Json
    if ($state.fontSize -ne 16) { throw 'Font save failed' }
    Restore-Sections
    if ($Sections.Children[1].FindName('Tasks').Children.Count -ne 1) { throw 'Section restore failed' }
    $Sections.Children[1].FindName('Tasks').Children.Clear()
    Save-Note
    if (!(Select-String -LiteralPath $history -Pattern 'Test')) { throw 'Archive failed' }
    if ((Get-Content $file -Raw | ConvertFrom-Json).width -ne 510) { throw 'Size save failed' }
    $review = $Sections.Children[1]
    New-TaskRow $review 'First' $false
    New-TaskRow $review 'Second' $true
    $reviewRows = $review.FindName('Tasks')
    $window.Content.Measure([Windows.Size]::new(510,543))
    $window.Content.Arrange([Windows.Rect]::new(0,0,510,543))
    if ((Get-DropIndex $reviewRows.Children[0] 60) -ne 1) { throw 'Drop position failed' }
    Set-ItemOrder $reviewRows.Children[1] 0
    Set-ItemOrder $review 0
    $Sections.Children.Clear()
    $state = Get-Content $file -Raw | ConvertFrom-Json
    Restore-Sections
    $restored = $Sections.Children[0]
    if ($restored.FindName('Heading').Text -ne 'Review') { throw 'Section order failed' }
    $tasks = $restored.FindName('Tasks').Children
    if ($tasks[0].Children[2].Text -ne 'Second' -or !$tasks[0].Children[0].IsChecked -or $tasks[1].Children[2].Text -ne 'First') { throw 'Task order failed' }
    Undo-Note
    if ($Sections.Children[1].FindName('Heading').Text -ne 'Review') { throw 'Undo section order failed' }
    $list = $Sections.Children[1].FindName('Tasks').Children
    $list.RemoveAt(0)
    Save-Note
    Undo-Note
    $list = $Sections.Children[1].FindName('Tasks').Children
    if ($list.Count -ne 2 -or !$list[0].Children[0].IsChecked) { throw 'Undo deletion failed' }
    $list[0].Children[0].IsChecked = $false
    Save-Note
    if (Select-String -LiteralPath $history -SimpleMatch '[Review] Second') { throw 'Uncheck failed' }
    Undo-Note
    if (!(Select-String -LiteralPath $history -SimpleMatch '[Review] Second')) { throw 'Undo archive failed' }
    $Sections.Children[1].FindName('Heading').Text = 'Changed'
    Undo-Note
    if ($Sections.Children[1].FindName('Heading').Text -ne 'Review') { throw 'Undo pending edit failed' }
    $steps = $undoStack.Count
    Save-Note
    if ($steps -ne $undoStack.Count) { throw 'Duplicate undo step' }
    [IO.Directory]::Delete($folder, $true)
    return
}
$created = $false
$activate = [Threading.EventWaitHandle]::new($false, 'AutoReset', 'Local\DeskNote.Checklist.Show')
$mutex = [Threading.Mutex]::new($true, 'Local\DeskNote.Checklist.Instance', [ref]$created)
if (!$created) {
    [void]$activate.Set()
    return
}
$showTimer = New-Object Windows.Threading.DispatcherTimer
$showTimer.Interval = [TimeSpan]::FromMilliseconds(300)
$showTimer.Add_Tick({
    if ($activate.WaitOne(0)) {
        if ($window.WindowState -eq 'Minimized') { $window.WindowState = 'Normal' }
        [void]$window.Activate()
    }
})
$showTimer.Start()
try {
    Save-Note
    [void]$window.ShowDialog()
} finally { $mutex.ReleaseMutex(); $mutex.Dispose() }
