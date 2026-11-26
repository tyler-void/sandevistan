<#
  UI Automation helpers (dot-source): find and operate controls of a running app through Windows UI Automation, i.e.
  the app's own accessibility tree (no simulated input, no edits to the app's private settings store).
  Used for NVIDIA App (CEF/Chromium: its tree appears after the first query, so Get-UiaWindow polls).
    . .\lib-uia.ps1
    $w = Get-UiaWindow -ProcessName 'NVIDIA App' -Title 'NVIDIA'
    Get-UiaControls $w | Format-Table
    Invoke-UiaControl $w -Name 'CLOSE' -Type Button
#>
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$script:UA = [Windows.Automation.AutomationElement]

function Get-UiaWindow([string]$ProcessName, [string]$Title, [int]$TimeoutS = 20) {
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt $TimeoutS) {
    foreach ($p in @(Get-Process $ProcessName -ErrorAction SilentlyContinue)) {
      $w = $script:UA::RootElement.FindFirst([Windows.Automation.TreeScope]::Children, (New-Object Windows.Automation.PropertyCondition($script:UA::ProcessIdProperty, $p.Id)))
      if ($w -and (-not $Title -or $w.Current.Name -eq $Title)) {
        # Chromium builds the full tree after the first client query: wait until it has content
        for ($i = 0; $i -lt 10; $i++) {
          if ($w.FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition).Count -gt 10) { return $w }
          Start-Sleep -Milliseconds 800
        }
        return $w
      }
    }
    Start-Sleep -Milliseconds 500
  }
  throw "window not found: $ProcessName '$Title'"
}

function Get-UiaControls($Window, [string]$TypePattern = 'Button|TabItem|ListItem|Hyperlink|CheckBox|MenuItem|Text|RadioButton|ComboBox|Custom') {
  $Window.FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition) |
    Where-Object { $_.Current.Name -and $_.Current.ControlType.ProgrammaticName -match $TypePattern } |
    ForEach-Object {
      $toggle = $null
      try { $tp = $_.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern); $toggle = $tp.Current.ToggleState } catch { }
      [pscustomobject]@{ Type = $_.Current.ControlType.ProgrammaticName.Replace('ControlType.', ''); Name = $_.Current.Name; Toggle = $toggle; Enabled = $_.Current.IsEnabled; Element = $_ }
    }
}

function Find-UiaControl($Window, [string]$Name, [string]$Type, [switch]$Like) {
  $c = @(Get-UiaControls $Window | Where-Object { ($(if ($Like) { $_.Name -like $Name } else { $_.Name -eq $Name })) -and (-not $Type -or $_.Type -eq $Type) })
  if ($c.Count -eq 0) { throw "control not found: '$Name' ($Type)" }
  if ($c.Count -gt 1) { throw "control ambiguous: '$Name' ($Type) matches $($c.Count)" }
  $c[0]
}

# Invoke (buttons, links, list items) through the element's own pattern; returns the control
function Invoke-UiaControl($Window, [string]$Name, [string]$Type, [switch]$Like) {
  $c = Find-UiaControl $Window $Name $Type -Like:$Like
  $e = $c.Element; $done = $false
  foreach ($pat in [Windows.Automation.InvokePattern]::Pattern, [Windows.Automation.SelectionItemPattern]::Pattern, [Windows.Automation.TogglePattern]::Pattern) {
    try {
      $p = $e.GetCurrentPattern($pat)
      if ($pat -eq [Windows.Automation.InvokePattern]::Pattern) { $p.Invoke() }
      elseif ($pat -eq [Windows.Automation.SelectionItemPattern]::Pattern) { $p.Select() }
      else { $p.Toggle() }
      $done = $true; break
    } catch { }
  }
  if (-not $done) { throw "no invoke/select/toggle pattern on '$Name'" }
  $c
}

# Set a toggle control to the wanted state (On/Off) and read it back
function Set-UiaToggle($Window, [string]$Name, [ValidateSet('On', 'Off')][string]$State, [string]$Type, [switch]$Like) {
  $c = Find-UiaControl $Window $Name $Type -Like:$Like
  $tp = $c.Element.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern)
  if ("$($tp.Current.ToggleState)" -ne $State) { $tp.Toggle(); Start-Sleep -Milliseconds 600 }
  $after = "$($c.Element.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Current.ToggleState)"
  if ($after -ne $State) { throw "toggle '$Name' is $after after setting $State" }
  $after
}
