# Backup + removal for the "2027 tax notice" RAT (Rainmeter sideload, C2 gfhfbvjyewsd.cn:8443).
# Run as Administrator with the PC's network UNPLUGGED:
#   backup only (changes nothing on the PC):  powershell -NoProfile -ExecutionPolicy Bypass -File backup_and_clean.ps1
#   backup then remove:                       powershell -NoProfile -ExecutionPolicy Bypass -File backup_and_clean.ps1 -Clean
# After -Clean: REBOOT (network still unplugged) and run -Clean once more. The second run must report nothing found.
# Only items recognised one by one are removed (Targets in common.ps1). A strong indicator elsewhere is never a reason to
# remove something that was not recognised itself; such things are listed as LEFT ALONE.
# For every single item: 1. copy it (a failed copy means the item stays), 2. read it again and compare with what was
# listed (a difference means the item stays), 3. remove it.
# Not copied, because a copy would spread keys or readable chats: the two LineTraitor key files and *.edb.decrypted.
# -PlanFile (used by START.cmd) is the list the user said Y to. Anything not in it, or different by now, stays.
# It never force-kills a process (the RAT can bluescreen the PC if its process is marked critical); a file in use is kept
# and reported as locked, to be run again after a restart. It never deletes accounts, drivers, C:\Windows\Temp files or LINE's own .edb / -wal / -shm files.
param([switch]$Clean, [string]$OutRoot, [string]$ResultFile, [string]$PlanFile)
$env:PSModulePath = "$PSHOME\Modules"   # only Windows' own PowerShell modules, never one placed in a user folder

# A 32-bit PowerShell on 64-bit Windows is shown SysWOW64 and the 32-bit registry instead of the real ones and would
# miss things. No result file is written, so the front end treats this as "did not finish", never as "nothing found".
if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
  Write-Host 'NOT CHECKED, NOTHING CHANGED: this is a 32-bit PowerShell on 64-bit Windows and it cannot see the whole system. This is NOT a clean result. Open the tool folder in File Explorer and run the .cmd file there.' -ForegroundColor Red
  exit 2
}

$ErrorActionPreference = 'Continue'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'Must run as Administrator. Nothing done.' -ForegroundColor Red; exit 1 }

$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
# Without all of common.ps1 nothing can be checked, and an empty answer must never look like a clean one.
$ErrorActionPreference = 'Stop'
try {
  $CommonLoaded = ''
  . (Join-Path $PSScriptRoot 'common.ps1')
  if ($CommonLoaded -cne 'ok') { throw 'not loaded to the end' }
  foreach ($n in 'Select-Codes', 'Expand-Norm', 'Test-LinkItem', 'Get-ChainState', 'Get-FileFact', 'Resolve-ShortNames', 'Get-ExeRaw', 'Get-ExePath',
      'Test-InNest', 'Get-NestDoubt', 'New-Doubt', 'Test-NestMentioned', 'Test-BadRunValue', 'New-Target', 'New-Left', 'Get-RunKeyList', 'Get-RunHits',
      'Get-ServiceHits', 'Get-TaskHits', 'Get-TreeNoFollow', 'Test-KeyLogFormat', 'Get-NestFacts', 'Get-DriverHits', 'Get-OddSvchost', 'Get-DefenderFacts',
      'Get-C2Traces', 'Get-ProfileDirs', 'Get-LineFacts', 'Get-CurrentFact', 'Get-Findings', 'Write-ResultFile') { if (-not (Test-Path -LiteralPath "function:$n")) { throw "missing $n" } }
} catch {
  Write-Host 'NOT CHECKED, NOTHING CHANGED: the tool could not load its own file common.ps1 (missing, damaged, locked or blocked by antivirus). This is NOT a clean result. Extract the whole archive again and retry.' -ForegroundColor Red
  exit 3
}
$ErrorActionPreference = 'Continue'
if (-not $OutRoot) { $OutRoot = $PSScriptRoot }
$ev  = Join-Path $OutRoot ("evidence_{0}_{1}" -f $env:COMPUTERNAME, $stamp)
New-Item -ItemType Directory -Path $ev -Force -ErrorAction Stop | Out-Null
$log = Join-Path $ev 'actions.log'
function Log($m, $color = 'Gray') { $line = "{0}  {1}" -f (Get-Date -Format 'HH:mm:ss'), $m; Add-Content -LiteralPath $log -Value $line -Encoding UTF8; Write-Host $line -ForegroundColor $color }
Log ("Mode={0}" -f $(if ($Clean) { 'BACKUP+CLEAN' } else { 'BACKUP ONLY' }))

