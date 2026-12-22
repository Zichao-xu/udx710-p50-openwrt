# RAM-boot test: reset FDL2 session, wait for download mode, send an SPL into RAM, log USB events. No flash writes.
param([string]$Spl='splloader-p50pro.bin',[int]$Max=100,[switch]$Reset)
$ProgressPreference='SilentlyContinue'
$w='C:\sy108work\new1220\spd_dump'; $o='C:\sy108work\new1220\ram.log'; $u='C:\sy108work\new1220\ramusb.log'
Set-Location $w; Set-Content $u "$(Get-Date -f HH:mm:ss.f) start $Spl"
function Dev{ (Get-PnpDevice -PresentOnly -ea 0|?{$_.InstanceId -match 'VID_1782|VID_0000|VID_1D6B|VID_18D1|VID_0525'}|%{"$($_.FriendlyName) <$($_.InstanceId)> $($_.Status)"}) -join ' ; ' }
if($Reset){ Add-Content C:\sy108work\new1220\cmd.txt 'reset'
 $k=0; while((Dev) -match '4D00' -and $k -lt 40){Start-Sleep -Milliseconds 250;$k++}
 Add-Content $u "$(Get-Date -f HH:mm:ss.f) after reset: gone=$(-not ((Dev) -match '4D00'))"
 gcim Win32_Process -Filter "Name='powershell.exe'"|?{$_.CommandLine -match 'new1220\\daemon.ps1'}|%{Stop-Process -Id $_.ProcessId -Force}
 gps spd_dump -ea 0|?{$_.Path -like 'C:\sy108work\new1220\*'}|Stop-Process -Force }
$p=Start-Process cmd.exe -ArgumentList "/c spd_dump.exe --wait 40 skip_confirm 1 exec_addr 0x3f28 fdl $Spl 0x28007000 > $o 2>&1 < nul" -WindowStyle Hidden -PassThru
$end=(Get-Date).AddSeconds($Max);$prev='';$sent=$null
while((Get-Date) -lt $end){
 $x=Dev; $ip=(gcim Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=true'|%{$_.IPAddress}|?{$_ -match '^192\.168\.(66|9)\.'}) -join ','
 $s="$x | ip=$ip"; if($s -ne $prev){Add-Content $u "$(Get-Date -f HH:mm:ss.f) $s";$prev=$s}
 if($ip){break}
 Start-Sleep -Milliseconds 300 }
Add-Content $u "$(Get-Date -f HH:mm:ss.f) END"
