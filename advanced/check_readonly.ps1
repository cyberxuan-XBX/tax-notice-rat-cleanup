# Read-only triage for the "2027 tax notice" phishing RAT (Rainmeter sideload set).
# Changes nothing on the machine. Writes one report folder next to this script (or under -OutRoot).
# Run as Administrator:  powershell -NoProfile -ExecutionPolicy Bypass -File check_readonly.ps1
# The normal report only holds the result of each check and the items that matched (rules: common.ps1).
# -FullDisk   hash-search every fixed drive (slow). Default: user profiles, ProgramData, Temp, Program Files, drive roots.
# -Quick      skip the slow known-file (hash) search; all other checks still run. START.cmd uses this.
# -Forensic   ALSO write general lists for an investigator: DNS cache, processes with command lines, connections, tasks, services,
#             startup entries, accounts, event logs, certificates, firewall, file names in user folders. This is PRIVATE data.
# -Days       how far back the -Forensic lists look (default 30).
param([switch]$FullDisk, [int]$Days = 30, [switch]$Quick, [switch]$Forensic, [string]$OutRoot, [string]$ResultFile)
$env:PSModulePath = "$PSHOME\Modules"   # only Windows' own PowerShell modules, never one placed in a user folder

# A 32-bit PowerShell on 64-bit Windows is shown SysWOW64 and the 32-bit registry instead of the real ones and would
# miss things. No result file is written, so the front end treats this as "did not finish", never as "nothing found".
if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
  Write-Host 'NOT CHECKED, NOTHING CHANGED: this is a 32-bit PowerShell on 64-bit Windows and it cannot see the whole system. This is NOT a clean result. Open the tool folder in File Explorer and run the .cmd file there.' -ForegroundColor Red
  exit 2
}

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
$ErrorActionPreference = 'SilentlyContinue'
if (-not $OutRoot) { $OutRoot = $PSScriptRoot }
$stamp  = Get-Date -Format 'yyyyMMdd_HHmmss'
$outDir = Join-Path $OutRoot ("report_{0}_{1}" -f $env:COMPUTERNAME, $stamp)
New-Item -ItemType Directory -Path $outDir -Force -ErrorAction Stop | Out-Null
$report = Join-Path $outDir 'report.txt'
$since  = (Get-Date).AddDays(-$Days)
$unread = @()

function Sec($t) { "`r`n===== $t =====" | Out-File -LiteralPath $report -Append -Encoding UTF8 }
function Put($o) { $o | Out-String -Width 400 | Out-File -LiteralPath $report -Append -Encoding UTF8 }
# Anything that could not be read makes the whole check "incomplete", never "nothing found".
# What could not be read may hold names that have nothing to do with this malware: they are only written with -Forensic,
# otherwise just the area and how many there were.
function Add-Unread($area, $texts) {
  $texts = @($texts)
  $script:unread += $area
  if (-not $Forensic) { Put "COULD NOT READ (check is incomplete): $area, $($texts.Count) item(s). Names are only written with -Forensic." }
  else { Put ("COULD NOT READ (check is incomplete): $area : " + (@($texts | Select-Object -First 100) -join ' ; ')) }
}
# never says "not found" about a place that could not be read completely
function None($errs, $text = 'not found') { if (@($errs).Count) { Put 'nothing found in the part that could be read; the rest is listed under NOT READ' } else { Put $text } }
function Show-Hits($targets) { if (@($targets).Count) { foreach ($t in $targets) { Put $t.Detail } } }