$pending = @()      # services marked for deletion: Windows removes them at the next restart
$failed = @()       # could not be done
$removed = @()
$manifest = @()
$saveNo = 0

function Add-Manifest($original, $saved, $size) { $script:manifest += [pscustomobject]@{ Original = $original; SavedAs = $saved; Size = $size; SHA256 = (Get-FileFact $saved).Split('|')[1] } }
function New-SavePath($subdir, $leaf) {
  # numbered, so two files with the same name never share a copy; ".vir" so that nothing can be opened by accident
  $script:saveNo++
  $dir = Join-Path $ev $subdir
  New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop | Out-Null
  return (Join-Path $dir ("{0:000}_{1}" -f $script:saveNo, $leaf))
}
function Save-Text($t, $leaf, $text) {
  $dst = New-SavePath 'settings' $leaf
  Set-Content -LiteralPath $dst -Value $text -Encoding UTF8 -ErrorAction Stop
  if (-not (Get-Item -LiteralPath $dst -Force -ErrorAction Stop).Length) { throw 'the backup file is empty' }
  Add-Manifest $t.Id $dst $null
  return $dst
}
# One item. Returns true only when a complete copy exists.
function Save-Target($t) {
  try {
    if ($t.Kind -eq 'service') {
      # a double-clicked .reg would put the service back, so ".vir" here too
      $dst = New-SavePath 'settings' ('service_' + ($t.Name -replace '[^\w.-]', '_') + '.reg.vir')
      $out = & "$System32\reg.exe" export "HKLM\SYSTEM\CurrentControlSet\Services\$($t.Name)" "$dst" /y 2>&1
      if ($LASTEXITCODE -ne 0 -or -not [IO.File]::Exists($dst) -or -not (Get-Item -LiteralPath $dst -Force).Length) { throw "reg export exit code $LASTEXITCODE $out" }
      Add-Manifest $t.Id $dst $null
    }
    elseif ($t.Kind -eq 'run') { $dst = Save-Text $t 'run_value.txt' ("Key:  {0}`r`nName: {1}`r`nType|Data: {2}" -f $t.Key, $t.Name, $t.Fact) }
    elseif ($t.Kind -like 'def*') { $dst = Save-Text $t 'defender_setting.txt' ("{0}: {1} ({2})`r`nAll settings looked at before: {3}" -f $t.Kind, $t.Id, $t.Fact, $Find.Defender.Values) }
    else {
      # look again right now: a level of the path may have been swapped for a link since it was listed
      $c = Get-ChainState $t.Path
      if ($c.State -ne 'ok') { throw "link, missing or unreadable at $($c.At)" }
      $dst = New-SavePath $(if ($t.Kind -eq 'linelog') { 'linetraitor_logs_PRIVATE' } else { $t.Kind }) ([IO.Path]::GetFileName($t.Path) + '.vir')
      Copy-Item -LiteralPath $t.Path -Destination $dst -ErrorAction Stop
      [IO.File]::SetAttributes($dst, [IO.FileAttributes]::Normal)
      if ((Get-FileFact $dst) -cne $t.Fact) { throw 'the copy is not the same as the file that was listed' }
      Add-Manifest $t.Path $dst $t.Fact.Split('|')[0]
    }
    Log "saved  $($t.Id)  ->  $dst"
    return $true
  } catch { Log "SAVE FAILED, will be kept: $($t.Id) : $($_.Exception.Message)" 'Red'; return $false }
}

