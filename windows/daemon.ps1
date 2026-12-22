# Retries until the device is really in download mode, keeps the session open.
$w='C:\sy108work\new1220\spd_dump'; $c='C:\sy108work\new1220\cmd.txt'; $g='C:\sy108work\new1220\session.log'
Set-Location $w
$end=(Get-Date).AddHours(12); $try=0
while((Get-Date) -lt $end){
  $try++; Set-Content $c '' -NoNewline
  $p=New-Object Diagnostics.Process
  $p.StartInfo.FileName='cmd.exe'
  $p.StartInfo.Arguments='/c spd_dump.exe --wait 3600 skip_confirm 1 exec_addr 0x3f28 fdl fdl1 0x28007000 fdl fdl2 0x9efffe00 exec timeout 180000 path backup > ..\session.log 2>&1'
  $p.StartInfo.WorkingDirectory=$w; $p.StartInfo.UseShellExecute=$false; $p.StartInfo.RedirectStandardInput=$true
  [void]$p.Start(); $n=0
  while(-not $p.HasExited){
    $s=[IO.File]::Open($g,'Open','Read','ReadWrite');$r=New-Object IO.StreamReader($s);$t=$r.ReadToEnd();$r.Close()
    if($t -match 'failed|timeout reached' -and $t -notmatch 'EXEC FDL2'){ $p.StandardInput.WriteLine(''); Start-Sleep 1; if(-not $p.HasExited){ taskkill /T /F /PID $p.Id | Out-Null } ; break }
    $l=@(Get-Content $c); while($n -lt $l.Count){ if($l[$n].Trim()){ $p.StandardInput.WriteLine($l[$n]); $p.StandardInput.Flush() }; $n++ }
    Start-Sleep -Milliseconds 500 }
  $t=Get-Content $g -Raw
  if($t -match 'EXEC FDL2'){ Add-Content $g 'DAEMON: exited'; break }
  Add-Content 'C:\sy108work\new1220\tries.log' "$(Get-Date) try $try failed"
  Start-Sleep 2 }