# plain description of every indicator code (classes are in common.ps1)
$desc = @{
  nest        = 'nest folder holds files recognised as this malware'
  nestname    = 'nest folder holds a file with a name this malware uses, but its content is not recognised'
  nestunknown = 'nest folder holds something that is not recognised'
  nestlink    = 'a junction / symbolic link sits on the nest folder path (not followed, needs a person)'
  task        = 'malicious scheduled task found'
  tasklike    = 'a task name that resembles the malware task but is not identical'
  service     = 'malicious service registered'
  run         = 'malicious startup (Run) value'
  defexcl     = 'Defender exclusion that covers the nest folder'
  defaction   = 'a Defender default action is set to Allow (cause unknown)'
  svchost     = 'svchost with unexpected parent'
  dns         = 'C2 domain in DNS cache'
  hosts       = 'C2 domain in the hosts file (somebody may have added it to block it)'
  linetraitor = 'LINE abuse tool files present'
  decrypted   = 'decrypted LINE chat database present'
  linename    = 'a name the LINE abuse tool uses is present, but none of its content'
  linelink    = 'a junction / symbolic link sits on a LINE related path (not read, needs a person)'
  wfp         = 'firewall filters with names this malware uses'
  sample      = 'known malicious sample file on disk'
  rmexe       = 'a legitimate signed program that this malware borrows; on its own it does not mean infection'
  rmname      = 'a file called Rainmeter.bin (a name this malware uses), content not recognised'
  driver      = 'a tp_<number>.tmp file in the drivers folder or a tp_<number> service: a name this malware can use, but it may be something else'
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Sec 'ABOUT THIS REPORT'
Put ("Time={0} Admin={1} Quick={2} FullDisk={3} Forensic={4}" -f (Get-Date), $isAdmin, [bool]$Quick, [bool]$FullDisk, [bool]$Forensic)
if ($Forensic) {
  $m = 'FORENSIC MODE: this report holds PRIVATE information (accounts, visited host names, connections, program command lines, file names in user folders). Read it yourself before you give it to anyone.'
  Put $m; Write-Host $m -ForegroundColor Yellow
}
if (-not $isAdmin) { Add-Unread 'admin' 'not running as administrator' }

# ---------- 1. Specific indicators ----------
$Find = Get-Findings
$codes = @($Find.Codes)

Sec 'IOC 1: NEST FOLDER ProgramData\Microsoft OneDrive\setup'
# OneDrive creates this folder itself and keeps refcount.ini in it
if ($Find.Nest.Codes -contains 'nestlink') { Put ("A level of the nest folder path is a junction / symbolic link: " + $Find.Nest.Chain.At + " . It was not followed. A person has to look at it.") }
elseif ($Find.Nest.Chain.State -eq 'absent') { Put 'not present' }
elseif (-not $Find.Nest.Codes.Count -and -not $Find.Nest.Errors.Count) { Put "folder exists, nothing in it except OneDrive's own refcount.ini or empty folders, not an indicator" }
else {
  if ($Find.Nest.Targets.Count) { Put 'RECOGNISED AS THIS MALWARE:'; Show-Hits $Find.Nest.Targets }
  if ($Find.Nest.Left.Count) { Put 'NOT RECOGNISED OR NOT READABLE, the cleaner leaves these alone, a person should look:'; foreach ($l in $Find.Nest.Left) { Put $l.Path } }
  Put ($Find.Nest.Files | Select-Object FullName, Length, Attributes, CreationTime, LastWriteTime | Format-List)
}

Sec 'IOC 2: SCHEDULED TASK "Google  Chrome App Help Viewer" OR ANY TASK WHOSE PROGRAM IS IN THE NEST'
if ($Find.Tasks.Targets.Count) {
  foreach ($t in $Find.Tasks.Targets) {
    Put ('--- ' + $t.Name); Put ('file: ' + $t.Path); foreach ($a in $t.Actions) { Put $a }
    if ($Forensic) { Put ([IO.File]::ReadAllText($t.Path)) }   # the whole task file only on request
  }
}
elseif ($Find.Tasks.Found) { Put 'found, but it could not be read completely' }
else { None $Find.Tasks.Errors }
foreach ($t in $Find.Tasks.Alike) { Put ('HUMAN CHECK: ' + $desc.tasklike + ': ' + $t) }

Sec 'IOC 3: SERVICE WHOSE PROGRAM IS IN THE NEST (the service name alone is not enough)'
if ($Find.Services.Targets.Count) { Show-Hits $Find.Services.Targets } else { None $Find.Services.Errors }
if ($Find.Services.TsMgrElsewhere.Count) { Put 'HUMAN CHECK: a service named TSMgrSvc runs from outside the nest. It may be legitimate software. Not treated as an indicator.'; Put $Find.Services.TsMgrElsewhere }

Sec 'IOC 4: STARTUP (RUN) VALUE TSHost = Server\Dashboard\XOR.Server.Dashboard.exe, OR ANY WHOSE PROGRAM IS IN THE NEST'
if ($Find.Run.Targets.Count) { Show-Hits $Find.Run.Targets } else { None $Find.Run.Errors }
if ($Find.Mention.Count) { Put ('HUMAN CHECK: these mention the nest path, but the program they start is not confirmed to be inside it (path in arguments or working folder, or a short name that cannot be resolved). Not an indicator, not touched: ' + ($Find.Mention -join ' ; ')) }

foreach ($l in @($Find.Left | Where-Object { $_.Kind -eq 'manual' })) { Put ('HUMAN CHECK: names a program in the nest, but the path holds a link or cannot be checked. Not an indicator, not touched: ' + $l.Path) }

Sec 'IOC 5: LINE ABUSE TOOL (LineTraitor) AND DECRYPTED CHAT DATABASE (*.edb.decrypted), EVERY USER'
foreach ($l in $Find.Line.Links) { Put ('NEEDS MANUAL CHECK: link on the path, LINE items of this profile were not read: ' + $l) }
if ($Find.Line.Targets.Count) { Put ($Find.Line.Targets | Select-Object Kind, Path, @{n = 'Size'; e = { $_.Fact.Split('|')[0] } } | Format-List) } else { None $Find.Line.Errors 'no file recognised' }
if ($Find.Line.Left.Count) { Put 'SAME PLACES, NOT RECOGNISED, EMPTY OR NOT READABLE, left alone:'; foreach ($l in $Find.Line.Left) { Put $l.Path } }
if ($codes -contains 'linetraitor' -or $codes -contains 'decrypted') { Put 'WARNING: LINE chat history and keys may have been read. Sign out other devices from the phone, change the LINE password, warn contacts not to open files.' }

Sec 'IOC 6: DEFENDER SETTINGS THIS MALWARE IS KNOWN TO CHANGE'
if ($Find.Defender.Errors.Count) { Put 'not evaluated' }
else {
  Put $Find.Defender.Values
  Put 'Meaning: actions 0 = Windows default, 6 = Allow. MAPSReporting 0 = cloud reporting off. SubmitSamplesConsent 2 = never send samples. A user can choose these values too.'
  if ($Find.Defender.Targets.Count) { Put 'matches what this malware sets:'; Show-Hits $Find.Defender.Targets }
  if ($Find.Defender.Look.Count) { Put ('unusual, cause unknown, left alone: ' + ($Find.Defender.Look -join ' ; ')) }
}

Sec 'IOC 7: C2 DOMAINS IN DNS CACHE / HOSTS FILE'
foreach ($d in $C2Domains) { Put ("{0}: DNS cache {1}, hosts file {2}" -f $d, $(if ($Find.C2.DnsErrors.Count) { 'could not be read' } elseif ($Find.C2.Dns -contains $d) { 'YES' } else { 'no' }), $(if ($Find.C2.HostsErrors.Count) { 'could not be read' } elseif ($Find.C2.Hosts -contains $d) { 'YES' } else { 'no' })) }

Sec 'WARNING SIGN 1: svchost.exe WHOSE PARENT IS NOT services.exe'
$cols = $(if ($Forensic) { '*' } else { 'PID', 'ParentName', 'Path' })   # command lines only on request
if ($Find.Svchost.Odd.Count) { Put ($Find.Svchost.Odd | Select-Object -Property $cols | Format-List) } else { None $Find.Svchost.Errors 'none' }

Sec 'WARNING SIGN 2: drivers\tp_<number>.tmp OR SERVICE tp_<number>'
if ($Find.Drivers.Files.Count -or $Find.Drivers.Services.Count) { Put $desc.driver; Put $Find.Drivers.Files; foreach ($n in $Find.Drivers.Services) { Put ('service ' + $n) } } else { None $Find.Drivers.Errors 'none' }

if ($Find.Unread.Count) { Sec 'NOT READ'; foreach ($u in $Find.Unread) { Add-Unread $u.Area $u.Texts } }

if (-not $Quick) {   # on-screen interim verdict: every fast indicator above is done, only the slow file search remains
  if ($Find.Strong.Count) { Write-Host ('QUICK RESULT: INFECTED INDICATORS -> ' + (($Find.Strong | ForEach-Object { $desc[$_] }) -join ' ; ')) -ForegroundColor Red }
  elseif ($Find.Alert.Count) { Write-Host 'QUICK RESULT: warning signs, not proof of this malware' -ForegroundColor Yellow }
  elseif ($Find.Weak.Count) { Write-Host 'QUICK RESULT: something is unusual, not enough to say this malware is here' -ForegroundColor Yellow }
  elseif ($unread.Count) { Write-Host 'QUICK RESULT: check incomplete, some locations could not be read' -ForegroundColor Yellow }
  else { Write-Host 'QUICK RESULT: no specific indicator so far' -ForegroundColor Yellow }
  Write-Host 'Still scanning files. Depending on how many files there are, this takes a few minutes to half an hour. Do not close this window.'
}

# ---------- 2. Known files (size first, then SHA-256) ----------
# Places Windows keeps closed even to an administrator on a healthy PC. Only these exact folders: anything else that
# cannot be opened makes the check incomplete, and the nest and the folders above it always do.
$closed = @("$ProgData\Microsoft\Windows\CapabilityAccessManager", "$ProgData\Microsoft\Windows\SystemData",
            "$ProgData\Microsoft\Windows Defender", "$ProgData\Microsoft\Windows Defender Advanced Threat Protection",
            "$SysDrive\Program Files\WindowsApps", "$SysDrive\Program Files\Windows Defender Advanced Threat Protection",
            "$System32\config", "$System32\LogFiles", "$System32\WebThreatDefSvc", "$WinDir\ServiceProfiles", "$WinDir\CSC")
$closedRx = '(?i)^((' + (@($closed | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')|[A-Z]:\\System Volume Information)(\\|$)'
# Sorts the errors of a file listing: Skipped (links, closed by Windows) and Unread (everything else).
function Split-ScanErrors($errs) {
  $skipped = @(); $bad = @()
  foreach ($e in $errs) {
    $p = "$($e.TargetObject)"; if (-not $p) { $p = "$($e.CategoryInfo.TargetName)" }
    $onNest = $p -and (($Nest + '\').StartsWith($p.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase) -or $p.StartsWith($Nest, [StringComparison]::OrdinalIgnoreCase))
    if (-not $onNest) {
      $isLink = $false; try { $isLink = [bool]([IO.File]::GetAttributes($p) -band [IO.FileAttributes]::ReparsePoint) } catch {}
      if ($isLink -or $p -match $closedRx) { $skipped += $p; continue }
      # a temporary item that disappeared while being listed is not something left unread (long paths are)
      if (($e.Exception -is [System.IO.DirectoryNotFoundException] -or $e.Exception -is [System.IO.FileNotFoundException] -or $e.Exception -is [System.Management.Automation.ItemNotFoundException]) -and
          $p.Length -lt 248 -and (Get-ChainState $p).State -eq 'absent') { continue }
    }
    $bad += $(if ($p) { $p } else { "$($e.Exception.Message)" })
  }
  return [pscustomobject]@{ Skipped = @($skipped | Sort-Object -Unique); Unread = @($bad | Sort-Object -Unique) }
}
$fixed = @()
if (-not $Quick -or $Forensic) {
  try { $fixed = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction Stop | ForEach-Object { $_.DeviceID + '\' }) } catch {}
}
$hits = @()
if (-not $Quick) {
  Sec 'KNOWN FILES ON DISK (SHA-256). A line tagged MATCH is a malicious file; the cleaner does not remove it, delete it by hand.'
  $noScan = @()
  if (-not $fixed.Count) { $noScan += 'the list of fixed drives' }
  if ($FullDisk) { $roots = $fixed }
  else {
    $roots = @("$SysDrive\Users", $ProgData, "$WinDir\Temp", "$SysDrive\Program Files")
    if ([Environment]::Is64BitOperatingSystem) { $roots += "$SysDrive\Program Files (x86)" }
  }
  $cands = @(); $scanErr = @()
  foreach ($r in $roots) {
    if ((Get-ChainState $r).State -ne 'ok') { $noScan += "$r (missing, a link, or closed)"; continue }
    $cands += Get-ChildItem -LiteralPath $r -Recurse -Force -File -ErrorAction SilentlyContinue -ErrorVariable +scanErr |
              Where-Object { $KnownSizes -contains $_.Length -or $_.Name -ieq 'Rainmeter.bin' -or $_.Name -ieq 'Rainmeter.dll' }
  }
  if (-not $FullDisk) {
    foreach ($d in $fixed) {   # drive roots, two levels deep
      $cands += Get-ChildItem -LiteralPath $d -Force -File -ErrorAction SilentlyContinue -ErrorVariable +scanErr | Where-Object { $KnownSizes -contains $_.Length }
      Get-ChildItem -LiteralPath $d -Force -Directory -ErrorAction SilentlyContinue -ErrorVariable +scanErr |
        Where-Object { $_.Name -notin 'Windows', 'Users', 'Program Files', 'Program Files (x86)', 'ProgramData' } |
        ForEach-Object { $cands += Get-ChildItem -LiteralPath $_.FullName -Force -File -ErrorAction SilentlyContinue -ErrorVariable +scanErr | Where-Object { $KnownSizes -contains $_.Length -or $_.Name -ieq 'Rainmeter.bin' } }
    }
  }
  foreach ($f in ($cands | Sort-Object FullName -Unique)) {
    $h = ''
    try { $h = (Get-FileFact $f.FullName).Split('|')[1] } catch [System.IO.FileNotFoundException] { if ($f.FullName.Length -lt 248) { continue }; $noScan += $f.FullName } catch { $noScan += $f.FullName }
    $k = $(if ($h) { $KnownFiles[$h] })
    $inNest = $f.FullName.StartsWith($Nest + '\', [StringComparison]::OrdinalIgnoreCase)
    $tag = ''
    if ($k -and $k.Class -eq 'malware') { $tag = 'MATCH: ' + $k.Name; $codes += 'sample' }
    elseif ($h -eq $SkinInstaller) { $tag = 'BORROWED: ' + $desc.rmexe; if (-not $inNest) { $codes += 'rmexe' } }
    elseif ($f.Name -ieq 'Rainmeter.bin') { $tag = 'SUSPECT: ' + $desc.rmname; if (-not $inNest) { $codes += 'rmname' } }
    elseif ($f.Name -ieq 'Rainmeter.dll') { $tag = 'check: Rainmeter.dll (normal if you installed Rainmeter yourself, otherwise ask a person)' }
    if ($tag) { $hits += [pscustomobject]@{ Tag = $tag; Path = $f.FullName; Size = $f.Length; Created = $f.CreationTime; Modified = $f.LastWriteTime; SHA256 = $h } }
  }
  $s = Split-ScanErrors $scanErr
  if ($s.Skipped.Count) {
    Put "Skipped: $($s.Skipped.Count) place(s) that are links or that Windows itself keeps closed. This does not mark the check incomplete."
    if ($Forensic) { Put $s.Skipped }
  }
  $noScan = @(@($noScan) + @($s.Unread) | Where-Object { $_ } | Select-Object -Unique)
  if ($hits.Count) { Put ($hits | Format-List) } else { None $noScan 'no hash or name match in the places searched' }
  if ($noScan.Count) { Add-Unread 'files' $noScan }
} else {
  Sec 'KNOWN FILES ON DISK (SHA-256)'
  Put 'Not run (-Quick). Run check_readonly.ps1 without -Quick for this.'
}

# ---------- 3. General lists for an investigator, only with -Forensic ----------
if ($Forensic) {
  # Runs one listing. Errors other than "no such events", links and places closed by Windows make the check incomplete.
  function List($title, [scriptblock]$body) {
    Sec $title
    $Error.Clear()
    try { Put (& $body) } catch { }
    $errs = @($Error | Where-Object { $_ -is [Management.Automation.ErrorRecord] -and "$($_.FullyQualifiedErrorId)" -notlike 'NoMatchingEventsFound*' -and
      "$($_.InvocationInfo.ScriptName)" -notlike '*\common.ps1' })   # path checks in common.ps1 handle their own errors
    $s = Split-ScanErrors $errs
    if ($s.Unread.Count) { Add-Unread "forensic list ($title)" $s.Unread }
  }
  $userDirs = @((Get-ProfileDirs).Dirs)
  List 'WFP FILTERS NAMED BlockAll* / BlockAddr_*' {
    $wfp = "$outDir\wfp_filters.xml"
    & "$System32\netsh.exe" wfp show filters file="$wfp" | Out-Null
    if ($LASTEXITCODE -ne 0 -or -not [IO.File]::Exists($wfp)) { throw "firewall filter export failed (netsh exit code $LASTEXITCODE)" }
    $w = @(Select-String -LiteralPath $wfp -Pattern 'BlockAllTrafficSession|BlockAll(In|Out)boundIPv|BlockAddr_(In|Out)' -ErrorAction Stop)
    if ($w.Count) { $script:codes += 'wfp'; $w | Select-Object -First 40 LineNumber, Line | Format-List } else { 'none' }
  }
  List "FILES IN Windows\Temp (last $Days days)" { Get-ChildItem -LiteralPath "$WinDir\Temp" -Force -File | Where-Object { $_.CreationTime -gt $since } | Sort-Object CreationTime | Select-Object CreationTime, Length, Name | Format-Table -AutoSize }
  List "DISC IMAGES IN USER PROFILES (last $Days days)" {
    Get-ChildItem -LiteralPath "$SysDrive\Users" -Recurse -Force -File |
      Where-Object { ('.img', '.iso', '.vhd', '.vhdx') -contains $_.Extension.ToLowerInvariant() -and ($_.LastWriteTime -gt $since -or $_.CreationTime -gt $since) } |
      Select-Object FullName, Length, CreationTime, LastWriteTime | Format-List
  }
  List 'MOUNTED VIRTUAL DISCS (drive type CD-ROM)' { Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=5' | Select-Object DeviceID, VolumeName, Size | Format-Table -AutoSize }
  List 'PROCESSES RUNNING FROM USER-WRITABLE PLACES' {
    Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -match '\\Users\\|\\ProgramData\\|\\Temp\\|^[D-Z]:\\' } |
      Select-Object ProcessId, ParentProcessId, Name, ExecutablePath, CreationDate, CommandLine | Format-List
  }
  List 'PROCESSES THAT LOADED Rainmeter.dll' {
    $closedProcs = 0
    foreach ($p in Get-Process) {
      try { $m = $p.Modules | Where-Object { $_.ModuleName -ieq 'Rainmeter.dll' }; if ($m) { "PID {0} {1} -> {2}" -f $p.Id, $p.Path, ($m.FileName -join '; ') } } catch { $closedProcs++ }
    }
    "$closedProcs process(es) could not be looked into (normal for protected Windows processes)"
    $Error.Clear()
  }
  List 'TCP CONNECTIONS TO PUBLIC ADDRESSES' {
    Get-NetTCPConnection -State Established | Where-Object { $_.RemoteAddress -notmatch '^(10\.|127\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|169\.254\.|::1|fe80)' } |
      ForEach-Object { $pr = Get-CimInstance Win32_Process -Filter ("ProcessId={0}" -f $_.OwningProcess)
        [pscustomobject]@{ Remote = ("{0}:{1}" -f $_.RemoteAddress, $_.RemotePort); LocalPort = $_.LocalPort; PID = $_.OwningProcess; Name = $pr.Name; Path = $pr.ExecutablePath } } |
      Sort-Object Name | Format-Table -AutoSize
  }
  List 'DNS CLIENT CACHE' { Get-DnsClientCache | Select-Object Entry, Data -Unique | Format-Table -AutoSize }
  List 'SERVICES WHOSE BINARY IS OUTSIDE \Windows\ OR WHOSE ServiceDll IS' {
    Get-CimInstance Win32_Service | Where-Object { $_.PathName -and $_.PathName -notmatch '(?i)\\Windows\\' } | Select-Object Name, DisplayName, State, StartMode, StartName, PathName | Format-List
    $top = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Services')
    foreach ($n in $top.GetSubKeyNames()) {
      $k = $top.OpenSubKey("$n\Parameters"); if (-not $k) { continue }
      $dll = "$($k.GetValue('ServiceDll'))"; $k.Close()
      if ($dll -and $dll -notmatch '(?i)\\Windows\\') { "ServiceDll outside Windows: {0} -> {1}" -f $n, $dll }
    }
  }
  List "SERVICE INSTALLS (System log 7045, last $Days days)" { Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 7045; StartTime = $since } | Select-Object TimeCreated, @{n = 'Detail'; e = { ($_.Properties | ForEach-Object { $_.Value }) -join ' | ' } } | Format-List }
  List 'SCHEDULED TASKS OUTSIDE \Microsoft\' {
    Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft\*' } | ForEach-Object {
      [pscustomobject]@{ Task = ($_.TaskPath + $_.TaskName); State = $_.State; RunAs = $_.Principal.UserId; Action = (($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' ; ') } } | Format-List
  }
  List "TASK FILES CREATED OR CHANGED (last $Days days)" { Get-ChildItem -LiteralPath $TaskRoot -Recurse -Force -File | Where-Object { $_.LastWriteTime -gt $since -or $_.CreationTime -gt $since } | Select-Object FullName, CreationTime, LastWriteTime | Format-Table -AutoSize }
  List 'RUN KEYS (machine and every loaded user hive)' {
    foreach ($t in Get-RunKeyList) { $k = $t.Hive.OpenSubKey($t.Sub); if (-not $k) { continue }; "--- $($k.Name)"; foreach ($n in $k.GetValueNames()) { "  $n = $($k.GetValue($n))" }; $k.Close() }
  }
  List 'WINLOGON SHELL / USERINIT (should be explorer.exe and userinit.exe only)' { Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' | Select-Object Shell, Userinit | Format-List }
  List 'STARTUP FOLDERS' {
    foreach ($s in @("$ProgData\Microsoft\Windows\Start Menu\Programs\Startup") + @($userDirs | ForEach-Object { "$_\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup" })) {
      if ((Get-ChainState $s).State -eq 'absent') { continue }
      "--- $s"; Get-ChildItem -LiteralPath $s -Force | Select-Object Name, Length, CreationTime, LastWriteTime | Format-Table -AutoSize
    }
  }
  List 'LOCAL USERS' { Get-LocalUser | Select-Object Name, Enabled, LastLogon, PasswordLastSet, Description | Format-Table -AutoSize }
  List 'LOCAL ADMINISTRATORS (by SID S-1-5-32-544)' { Get-LocalGroupMember -SID 'S-1-5-32-544' | Select-Object Name, ObjectClass, PrincipalSource | Format-Table -AutoSize }
  List 'REMOTE DESKTOP USERS (S-1-5-32-555) AND RDP SWITCH (0 = RDP enabled)' {
    Get-LocalGroupMember -SID 'S-1-5-32-555' | Select-Object Name | Format-Table -AutoSize
    Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' | Select-Object fDenyTSConnections | Format-List
  }
  List "ACCOUNT CREATED / ADDED TO GROUP (Security 4720, 4732, last $Days days)" { Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4720, 4732; StartTime = $since } | Select-Object TimeCreated, Id, @{n = 'Msg'; e = { ($_.Message -split "`n")[0..12] -join ' ' } } | Format-List }
  List "EVENT LOG CLEARED (Security 1102, System 104, last $Days days)" {
    Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 1102; StartTime = $since } | Select-Object TimeCreated, Id, Message | Format-List
    Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 104; StartTime = $since } | Select-Object TimeCreated, Id, Message | Format-List
    "Oldest record now in Security log: " + (Get-WinEvent -LogName Security -MaxEvents 1 -Oldest).TimeCreated
    "Oldest record now in System log:   " + (Get-WinEvent -LogName System -MaxEvents 1 -Oldest).TimeCreated
  }
  List 'ROOT CERTIFICATES ISSUED IN THE LAST 2 YEARS (machine and current user)' { Get-ChildItem Cert:\LocalMachine\Root, Cert:\CurrentUser\Root | Where-Object { $_.NotBefore -gt (Get-Date).AddYears(-2) } | Select-Object PSParentPath, Subject, Issuer, NotBefore, Thumbprint | Format-List }
  List 'DEFENDER STATUS, ALL EXCLUSIONS, DETECTIONS' {
    Get-MpComputerStatus | Select-Object AMServiceEnabled, RealTimeProtectionEnabled, AntivirusSignatureLastUpdated, IsTamperProtected | Format-List
    Get-MpPreference | Select-Object ExclusionPath, ExclusionProcess, ExclusionExtension, DisableRealtimeMonitoring | Format-List
    Get-MpThreatDetection | Select-Object InitialDetectionTime, ProcessName, Resources | Format-List
  }
  List "FIREWALL RULES CHANGED (last $Days days, log 2004/2005/2006)" {
    Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Windows Firewall With Advanced Security/Firewall'; Id = 2004, 2005, 2006; StartTime = $since } |
      Select-Object TimeCreated, Id, @{n = 'Msg'; e = { ($_.Message -split "`n")[0..6] -join ' ' } } | Format-List
  }
  List 'LINE / TELEGRAM DATA FOLDERS PER USER (last write times)' {
    foreach ($u in $userDirs) { foreach ($rel in 'AppData\Local\LINE', 'AppData\Local\LINE\Data', 'AppData\Roaming\Telegram Desktop', 'AppData\Roaming\Telegram Desktop\tdata') {
      if ((Get-ChainState "$u\$rel").State -eq 'absent') { continue }
      $i = Get-Item -LiteralPath "$u\$rel" -Force; "{0}  created {1}  modified {2}" -f $i.FullName, $i.CreationTime, $i.LastWriteTime
    } }
  }
  List "PROGRAM FILES CREATED IN ProgramData / AppData / Public (last $Days days, exe dll bin dat sys)" {
    foreach ($d in @($ProgData, "$SysDrive\Users\Public", "$WinDir\Temp") + @($userDirs | ForEach-Object { "$_\AppData\Roaming"; "$_\AppData\Local"; "$_\AppData\Local\Temp" })) {
      if ((Get-ChainState $d).State -eq 'absent') { continue }
      # filtered on Extension: Windows PowerShell ignores -Include together with -LiteralPath and would list every file name
      Get-ChildItem -LiteralPath $d -Force -Recurse -Depth 2 -File |
        Where-Object { ('.exe', '.dll', '.bin', '.dat', '.sys') -contains $_.Extension.ToLowerInvariant() -and $_.CreationTime -gt $since } |
        ForEach-Object { "{0}  {1}  {2}" -f $_.CreationTime.ToString('yyyy-MM-dd HH:mm'), $_.Length, $_.FullName }
    }
  }
}

# ---------- 4. Verdict ----------
$codes = @($codes | Where-Object { $_ } | Select-Object -Unique)
$unread = @($unread | Select-Object -Unique)
$strong = @(Select-Codes $codes $StrongCodes); $alert = @(Select-Codes $codes $AlertCodes); $weak = @(Select-Codes $codes $WeakCodes)
function Verdict($text, $color) { Put $text; Write-Host $text -ForegroundColor $color }
Sec 'VERDICT'
Write-Host ("Report written to " + $outDir)
if ($Quick) { Write-Host 'Quick check: the search for known files (hashes) was skipped.' }
if ($strong.Count) { Verdict ('RESULT: INFECTED INDICATORS -> ' + (($strong | ForEach-Object { $desc[$_] }) -join ' ; ')) 'Red' }
if ($alert.Count) { Verdict ('RESULT: WARNING SIGNS, not proof of this malware, never removed by the tools, a person should look -> ' + (($alert | ForEach-Object { $desc[$_] }) -join ' ; ')) 'Yellow' }
if ($weak.Count) { Verdict ('RESULT: unusual, but not enough to say this malware is here -> ' + (($weak | ForEach-Object { $desc[$_] }) -join ' ; ')) 'Yellow' }
if ($unread.Count) { Verdict ('CHECK INCOMPLETE: some locations could not be read (' + ($unread -join ', ') + '). This is not a clean result.') 'Red' }
elseif (-not $codes.Count) { Verdict 'RESULT: no specific indicator found (this alone does not prove the machine is clean).' 'Yellow' }
if ($codes -contains 'sample') { Verdict 'Files tagged MATCH are NOT removed by the cleaner. Delete them by hand (paths are in report.txt).' 'Red' }
if ($codes -contains 'linetraitor' -or $codes -contains 'decrypted') { Verdict 'LINE chat history and keys may have been read. Sign out other LINE devices from the phone and change the password.' 'Red' }
Put ("Finished " + (Get-Date))
Write-ResultFile $ResultFile ([pscustomobject]@{ kind = 'check'; found = @($codes); strong = @($strong); alert = @($alert); weak = @($weak); unread = @($unread); notes = @($Find.Notes)
  targets = @($Find.Targets | Select-Object Kind, Id, Fact, Detail); left = @($Find.Left); reportFile = $report })
