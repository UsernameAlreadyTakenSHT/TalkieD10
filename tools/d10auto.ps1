# Outils pour piloter une instance de D10.exe par messages Windows (sans toucher a la souris).
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public class D {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode, EntryPoint="SendMessageW")] public static extern IntPtr SendText(IntPtr h, uint m, IntPtr w, string l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr GetMenu(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetSubMenu(IntPtr m, int i);
  [DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr m);
  [DllImport("user32.dll")] public static extern uint GetMenuItemID(IntPtr m, int i);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetMenuString(IntPtr m, uint i, StringBuilder s, int n, uint f);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int ht, bool rp);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  public delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EP p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EP p, IntPtr l);
  public struct RECT { public int L, T, R, B; }
  public static List<IntPtr> Top(uint pid) { var o = new List<IntPtr>(); EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) o.Add(h); return true; }, IntPtr.Zero); return o; }
  public static List<IntPtr> Kids(IntPtr w) { var o = new List<IntPtr>(); EnumChildWindows(w, (h, l) => { o.Add(h); return true; }, IntPtr.Zero); return o; }
  public static string Cls(IntPtr h) { var s = new StringBuilder(128); GetClassName(h, s, 128); return s.ToString(); }
  public static string Txt(IntPtr h) { var s = new StringBuilder(512); GetWindowText(h, s, 512); return s.ToString(); }
}
'@
$SP = 'C:\Users\PC\AppData\Local\Temp\claude\s\583323462395\scratchpad'
function Get-D10Windows([int]$ProcId) { [D]::Top([uint32]$ProcId) | ForEach-Object { [pscustomobject]@{ H = $_; Cls = [D]::Cls($_); Txt = [D]::Txt($_) } } }
function Get-D10Main([int]$ProcId) { (Get-D10Windows $ProcId | Where-Object { $_.Cls -eq 'ThunderRT6FormDC' -and $_.Txt -like 'D10*' } | Select-Object -First 1).H }
function Save-Shot($h, [string]$name) {
  $r = New-Object D+RECT; [D]::GetWindowRect($h, [ref]$r) | Out-Null; $w = $r.R - $r.L; $ht = $r.B - $r.T
  $bmp = New-Object Drawing.Bitmap $w, $ht; $g = [Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc(); [D]::PrintWindow($h, $dc, 2) | Out-Null; $g.ReleaseHdc($dc)
  $bmp.Save("$SP\$name.png"); $g.Dispose(); $bmp.Dispose(); "$SP\$name.png (${w}x${ht})"
}
function Get-Kid($h, [string]$cls) { [D]::Kids($h) | Where-Object { [D]::Cls($_) -eq $cls } }
function Click-At($h, [int]$x, [int]$y) { $l = [IntPtr](($y -shl 16) -bor $x); [D]::PostMessage($h, 0x0201, [IntPtr]1, $l) | Out-Null; Start-Sleep -Milliseconds 60; [D]::PostMessage($h, 0x0202, [IntPtr]0, $l) | Out-Null }
function Wait-Dlg([int]$ProcId, [int]$ms = 3000) { $t = 0; while ($t -lt $ms) { $d = Get-D10Windows $ProcId | Where-Object { $_.Cls -eq '#32770' } | Select-Object -First 1; if ($d) { return $d }; Start-Sleep -Milliseconds 150; $t += 150 }; $null }
function Push-Button($dlg, [string]$text) { $b = [D]::Kids($dlg.H) | Where-Object { [D]::Cls($_) -eq 'Button' -and [D]::Txt($_) -eq $text } | Select-Object -First 1; if ($b) { [D]::PostMessage([IntPtr]$b, 0x00F5, [IntPtr]0, [IntPtr]0) | Out-Null; $true } else { $false } }
function Open-Rdt([int]$ProcId, [string]$path) {
  $h = Get-D10Main $ProcId; $d = Wait-Dlg $ProcId 300
  if (-not $d) { [D]::PostMessage([IntPtr]$h, 0x0111, [IntPtr]3, [IntPtr]0) | Out-Null; $d = Wait-Dlg $ProcId }
  if ($d -and $d.Txt -ne 'Open') { Push-Button $d '&No' | Out-Null; Start-Sleep -Milliseconds 700; $d = Wait-Dlg $ProcId }
  if (-not $d -or $d.Txt -ne 'Open') { return "ECHEC: pas de boite Ouvrir" }
  $e = [D]::Kids($d.H) | Where-Object { [D]::Cls($_) -eq 'Edit' } | Select-Object -First 1
  [D]::SendText([IntPtr]$e, 0x000C, [IntPtr]0, $path) | Out-Null; Start-Sleep -Milliseconds 300
  Push-Button $d '&Open' | Out-Null; Start-Sleep -Milliseconds 1500
  [D]::Txt([IntPtr](Get-D10Main $ProcId))
}
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public class D2 {
  [DllImport("user32.dll", CharSet=CharSet.Unicode, EntryPoint="SendMessageW")] public static extern IntPtr SendSB(IntPtr h, uint m, IntPtr w, StringBuilder l);
  public static string Item(IntPtr h, int i) { var s = new StringBuilder(256); SendSB(h, 0x0148, (IntPtr)i, s); return s.ToString(); }
  public static string Text(IntPtr h) { var s = new StringBuilder(256); SendSB(h, 0x000D, (IntPtr)256, s); return s.ToString(); }
}
'@
function Get-Form([int]$ProcId, [string]$like) { (Get-D10Windows $ProcId | Where-Object { $_.Cls -eq 'ThunderRT6FormDC' -and $_.Txt -like $like } | Select-Object -First 1).H }
function Get-Controls($form) {
  $m = New-Object D+RECT; [D]::GetWindowRect([IntPtr]$form, [ref]$m) | Out-Null
  [D]::Kids([IntPtr]$form) | ForEach-Object { $c = [D]::Cls($_); if ($c -match 'ComboBox|TextBox|CheckBox|OptionButton') { $r = New-Object D+RECT; [D]::GetWindowRect([IntPtr]$_, [ref]$r) | Out-Null
    $o = [ordered]@{ H = $_; Kind = $c -replace 'ThunderRT6', ''; X = $r.L - $m.L; Y = $r.T - $m.T; Vis = [D]::IsWindowVisible($_); Val = ''; N = 0; Items = '' }
    if ($c -match 'ComboBox') { $hh = [IntPtr]$_; $n = [D]::SendMessage($hh, 0x0146, [IntPtr]0, [IntPtr]0).ToInt64(); $s = [D]::SendMessage($hh, 0x0147, [IntPtr]0, [IntPtr]0).ToInt64(); if ($s -gt 100000) { $s = -1 }; $o.N = $n; $o.Val = "#$s " + $(if ($s -ge 0) { [D2]::Item($hh, $s) }); $o.Items = $(if ($n -gt 0) { (0..($n - 1) | ForEach-Object { [D2]::Item($hh, $_) }) -join '|' }) }
    elseif ($c -match 'CheckBox|OptionButton') { $o.Val = [D]::Txt($_) + ' = ' + [int][D]::SendMessage([IntPtr]$_, 0x00F0, [IntPtr]0, [IntPtr]0) }
    else { $o.Val = [D2]::Text([IntPtr]$_) }
    [pscustomobject]$o } } | Sort-Object Y, X
}
function Push-Any($win, [string]$text) { $b = [D]::Kids([IntPtr]$win) | Where-Object { [D]::Cls($_) -match 'Button' -and [D]::Txt($_) -eq $text } | Select-Object -First 1; if ($b) { [D]::PostMessage([IntPtr]$b, 0x00F5, [IntPtr]0, [IntPtr]0) | Out-Null; $true } else { $false } }
function Get-Sub([int]$ProcId) { (Get-D10Windows $ProcId | Where-Object { $_.Cls -eq 'ThunderRT6FormDC' -and $_.Txt -notlike 'D10*' } | Select-Object -First 1) }
function Set-Text($h, [string]$t) { [D]::SendText([IntPtr]$h, 0x000C, [IntPtr]0, $t) | Out-Null }
function Set-Combo($h, [int]$i) { [D]::SendMessage([IntPtr]$h, 0x014E, [IntPtr]$i, [IntPtr]0) | Out-Null; $p = [D]::Kids([IntPtr]0) ; $id = 0
  Add-Type -Name U3 -Namespace W -MemberDefinition '[DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr h); [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);' -ErrorAction SilentlyContinue
  $par = [W.U3]::GetParent([IntPtr]$h); $cid = [W.U3]::GetDlgCtrlID([IntPtr]$h); [D]::SendMessage($par, 0x0111, [IntPtr]((1 -shl 16) -bor $cid), [IntPtr]$h) | Out-Null }
function Dlg-Text($d) { ([D]::Kids([IntPtr]$d.H) | Where-Object { [D]::Cls($_) -eq 'Static' } | ForEach-Object { [D]::Txt($_) }) -join ' ' }
function Save-RdtAs([int]$ProcId, [string]$path) {
  if (Test-Path $path) { Remove-Item $path -Force }
  $h = Get-D10Main $ProcId; [D]::PostMessage([IntPtr]$h, 0x0111, [IntPtr]5, [IntPtr]0) | Out-Null; $d = Wait-Dlg $ProcId
  if (-not $d) { return 'ECHEC: pas de boite Enregistrer' }
  $e = [D]::Kids($d.H) | Where-Object { [D]::Cls($_) -eq 'Edit' } | Select-Object -First 1; Set-Text $e $path; Start-Sleep -Milliseconds 300
  Push-Button $d '&Save' | Out-Null; Start-Sleep -Milliseconds 1200
  for ($n = 0; $n -lt 3; $n++) { $d = Wait-Dlg $ProcId 500; if (-not $d) { break }; "dlg: $(Dlg-Text $d)"; foreach ($b in 'OK', '&Yes') { if (Push-Any $d.H $b) { break } }; Start-Sleep -Milliseconds 400 }
  if (Test-Path $path) { "enregistre $((Get-Item $path).Length) octets" } else { 'ECHEC: fichier absent' }
}
