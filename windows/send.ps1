# Usage: send.ps1 -Cmds "a;b" -Max 50 : feeds commands, returns as soon as all prompts are back
param([string]$Cmds,[int]$Max=50)
$g='C:\sy108work\new1220\session.log'
function RawLog{ $s=[IO.File]::Open($g,'Open','Read','ReadWrite'); $r=New-Object IO.StreamReader($s); $t=$r.ReadToEnd(); $r.Close(); $t }
$a=RawLog; $n=([regex]::Matches($a,'FDL2 ?>')).Count; $len=$a.Length
$list=@($Cmds -split ';'|?{$_.Trim()})
if($list.Count){ Add-Content 'C:\sy108work\new1220\cmd.txt' ($list -join "`r`n") }
$sw=[Diagnostics.Stopwatch]::StartNew(); $done=$false
while($sw.Elapsed.TotalSeconds -lt $Max){
  Start-Sleep -Milliseconds 400; $t=RawLog
  if($t -match 'DAEMON: exited'){break}
  if(([regex]::Matches($t,'FDL2 ?>')).Count -ge $n+$list.Count){$done=$true;break}
}
$t=(RawLog); $o=$t.Substring([Math]::Min($len,$t.Length)) -replace "[^\r\n]*\r(?!\n)",''
"done=$done secs=$([int]$sw.Elapsed.TotalSeconds)"; if($o.Length -gt 6000){$o.Substring($o.Length-6000)}else{$o}