# One file, never a link, never a folder, never outside $root. A file in use is kept and reported, nothing is queued.
function Remove-File($path, $root) {
  if (-not [IO.Path]::GetFullPath($path).StartsWith($root.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { Log "REFUSED to delete outside $root : $path" 'Red'; $script:failed += "delete $path"; return }
  $c = Get-ChainState $path
  if ($c.State -ne 'ok') { Log "REFUSED to delete, link or unreadable level at $($c.At) : $path" 'Red'; $script:failed += "manual $path"; return }
  try {
    [IO.File]::SetAttributes($path, [IO.FileAttributes]::Normal)
    [IO.File]::Delete($path)
    Log "deleted  $path" 'Green'; $script:removed += $path
  } catch {
    Log "LOCKED, not deleted. Restart the PC and run this again:  $path : $($_.Exception.Message)" 'Yellow'
    $script:failed += "locked $path"
  }
}
function Remove-EmptyFolder($dir) {
  if ((Get-ChainState $dir).State -ne 'ok') { return }
  try { if (-not @([IO.Directory]::GetFileSystemEntries($dir)).Count) { [IO.Directory]::Delete($dir, $false); Log "empty folder removed  $dir" 'Green' } } catch { Log "empty folder kept  $dir : $($_.Exception.Message)" 'Yellow' }
}

function Remove-Target($t) {
  if ($t.Kind -eq 'task') {
    & "$System32\schtasks.exe" /End    /TN "$($t.Name)" 2>&1 | Out-Null
    & "$System32\schtasks.exe" /Delete /TN "$($t.Name)" /F 2>&1 | Out-Null
    $rc = $LASTEXITCODE
    Log ("schtasks /Delete `"$($t.Name)`" exit code $rc (0 = removed)") $(if ($rc -eq 0) { 'Green' } else { 'Red' })
    if ($rc -eq 0) { $script:removed += $t.Id } else { $script:failed += "task $($t.Name)" }   # stays a failure even if the file goes now
    if ([IO.File]::Exists($t.Path)) { Remove-File $t.Path $t.Root }
  }
  elseif ($t.Kind -eq 'service') {
    # disable, ask it to stop, delete. No process is killed.
    $sn = $t.Name
    & "$System32\sc.exe" config "$sn" start= disabled 2>&1 | Out-Null
    Log "sc config `"$sn`" start= disabled exit code $LASTEXITCODE"
    $svcObj = Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -ieq $sn }
    if ($svcObj -and "$($svcObj.Status)" -ne 'Stopped') {
      & "$System32\sc.exe" stop "$sn" 2>&1 | Out-Null
      $rc = $LASTEXITCODE
      Log "sc stop `"$sn`" exit code $rc"
      if ($rc -eq 0) { try { $svcObj.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(20)); Log "service stopped: $sn" 'Green' } catch { Log "service did not stop within 20 seconds: $sn" 'Yellow' } }
    }
    & "$System32\sc.exe" delete "$sn" 2>&1 | Out-Null
    $rc = $LASTEXITCODE
    $gone = -not (Test-Path -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Services\$sn")
    if ($rc -eq 0 -and $gone) { Log "sc delete `"$sn`" exit code 0, service removed" 'Green'; $script:removed += $t.Id }
    elseif ($rc -eq 0 -or $rc -eq 1072) { Log "sc delete `"$sn`" exit code $rc, marked for deletion, removed at reboot" 'Yellow'; $script:pending += $t.Id }
    else { Log "SERVICE DELETE FAILED $sn : sc delete exit code $rc" 'Red'; $script:failed += "service $sn" }
  }
  elseif ($t.Kind -eq 'run') {
    # only this value, never the key. DeleteValue takes the exact name (Remove-ItemProperty -Name treats * ? [ ] as wildcards).
    try {
      $hive, $sub = $t.Key -split '\\', 2
      $w = $(if ($hive -eq 'HKEY_USERS') { [Microsoft.Win32.Registry]::Users } else { [Microsoft.Win32.Registry]::LocalMachine }).OpenSubKey($sub, $true)
      $w.DeleteValue($t.Name); $w.Close()
      Log "Run value deleted: $($t.Id)" 'Green'; $script:removed += $t.Id
    } catch { Log "RUN VALUE DELETE FAILED $($t.Id) : $($_.Exception.Message)" 'Red'; $script:failed += "Run value $($t.Id)" }
  }
  elseif ($t.Kind -eq 'defexcl') {
    try { Remove-MpPreference -ExclusionPath $t.Id -ErrorAction Stop; Log "Defender exclusion removed: $($t.Id)" 'Green'; $script:removed += $t.Id }
    catch { Log "Defender exclusion NOT removed ($($t.Id)): $($_.Exception.Message)" 'Red'; $script:failed += "defender $($t.Id)" }
  }
  elseif ($t.Kind -eq 'defaction') {
    try { Remove-MpPreference -LowThreatDefaultAction -ModerateThreatDefaultAction -HighThreatDefaultAction -SevereThreatDefaultAction -ErrorAction Stop; Log 'Defender default actions reset' 'Green'; $script:removed += $t.Id }
    catch { Log "Defender default actions NOT reset: $($_.Exception.Message)" 'Red'; $script:failed += "defender $($t.Id)" }
  }
  else { Remove-File $t.Path $t.Root }
}

# ---------- 1. locate (rules: common.ps1, the same as check_readonly.ps1) ----------
$Find = Get-Findings
$targets = @($Find.Targets)
foreach ($t in $targets) { Log "FOUND $($t.Kind): $($t.Detail)" 'Red' }
foreach ($l in $Find.Left) { Log ("LEFT ALONE, {0}: {1}" -f $(if ($l.Kind -eq 'locked') { 'looks like this malware but is locked or cannot be read, try again after a reboot' } elseif ($l.Kind -eq 'manual') { 'names a program in the nest but the path holds a link or cannot be checked, a person should look' } else { 'not recognised, a person should look' }), $l.Path) 'Yellow' }
if ($Find.Nest.Codes -contains 'nestlink') { Log "LEFT ALONE: a level of the nest folder path is a junction / symbolic link: $($Find.Nest.Chain.At) . Not followed." 'Yellow' }
foreach ($l in $Find.Line.Links) { Log "LEFT ALONE: link on the path, LINE items of this profile were not read: $l" 'Yellow' }
foreach ($x in $Find.Tasks.Alike) { Log "LEFT ALONE: task name resembles the malware task but is not identical: $x" 'Yellow' }
foreach ($x in $Find.Services.TsMgrElsewhere) { Log "LEFT ALONE: a service named TSMgrSvc runs from outside the nest, it may be legitimate: $x" 'Yellow' }
if ($Find.Mention.Count) { Log ('LEFT ALONE: the nest path is mentioned but the program is not confirmed to be inside it: ' + ($Find.Mention -join ' ; ')) 'Yellow' }
foreach ($x in $Find.Defender.Look) { Log "LEFT ALONE: Defender, cause unknown: $x" 'Yellow' }
if ($Find.Defender.CloudOff) { Log 'LEFT ALONE: Defender cloud reporting and sample submission are off. This malware does that, but a user can choose it too.' 'Yellow' }
foreach ($x in @($Find.Drivers.Files) + @($Find.Drivers.Services | ForEach-Object { "service $_" })) { if ($x) { Log "LEFT ALONE: name tp_<number>, may or may not belong to this malware: $x" 'Yellow' } }
foreach ($p in $Find.Svchost.Odd) { Log ("LEFT ALONE: svchost.exe with unexpected parent: PID {0} parent {1} {2}. No process is stopped." -f $p.PID, $p.ParentPID, $p.ParentName) 'Yellow' }
# only the area and how many: the names can be private folders and files that have nothing to do with this malware
foreach ($u in $Find.Unread) { Log ("COULD NOT READ (check is incomplete): {0}, {1} item(s)" -f $u.Area, @($u.Texts).Count) 'Red' }

# ---------- 2. what was agreed to ----------
$agreed = $null; $listed = @($targets | ForEach-Object { $_.Id }); $changed = 0
if ($PlanFile) {
  $agreed = @{}
  # an unreadable list means nothing was agreed to, never "everything"
  try {
    $list = Get-Content -LiteralPath $PlanFile -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
    foreach ($p in @($list.items)) { if ($p) { $agreed["$($p.Kind)|$($p.Id)"] = "$($p.Fact)"; $listed += "$($p.Id)" } }
  } catch { Log "the list of agreed items could not be read: $($_.Exception.Message)" 'Red'; $agreed = @{} }
  foreach ($k in $agreed.Keys) {
    if (@($targets | Where-Object { "$($_.Kind)|$($_.Id)" -ieq $k }).Count) { continue }
    $id = $k.Substring($k.IndexOf('|') + 1)
    if ($id -match '^[A-Za-z]:\\' -and $k -notlike 'def*' -and (Get-ChainState $id).State -eq 'absent') { Log "already gone: $id"; continue }
    Log "KEPT, listed before Y but gone, changed or not readable now: $id" 'Red'; $failed += "lost $id"; $changed++
  }
}

# ---------- 3. item by item: copy, compare, remove ----------
$saveFailed = 0
$removeAllowed = [bool]($Clean -and $Find.Strong.Count)
foreach ($t in $targets) {
  if ($agreed -and $agreed["$($t.Kind)|$($t.Id)"] -cne $t.Fact) { Log "KEPT, new or different from what was shown before Y: $($t.Id)" 'Red'; $failed += "changed $($t.Id)"; $changed++; continue }
  if ($t.Name -match '"') { Log "KEPT, the name holds a quotation mark: $($t.Id)" 'Red'; $failed += "manual $($t.Id)"; continue }
  if ($t.NoCopy) { Log "not copied on purpose (keys or readable chats): $($t.Id)" }
  elseif (-not (Save-Target $t)) { $failed += "save $($t.Id)"; $saveFailed++; continue }
  if (-not $removeAllowed) { continue }
  $now = $null
  try { $now = Get-CurrentFact $t } catch { Log "KEPT, could not be read again before removal: $($t.Id) : $($_.Exception.Message)" 'Red'; $failed += "manual $($t.Id)"; continue }
  if ($now -ceq '' -and $t.Fact -cne '') { Log "already gone: $($t.Id)"; continue }
  if ($now -cne $t.Fact) { Log "KEPT, it changed since it was listed: $($t.Id)" 'Red'; $failed += "changed $($t.Id)"; $changed++; continue }
  Remove-Target $t
}
$manifest | Export-Csv -LiteralPath (Join-Path $ev 'manifest.csv') -NoTypeInformation -Encoding UTF8
Log ("copies saved: {0}" -f $manifest.Count)

# folders that held only removed files. The nest folder itself belongs to OneDrive and stays.
$after = $Find
if ($removed.Count -or $pending.Count) {
  foreach ($d in @($targets | Where-Object { $_.Path -and $removed -contains $_.Path } | ForEach-Object { [IO.Path]::GetDirectoryName($_.Path) } | Select-Object -Unique)) {
    if ([IO.Path]::GetFileName($d) -ieq 'LineTraitor' -or $d -ieq "$Nest\plugins") { Remove-EmptyFolder $d }
  }
  # look again: a command that returns without error is not proof, and malware still in memory can write a file back
  $after = Get-Findings
  foreach ($t in $after.Targets) {
    if ($pending -contains $t.Id -or @($failed | Where-Object { $_.EndsWith($t.Id, [StringComparison]::OrdinalIgnoreCase) }).Count) { continue }
    Log "STILL THERE OR BACK AGAIN: $($t.Id)" 'Red'; $failed += "still $($t.Id)"
  }
}

# what is waiting for the reboot or already reported above is not "unrecognised"
$left = @($after.Left | Where-Object { $listed -notcontains $_.Path })
$lockedBefore = @($Find.Left | Where-Object { $_.Kind -eq 'locked' } | ForEach-Object { $_.Path })
foreach ($l in $left) { if ($lockedBefore -contains $l.Path) { $l.Kind = 'locked' } }   # the rest of its set may be gone by now
$afterAlert = @($after.Alert); $afterWeak = @($after.Weak)
if (-not @($left | Where-Object { $_.Kind -ne 'locked' -and $_.Path.StartsWith($Nest, [StringComparison]::OrdinalIgnoreCase) }).Count) {
  $afterAlert = @($afterAlert | Where-Object { $_ -ne 'nestname' }); $afterWeak = @($afterWeak | Where-Object { $_ -ne 'nestunknown' })
}

# ---------- 4. summary ----------
$cleaned = [bool]($removed.Count -or $pending.Count)
$skip = ''
if ($Clean -and -not $cleaned) {
  $skip = $(if ($saveFailed -and $saveFailed -eq $failed.Count) { 'backup' } elseif ($failed.Count -gt $changed) { 'failed' } else { 'changed' })
}
Log '----- SUMMARY -----' 'White'
if ($targets.Count) { Log ("FOUND: {0} item(s) this cleaner handles, removed {1}, waiting for reboot {2}, not removed {3}" -f $targets.Count, $removed.Count, $pending.Count, $failed.Count) 'Red' }
elseif ($Find.Unread.Count) { Log 'FOUND: no item this cleaner handles in the places that could be read. Some could NOT be read, so this is not a clean result.' 'Red' }
else { Log 'FOUND: no item this cleaner handles' 'White' }
if ($left.Count -or $afterAlert.Count -or $afterWeak.Count) { Log 'NOT HANDLED: see the LEFT ALONE lines above. The cleaner does not touch those; ask a person who knows computers.' 'Yellow' }
if ($after.Unread.Count) { Log ('CHECK INCOMPLETE, could not be read: ' + (($after.Unread | ForEach-Object { $_.Area }) -join ', ')) 'Red' }
Log 'NOT CHECKED HERE: this cleaner does not search the disk for known malware files. Run 0_check_only.cmd for that; a file it tags MATCH must be deleted by hand.' 'Yellow'
if (-not $Clean) { Log 'BACKUP ONLY mode: nothing on this PC was changed.' 'Yellow' }
else {
  if ($pending.Count) { Log ("{0} service(s) marked for deletion, Windows removes them at the next restart" -f $pending.Count) 'Yellow' }
  if ($failed.Count) { Log ('FAILED: ' + ($failed -join ' ; ')) 'Red' }
  if ($cleaned) { Log 'NEXT: keep the network unplugged, REBOOT now, then run the clean again. The second run must say FOUND: no item this cleaner handles.' 'White' }
  else { Log 'NOTHING WAS REMOVED on this run.' 'Yellow' }
}
Log ("evidence folder: " + $ev) 'White'
Write-ResultFile $ResultFile ([pscustomobject]@{ kind = 'clean'; cleaned = $cleaned; skip = $skip; failed = @($failed | Select-Object -Unique); pending = @($pending)
  strong = @($after.Strong); alert = @($afterAlert); weak = @($afterWeak); left = @($left); unread = @($after.Unread | ForEach-Object { $_.Area }); notes = @($after.Notes); evidenceDir = $ev })
