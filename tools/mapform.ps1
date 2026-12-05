# Releve automatique : change chaque champ d'une fenetre du logiciel D10, enregistre, et note les octets qui bougent.
param([string]$Name, [int]$TreeY, [int]$TabX = -1, [int]$TabY = -1, [int]$MaxY = 2000, [int]$GridRow = 0)
$SP = 'C:\Users\PC\AppData\Local\Temp\claude\s\583323462395\scratchpad'; . "$SP\d10auto.ps1"; $procId = [int](Get-Content "$SP\pidB.txt")
Add-Type -Name U4 -Namespace W -MemberDefinition '[DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);' -ErrorAction SilentlyContinue
function Close-Sub { for ($i = 0; $i -lt 4; $i++) { $f = Get-Sub $procId; if (-not $f) { return }; foreach ($b in '&Cancel', 'Cancel', '&Close', 'Close') { if (Push-Any $f.H $b) { break } }; Start-Sleep -Milliseconds 500 } }
function Open-Form { Close-Sub; $h = Get-D10Main $procId; $tree = [IntPtr](Get-Kid $h 'TreeView20WndClass' | Select-Object -First 1); Click-At $tree 80 $TreeY; Start-Sleep -Milliseconds 1100
  if ($GridRow -gt 0) { $g = [IntPtr](Get-Kid $h 'MSFlexGridWndClass' | Where-Object { [D]::IsWindowVisible($_) } | Select-Object -First 1); $l = [IntPtr](((43 + 19 * ($GridRow - 1)) -shl 16) -bor 150)
    [D]::PostMessage($g, 0x0201, [IntPtr]1, $l) | Out-Null; [D]::PostMessage($g, 0x0202, [IntPtr]0, $l) | Out-Null; [D]::PostMessage($g, 0x0203, [IntPtr]1, $l) | Out-Null; [D]::PostMessage($g, 0x0202, [IntPtr]0, $l) | Out-Null; Start-Sleep -Milliseconds 1300 }
  $f = Get-Sub $procId; if ($f -and $TabX -ge 0) { $tab = [IntPtr]([D]::Kids([IntPtr]$f.H) | Where-Object { [D]::Cls($_) -eq 'SSTabCtlWndClass' } | Select-Object -First 1); Click-At $tab $TabX $TabY; Start-Sleep -Milliseconds 500 }; $f }
function Live($f) { Get-Controls $f.H | Where-Object { $_.Vis -and $_.X -gt 0 -and $_.Y -lt $MaxY -and $_.Kind -ne 'OptionButton' } }
$out = "$SP\map-$Name.txt"; Set-Content $out ''
Open-Rdt $procId "$SP\b-base.rdt" | Out-Null; $d = Wait-Dlg $procId 1200; if ($d) { Push-Any $d.H 'OK' | Out-Null; Start-Sleep -Milliseconds 400 }
$h = Get-D10Main $procId; $tree = [IntPtr](Get-Kid $h 'TreeView20WndClass' | Select-Object -First 1)
$f = Open-Form
if (-not $f -and $TreeY -gt 200) { Click-At $tree 11 227; Start-Sleep -Milliseconds 400; Click-At $tree 11 209; Start-Sleep -Milliseconds 500; $f = Open-Form }
$f = $f; if (-not $f) { Add-Content $out 'ECHEC pas de fenetre'; return }
Save-Shot ([IntPtr]$f.H) "map-$Name" | Out-Null
$list = @(Live $f | ForEach-Object { "$($_.Kind)|$($_.X)|$($_.Y)" }); Close-Sub
Copy-Item "$SP\b-base.rdt" "$SP\map-prev.rdt" -Force
foreach ($id in $list) { $k, $x, $y = $id.Split('|')
  try {
    $f = Open-Form; if (-not $f) { Add-Content $out "$id ECHEC pas de fenetre"; continue }
    $c = Live $f | Where-Object { $_.Kind -eq $k -and $_.X -eq [int]$x -and $_.Y -eq [int]$y } | Select-Object -First 1
    if (-not $c) { Add-Content $out "$id introuvable"; Close-Sub; continue }
    if (-not [W.U4]::IsWindowEnabled([IntPtr]$c.H)) { Add-Content $out "$id grise old=[$($c.Val)] items={$($c.Items)}"; Close-Sub; continue }
    $new = ''
    if ($k -eq 'ComboBox') { $n = [int]$c.N; if ($n -lt 2) { Add-Content $out "$id liste-courte old=[$($c.Val)] items={$($c.Items)}"; Close-Sub; continue }
      $cur = [int](($c.Val -split ' ')[0].TrimStart('#')); $ni = if ($cur -lt 0) { 1 } else { ($cur + 1) % $n }; Set-Combo $c.H $ni; $new = "#$ni" }
    elseif ($k -eq 'CheckBox') { [D]::SendMessage([IntPtr]$c.H, 0x00F5, [IntPtr]0, [IntPtr]0) | Out-Null; $new = 'clic' }
    else { $v = $c.Val; if ($v -match '^\d+$') { $new = [string]([int]$v + 1) } elseif ($v -eq '') { $new = '7' } else { $new = '7' + $v.Substring(1) }; Set-Text $c.H $new }
    Start-Sleep -Milliseconds 200
    foreach ($b in '&OK', 'Ok', 'OK') { if (Push-Any $f.H $b) { break } }; Start-Sleep -Milliseconds 700
    $msg = ''; for ($i = 0; $i -lt 3; $i++) { $d = Wait-Dlg $procId 250; if (-not $d) { break }; $msg += "[$(Dlg-Text $d)]"; Push-Any $d.H 'OK' | Out-Null; Start-Sleep -Milliseconds 300 }
    if (Get-Sub $procId) { Close-Sub }
    Save-RdtAs $procId "$SP\map-cur.rdt" | Out-Null
    $diff = python -I -c "a=open(r'$SP\map-prev.rdt','rb').read(); b=open(r'$SP\map-cur.rdt','rb').read(); d=[i for i in range(min(len(a),len(b))) if a[i]!=b[i]]; print(len(b), len(d), ' '.join('%x:%d>%d'%(i,a[i],b[i]) for i in d[:14]))"
    Copy-Item "$SP\map-cur.rdt" "$SP\map-prev.rdt" -Force
    Add-Content $out "$id old=[$($c.Val)] new=$new $msg diff=[$diff] items={$($c.Items)}"
  } catch { Add-Content $out "$id ERREUR $($_.Exception.Message)"; if (-not (Get-Process -Id $procId -ErrorAction SilentlyContinue)) { Add-Content $out 'LOGICIEL PLANTE'; break } } }
Get-Content $out | Where-Object { $_ } | ForEach-Object { if ($_.Length -gt 250) { $_.Substring(0, 250) + '...' } else { $_ } }
