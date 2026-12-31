# Detection rules shared by check_readonly.ps1 and backup_and_clean.ps1. Dot-sourced; changes nothing by itself.
# Get-Findings (at the end) decides everything. What the user is shown and what the cleaner may touch come from the same list:
#   Targets  single items that were recognised one by one. Only these can ever be removed.
#   Left     things in the same places that were NOT recognised. They are listed and never touched.
#   Unread   places that could not be read. Any entry makes the whole check "incomplete", never "nothing found".

# A 32-bit PowerShell on 64-bit Windows is shown SysWOW64 and the 32-bit registry instead of the real ones and would
# miss things. No result file is written, so the front end treats this as "did not finish", never as "nothing found".
if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
  Write-Host 'NOT CHECKED, NOTHING CHANGED: this is a 32-bit PowerShell on 64-bit Windows and it cannot see the whole system. This is NOT a clean result. Open the tool folder in File Explorer and run the .cmd file there.' -ForegroundColor Red
  exit 2
}

# asked from Windows itself, not taken from environment variables that a user account can redefine
$System32 = [Environment]::SystemDirectory          # outside programs are only ever started by full path from here
$WinDir   = [IO.Path]::GetDirectoryName($System32)
$SysDrive = $System32.Substring(0, 2)
$ProgData = [Environment]::GetFolderPath('CommonApplicationData')

$Nest       = "$ProgData\Microsoft OneDrive\setup"
$NestKeep   = "$Nest\refcount.ini"   # OneDrive creates this folder and file itself
$C2Domains  = @('gfhfbvjyewsd.cn', 'pakihjaknmcbag.cn')
$TaskRoot   = "$System32\Tasks"
$TaskName   = 'Google  Chrome App Help Viewer'               # two spaces
$TaskNameRx = '(?i)^Google\s+Chrome App Help Viewer$'        # same name, other spacing: shown to a person only
$PrograRx   = '(?i)[A-Z]:\\PROGRA~\d+\\Microsoft OneDrive\\setup(?=\\|"|<|\s|$)'   # short form: must be resolved

# Indicator classes. The cleaner changes something only when at least one STRONG indicator is present, and then only Targets.
# Alert: a person should look, never enough to change anything. Weak: unusual, not enough to say it is this malware.
$StrongCodes = 'nest', 'task', 'service', 'run', 'linetraitor', 'decrypted', 'sample'
$AlertCodes  = 'svchost', 'driver', 'nestname'
$WeakCodes   = 'nestunknown', 'nestlink', 'linelink', 'linename', 'tasklike', 'defexcl', 'defaction', 'rmexe', 'rmname', 'dns', 'hosts', 'wfp'
function Select-Codes($codes, $class) { return @($codes | Where-Object { $class -contains $_ } | Select-Object -Unique) }

# Known files: SHA-256 -> size and class. malware: malicious by itself. borrowed: a legitimate signed program the malware
# brings along; it only counts inside the nest folder, where it does not belong.
$KnownFiles = @{
  '5DA6F42C708DEBEBED3F5433E7E2DB2D07347FE71AADB8A6428F6E576F6EBBBF' = @{ Size = 640639;  Class = 'malware';  Name = 'lure zip' }
  'A06199FDAA17864E8C50963A06BB717D1352572D34AFB8FBE1A770951D9124C9' = @{ Size = 2686976; Class = 'malware';  Name = 'lure img' }
  '374DA6D43D643ED399E9CDEA27F8C70B861F4E661DE64D37B751B0B305322A7B' = @{ Size = 446976;  Class = 'malware';  Name = 'malicious Rainmeter.dll' }
  'B94BCF76B2CEF845E0DDB6583C75173AF74BC5FB965F5AB5061C1457B45F3C02' = @{ Size = 561836;  Class = 'malware';  Name = 'malicious Rainmeter.bin' }
  '272A83090EC5469A39AC73DC0CBE205DFC2D1C09571F2F1469BE76E64E2D48E7' = @{ Size = 547328;  Class = 'malware';  Name = 'malicious Rainmeter.dll (version 2)' }
  'B230897710ADBE2DCB939324F217484CA2B844E02F1B530BA47B66D23C56C73D' = @{ Size = 561755;  Class = 'malware';  Name = 'malicious Rainmeter.bin.bak (version 2)' }
  '34EE1517748F547E977D6FCE9DFEE5C50CF319D81A5E1035E67523E713E9C3EE' = @{ Size = 91648;   Class = 'malware';  Name = 'malicious NvSmartMax64.dll' }
  '945A089D7E91F183EDC502654C31218F52A292247698BA24247FC35BBDEF82DB' = @{ Size = 559684;  Class = 'malware';  Name = 'malicious NvSmartMax64.bin' }
  '2F05F62E970CC03A5EFB97BAA7FE235724C741A1A2B692F5E0A3C09E206A82AD' = @{ Size = 476464;  Class = 'borrowed'; Name = 'Rainmeter SkinInstaller' }
  '5979E938EC2084CA35B5120A8712DD20578D80A3726FAD04137414EA4379D9CF' = @{ Size = 314368;  Class = 'borrowed'; Name = 'TSMgrSvc.exe' }
  '935451EFDED98CB8E92852B87BB9A6CA240053BEC8BCB2CD847636A5F45D3D17' = @{ Size = 59536;   Class = 'borrowed'; Name = 'NSecRpter.exe' }
}
$SkinInstaller = '2F05F62E970CC03A5EFB97BAA7FE235724C741A1A2B692F5E0A3C09E206A82AD'
$KnownSizes = @($KnownFiles.Values | ForEach-Object { $_.Size })

function Expand-Norm($s) { return ([Environment]::ExpandEnvironmentVariables("$s") -replace '/', '\') }
function Test-LinkItem($item) { return [bool]($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) }

# Looks at every level from the drive root down to the target. A junction or symbolic link anywhere means the
# path does not lead where its text says, so nothing below it may be read or removed.
# State: ok, absent (does not exist: normal), link, error (exists or not, it cannot be read).
function Get-ChainState([string]$path) {
  $r = [pscustomobject]@{ State = 'ok'; At = $path }
  $cur = $path
  try {
    $top = [IO.Path]::GetPathRoot($path)
    $cur = $top
    foreach ($part in ($path.Substring($top.Length) -split '\\' | Where-Object { $_ })) {
      $cur = [IO.Path]::Combine($cur, $part)
      if ([IO.File]::GetAttributes($cur) -band [IO.FileAttributes]::ReparsePoint) { $r.State = 'link'; $r.At = $cur; return $r }
    }
  }
  catch [System.IO.FileNotFoundException] { $r.State = 'absent'; $r.At = $cur }
  catch [System.IO.DirectoryNotFoundException] { $r.State = 'absent'; $r.At = $cur }
  catch { $r.State = 'error'; $r.At = $cur }
  return $r
}

# "size|SHA-256" of a file. Opened so that other programs can keep using it; throws when it cannot be read.
function Get-FileFact([string]$path) {
  $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
  try {
    $sha = New-Object System.Security.Cryptography.SHA256CryptoServiceProvider
    $hash = [BitConverter]::ToString($sha.ComputeHash($fs)) -replace '-', ''
    return "$($fs.Length)|$hash"
  } finally { $fs.Dispose() }
}

# 8.3 short names are replaced by the long name the file system reports for them. They are never guessed:
# PROGRA~1 is normally Program Files, not ProgramData. A part that cannot be looked up stays as written, so it
# never matches the nest. Only the drive that holds the nest is looked at.
function Resolve-ShortNames([string]$path) {
  if ($path -notmatch '~\d' -or -not $path.StartsWith($Nest.Substring(0, 3), [StringComparison]::OrdinalIgnoreCase)) { return $path }
  try {
    $cur = $path.Substring(0, 3)
    foreach ($part in ($path.Substring(3) -split '\\' | Where-Object { $_ })) {
      $long = $part
      if ($part -match '~\d' -and $part -notmatch '[*?<>"|]') {
        try { $m = @([IO.Directory]::GetFileSystemEntries($cur, $part)); if ($m.Count -eq 1) { $long = [IO.Path]::GetFileName($m[0]) } } catch {}
      }
      $cur = [IO.Path]::Combine($cur, $long)
    }
    return $cur
  } catch { return $path }
}

# The program a command line starts, as written: quotes, arguments and the \??\ or \\?\ prefix removed.
function Get-ExeRaw([string]$command) {
  $s = (Expand-Norm $command).Trim()
  if ($s.StartsWith('"')) {
    $end = $s.IndexOf('"', 1)
    if ($end -gt 0) { $s = $s.Substring(1, $end - 1) } else { $s = $s.Substring(1) }
  }
  elseif ($s -match '(?i)^(.*?\.(exe|com|scr|bat|cmd|pif))(\s|,|$)') { $s = $Matches[1] }
  return ($s -replace '^\\(\?\?|\\\?)\\', '')
}
# The same, normalised.
function Get-ExePath([string]$command) {
  $s = Get-ExeRaw $command
  # resolve ".." and short names ; network paths are left alone so that nothing is contacted
  if ($s -match '^[A-Za-z]:\\') { try { $s = [IO.Path]::GetFullPath($s) } catch {}; $s = Resolve-ShortNames $s }
  return $s
}
# Anchored: the program itself must sit inside the nest. A nest path that only appears in the arguments does not count.
# A part ending in a dot or a space ("setup.") is another folder when a path is taken literally, and normalising would
# hide the difference. Such a path is never a hit; it is only pointed out. "." and ".." themselves are not meant.
function Test-InNest($command) {
  if ((Get-ExeRaw "$command") -match '(^|\\)(?!\.{1,2}(\\|$))[^\\]*[. ](\\|$)') { return $false }
  return (Get-ExePath "$command").StartsWith($Nest + '\', [StringComparison]::OrdinalIgnoreCase)
}
# A junction or symbolic link on the way makes such a path lead somewhere else. '' = the text can be believed (also when
# the program is simply gone); 'link' or 'error' = it cannot, and then nothing is recognised by that path.
function Get-NestDoubt($command) {
  if (-not (Test-InNest $command)) { return '' }
  $s = (Get-ChainState (Get-ExePath "$command")).State
  return $(if ($s -eq 'link' -or $s -eq 'error') { $s } else { '' })
}
function New-Doubt($state, $what, $command) { return [pscustomobject]@{ State = $state; Text = "$what -> $(Get-ExePath "$command")" } }
# For the "a person should look" note only: never a reason to remove anything.
function Test-NestMentioned($text) {
  $s = (Expand-Norm $text) -replace '(?<=[^\\.])[. ]+(?=\\)', ''   # "setup.\" is worth a look too (note only)
  if ($s -match ([regex]::Escape($Nest) + '(?=\\|"|<|\s|$)')) { return $true }
  foreach ($m in [regex]::Matches($s, $PrograRx)) {
    $real = Resolve-ShortNames $m.Value
    if ($real -ieq $Nest -or $real -match '~\d') { return $true }   # really the nest, or nobody can tell
  }
  return $false
}

# TSHost must start exactly the known program: quoted (closing quote right after .exe) or not quoted at all.
function Test-BadRunValue($name, $data) {
  if (Test-InNest $data) { return $true }
  $exe = 'Server\\Dashboard\\XOR\.Server\.Dashboard\.exe'
  return ($name -ieq 'TSHost' -and "$data".Trim() -match ('(?i)^("' + $exe + '"|' + $exe + ')(\s|$)'))
}

# One item that was recognised. Kind + Id name it, Fact is its content at this moment (compared again before removal).
function New-Target($kind, $id, $fact, $detail, $path, $root, $noCopy) {
  return [pscustomobject]@{ Kind = $kind; Id = "$id"; Fact = "$fact"; Detail = "$detail"; Path = $path; Root = $root; NoCopy = [bool]$noCopy; Key = ''; Name = '' }
}
# Kind locked: recognised by its name or place, but it cannot be read right now, so it cannot be compared or copied
function New-Left($kind, $path) { return [pscustomobject]@{ Kind = $kind; Path = "$path" } }

# The startup (Run) locations that are looked at. User hives that are not loaded are not covered.
function Get-RunKeyList {
  $list = @()
  foreach ($sub in 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce',
                   'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run') {
    $list += [pscustomobject]@{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = $sub }
  }
  foreach ($sid in [Microsoft.Win32.Registry]::Users.GetSubKeyNames()) {
    if ($sid -match '_Classes$') { continue }
    foreach ($leaf in 'Run', 'RunOnce') { $list += [pscustomobject]@{ Hive = [Microsoft.Win32.Registry]::Users; Sub = "$sid\SOFTWARE\Microsoft\Windows\CurrentVersion\$leaf" } }
  }
  return $list
}

# Run values that are indicators. A key that does not exist is normal; a key that cannot be read is an error.
function Get-RunHits {
  $targets = @(); $mention = @(); $errors = @(); $keys = @(); $unsure = @()
  try { $keys = @(Get-RunKeyList) } catch { $errors += "list of startup keys: $($_.Exception.Message)" }
  foreach ($t in $keys) {
    try {
      $key = $t.Hive.OpenSubKey($t.Sub)
      if (-not $key) { continue }
      foreach ($n in $key.GetValueNames()) {
        $d = "$($key.GetValue($n, $null, 'DoNotExpandEnvironmentNames'))"
        if (Test-BadRunValue $n $d) {
          $doubt = Get-NestDoubt $d
          if ($doubt) { $unsure += New-Doubt $doubt "startup value $($key.Name) [$n]" $d; continue }
          $x = New-Target 'run' "$($key.Name) [$n]" "$($key.GetValueKind($n))|$d" "$($key.Name) [$n] = $d"
          $x.Key = $key.Name; $x.Name = $n; $targets += $x
        }
        elseif (Test-NestMentioned $d) { $mention += "$($key.Name) [$n]" }
      }
      $key.Close()
    } catch { $errors += "$($t.Hive.Name)\$($t.Sub): $($_.Exception.Message)" }
  }
  return [pscustomobject]@{ Targets = @($targets); Mention = @($mention); Errors = @($errors); Doubts = @($unsure) }
}

# Services whose program is inside the nest (the service name alone is never enough).
function Get-ServiceHits {
  $targets = @(); $tsmgr = @(); $mention = @(); $errors = @(); $unsure = @()
  try {
    $top = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Services')
    foreach ($n in $top.GetSubKeyNames()) {
      try {
        $k = $top.OpenSubKey($n)
        if (-not $k) { continue }
        $img = "$($k.GetValue('ImagePath', $null, 'DoNotExpandEnvironmentNames'))"
        $k.Close()
        if (Test-InNest $img) {
          $doubt = Get-NestDoubt $img
          if ($doubt) { $unsure += New-Doubt $doubt "service $n" $img }
          else { $x = New-Target 'service' $n $img "$n = $img"; $x.Name = $n; $targets += $x }
        }
        else {
          if ($n -ieq 'TSMgrSvc') { $tsmgr += "$n = $img" }
          if (Test-NestMentioned $img) { $mention += "service $n" }
        }
      } catch { $errors += "service key $n" }
    }
  } catch { $errors += "service list: $($_.Exception.Message)" }
  return [pscustomobject]@{ Targets = @($targets); TsMgrElsewhere = @($tsmgr); Mention = @($mention); Errors = @($errors); Doubts = @($unsure) }
}

# Scheduled tasks. Hit: exact task name, or the program an action starts is inside the nest.
function Get-TaskHits {
  $targets = @(); $alike = @(); $mention = @(); $errors = @(); $bad = 0; $unsure = @()
  $listErr = $null
  $files = @(Get-ChildItem -LiteralPath $TaskRoot -Recurse -Force -File -ErrorAction SilentlyContinue -ErrorVariable listErr)
  foreach ($e in $listErr) { $errors += "$($e.Exception.Message)" }
  foreach ($f in $files) {
    $raw = $null; $wasRead = $false
    try { $raw = [IO.File]::ReadAllText($f.FullName); $wasRead = $true } catch { $errors += "$($f.FullName): $($_.Exception.Message)" }
    $commands = @(); $actions = @()
    # a healthy task file is never empty: nothing to look at means this task was not checked
    if ($wasRead -and [string]::IsNullOrWhiteSpace($raw)) { $errors += "$($f.FullName): the task file is empty" }
    elseif ($raw) {
      # the file content is not trusted: never resolve a DTD or an external entity while parsing it
      try {
        if ($raw -match '<!DOCTYPE') { throw 'DTD not accepted' }
        $xml = New-Object System.Xml.XmlDocument
        $xml.XmlResolver = $null
        $xml.LoadXml($raw)
        $commands = @($xml.GetElementsByTagName('Command') | ForEach-Object { $_.InnerText })
        $actions = @($xml.GetElementsByTagName('Exec') | ForEach-Object { "Command: $($_['Command'].InnerText)  Arguments: $($_['Arguments'].InnerText)" })
      }
      catch {
        $errors += "$($f.FullName): the task file could not be parsed"
        $commands = @([regex]::Matches($raw, '(?is)<Command>(.*?)</Command>') | ForEach-Object { [System.Net.WebUtility]::HtmlDecode($_.Groups[1].Value) })
        $actions = @([regex]::Matches($raw, '(?is)<(Command|Arguments)>(.*?)</\1>') | ForEach-Object { "$($_.Groups[1].Value): $([System.Net.WebUtility]::HtmlDecode($_.Groups[2].Value))" })
      }
    }
    $hit = ($f.Name -ieq $TaskName); $doubted = @()
    foreach ($c in $commands) {
      if (Test-InNest $c) {
        $doubt = Get-NestDoubt $c
        if ($doubt) { $doubted += New-Doubt $doubt "task $($f.FullName.Substring($TaskRoot.Length))" $c } else { $hit = $true }
      }
      if ((Get-ExePath $c) -match '(?i)(^|\\)P1MUS014029raw[^\\]*$') { $hit = $true }
    }
    if (-not $hit) { $unsure += $doubted }
    if ($hit) {
      $bad++
      $tn = $f.FullName.Substring($TaskRoot.Length)     # e.g. \Microsoft\Windows\AppID\Google  Chrome App Help Viewer
      try { $x = New-Target 'task' $tn (Get-FileFact $f.FullName) "$tn  ->  $($commands -join ' ; ')" $f.FullName $TaskRoot; $x.Name = $tn; $x | Add-Member -NotePropertyName Actions -NotePropertyValue $actions; $targets += $x }
      catch { $errors += "$($f.FullName): $($_.Exception.Message)" }
    }
    elseif ($f.Name -match $TaskNameRx) { $alike += $f.FullName }
    elseif (-not $doubted.Count -and $raw -and (Test-NestMentioned ([System.Net.WebUtility]::HtmlDecode($raw)))) { $mention += "task $($f.Name)" }
  }
  return [pscustomobject]@{ Targets = @($targets); Found = $bad; Alike = @($alike); Mention = @($mention); Errors = @($errors); Doubts = @($unsure) }
}

# Walk a folder without ever going through a junction or symbolic link.
function Get-TreeNoFollow($root) {
  $files = @(); $dirs = @(); $links = @(); $errors = @()
  $stack = New-Object System.Collections.Stack
  $stack.Push($root)
  while ($stack.Count) {
    $d = $stack.Pop()
    try { $items = @(Get-ChildItem -LiteralPath $d -Force -ErrorAction Stop) } catch { $errors += "$d : $($_.Exception.Message)"; continue }
    foreach ($i in $items) {
      if (Test-LinkItem $i) { $links += $i }
      elseif ($i.PSIsContainer) { $dirs += $i; $stack.Push($i.FullName) }
      else { $files += $i }
    }
  }
  return [pscustomobject]@{ Files = @($files); Dirs = @($dirs); Links = @($links); Errors = @($errors) }
}

# The key log this malware writes is UTF-16LE text with every byte XORed with 0x62 and field names such as [PROCESS:].
# Only the presence of such a field name is tested; the text is not decoded, shown or stored.
function Test-KeyLogFormat([string]$path) {
  $buf = New-Object byte[] 1048576
  $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
  try { $n = $fs.Read($buf, 0, $buf.Length) } finally { $fs.Dispose() }
  $latin = [Text.Encoding]::GetEncoding(28591)
  $text = $latin.GetString($buf, 0, $n)
  foreach ($field in '[PROCESS:', '[USERID:', '[TITLE:', '[TIME:') {
    $mark = -join ($field.ToCharArray() | ForEach-Object { [char]([int]$_ -bxor 0x62); [char]0x62 })
    if ($text.IndexOf($mark, [StringComparison]::Ordinal) -ge 0) { return $true }
  }
  return $false
}

# The nest folder. A file is recognised only by its own evidence, never because something else on this PC is bad:
#   1. its SHA-256 is one of $KnownFiles with Class malware. A borrowed program needs such a file in the same folder
#      (or one of 2 to 4); by itself it is only pointed out (rmexe)
#   2. it is part of the complete Rainmeter set in one folder: Rainmeter.dll + Rainmeter.bin (or .bin.bak) + the program that
#      loads them (P1MUS*.exe, or the known SkinInstaller under any name)
#   3. it is part of the complete second-stage set in plugins\: NSecRpter.exe + NvSmartMax64.dll + NvSmartMax64.bin
#   4. it is TSMgrSvc.exe and a service named TSMgrSvc starts exactly this file
#   5. it is a .hlp file with the key log format above
#   6. it is an empty install.lock next to a file recognised by 1 to 4
# Everything else in the folder is Left. Code: nest (recognised files), nestname (a name this malware uses, content not
# recognised), nestunknown (other files), nestlink (a link on the way to the folder).
function Get-NestFacts($serviceTargets) {
  $r = [pscustomobject]@{ Chain = (Get-ChainState $Nest); Codes = @(); Targets = @(); Left = @(); Errors = @(); Files = @() }
  if ($r.Chain.State -eq 'link') { $r.Codes = @('nestlink'); return $r }
  if ($r.Chain.State -eq 'error') { $r.Errors = @("$($r.Chain.At) cannot be read"); return $r }
  if ($r.Chain.State -eq 'absent') { return $r }
  if (-not [IO.Directory]::Exists($Nest)) { $r.Codes = @('nestunknown'); $r.Left = @(New-Left 'nest' $Nest); return $r }   # a file with this name
  $tree = Get-TreeNoFollow $Nest
  $r.Errors = @($tree.Errors)
  $r.Files = @($tree.Files | Where-Object { $_.FullName -ine $NestKeep -or $_.Length -gt 1024 })
  $fact = @{}; $known = @{}; $exe = @{}; $borrowed = @{}
  $specificRx = '(?i)^(.*\\)?(Rainmeter\.dll|Rainmeter\.bin|Rainmeter\.bin\.bak|P1MUS[^\\]*|TSMgrSvc\.exe)$|^plugins\\(NSecRpter|NvSmartMax64)\.[^\\]*$'
  foreach ($f in $r.Files) {
    if ($KnownSizes -notcontains $f.Length) { continue }
    try { $fact[$f.FullName] = Get-FileFact $f.FullName } catch { $r.Errors += "$($f.FullName): $($_.Exception.Message)"; continue }
    $h = $fact[$f.FullName].Split('|')[1]
    if ($KnownFiles.ContainsKey($h)) {
      $exe[$f.FullName] = $h
      if ($KnownFiles[$h].Class -eq 'malware') { $known[$f.FullName] = $KnownFiles[$h].Name } else { $borrowed[$f.FullName] = $KnownFiles[$h].Name }
    }
  }
  $malwareDirs = @($known.Keys | ForEach-Object { [IO.Path]::GetDirectoryName($_) })   # only malware hashes are in it so far
  foreach ($b in @($borrowed.Keys)) { if ($malwareDirs -contains [IO.Path]::GetDirectoryName($b)) { $known[$b] = $borrowed[$b] } }
  foreach ($g in ($r.Files | Where-Object { $_.Length -gt 0 } | Group-Object DirectoryName)) {
    $names = @($g.Group | ForEach-Object { $_.Name })
    $loader = @($g.Group | Where-Object { $_.Name -match '(?i)^P1MUS.*\.exe$' -or $exe[$_.FullName] -eq $SkinInstaller })
    if ($loader.Count -and $names -contains 'Rainmeter.dll' -and ($names -contains 'Rainmeter.bin' -or $names -contains 'Rainmeter.bin.bak')) {
      foreach ($f in $g.Group) { if (($f.Name -match '(?i)^(Rainmeter\.dll|Rainmeter\.bin|Rainmeter\.bin\.bak|P1MUS.*\.exe)$' -or $exe[$f.FullName] -eq $SkinInstaller) -and -not $known[$f.FullName]) { $known[$f.FullName] = 'part of the Rainmeter set' } }
    }
    if ($g.Name -ieq "$Nest\plugins" -and $names -contains 'NSecRpter.exe' -and $names -contains 'NvSmartMax64.dll' -and $names -contains 'NvSmartMax64.bin') {
      foreach ($f in $g.Group) { if ($f.Name -match '(?i)^(NSecRpter\.exe|NvSmartMax64\.dll|NvSmartMax64\.bin)$' -and -not $known[$f.FullName]) { $known[$f.FullName] = 'part of the second-stage set' } }
    }
  }
  foreach ($s in $serviceTargets) {
    if ($s.Name -ine 'TSMgrSvc') { continue }
    $p = Get-ExePath $s.Fact
    foreach ($f in $r.Files) { if ($f.FullName -ieq $p -and $f.Name -ieq 'TSMgrSvc.exe' -and -not $known[$f.FullName]) { $known[$f.FullName] = 'program of the TSMgrSvc service' } }
  }
  $withMalware = @($known.Keys | ForEach-Object { [IO.Path]::GetDirectoryName($_) })
  foreach ($f in $r.Files) {
    if ($known[$f.FullName]) { continue }
    if ($f.Extension -ieq '.hlp' -and $f.Length -gt 0) {
      try { if (Test-KeyLogFormat $f.FullName) { $known[$f.FullName] = 'key log written by this malware' } } catch { $r.Errors += "$($f.FullName): $($_.Exception.Message)" }
    }
    elseif ($f.Name -ieq 'install.lock' -and $f.Length -eq 0 -and $withMalware -contains $f.DirectoryName) { $known[$f.FullName] = 'empty marker file of this malware' }
  }
  foreach ($f in $r.Files) {
    $rel = $f.FullName.Substring($Nest.Length + 1)
    if ($known[$f.FullName]) {
      $r.Codes += 'nest'
      try {
        if (-not $fact[$f.FullName]) { $fact[$f.FullName] = Get-FileFact $f.FullName }
        $r.Targets += New-Target 'nest' $f.FullName $fact[$f.FullName] "$($f.FullName)  ($($known[$f.FullName]))" $f.FullName $Nest
      } catch { $r.Errors += "$($f.FullName): $($_.Exception.Message)"; $r.Left += New-Left 'locked' $f.FullName }
    } else {
      $r.Codes += $(if ($borrowed[$f.FullName]) { 'rmexe' } elseif ($rel -match $specificRx) { 'nestname' } else { 'nestunknown' })
      $r.Left += New-Left 'nest' $f.FullName
    }
  }
  foreach ($l in $tree.Links) { $r.Codes += 'nestunknown'; $r.Left += New-Left 'nest' $l.FullName }
  foreach ($d in $tree.Dirs) { if ($d.FullName -ieq $NestKeep) { $r.Codes += 'nestunknown'; $r.Left += New-Left 'nest' $d.FullName } }
  $r.Codes = @($r.Codes | Select-Object -Unique)
  return $r
}

# Exact names only: drivers\tp_<digits>.tmp and a service called tp_<digits>.
function Get-DriverHits {
  $errors = @(); $services = @(); $listErr = $null
  $files = @(Get-ChildItem -LiteralPath "$System32\drivers" -Filter 'tp_*' -Force -File -ErrorAction SilentlyContinue -ErrorVariable listErr |
             Where-Object { $_.Name -match '^tp_\d+\.tmp$' } | ForEach-Object { $_.FullName })
  foreach ($e in $listErr) { $errors += "drivers folder: $($e.Exception.Message)" }
  try { $services = @([Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Services').GetSubKeyNames() | Where-Object { $_ -match '^tp_\d+$' }) }
  catch { $errors += "service list: $($_.Exception.Message)" }
  return [pscustomobject]@{ Files = @($files); Services = @($services); Errors = @($errors) }
}

# svchost.exe whose parent is not services.exe.
function Get-OddSvchost {
  $procs = @(); $errors = @(); $odd = @()
  try { $procs = @(Get-CimInstance Win32_Process -ErrorAction Stop) } catch { $errors += "process list: $($_.Exception.Message)" }
  $svcPid = @($procs | Where-Object { $_.Name -ieq 'services.exe' } | ForEach-Object ProcessId)
  if ($svcPid.Count) {
    foreach ($p in ($procs | Where-Object { $_.Name -ieq 'svchost.exe' -and $svcPid -notcontains $_.ParentProcessId })) {
      $par = $procs | Where-Object ProcessId -eq $p.ParentProcessId | Select-Object -First 1
      $odd += [pscustomobject]@{ PID = $p.ProcessId; ParentPID = $p.ParentProcessId; ParentName = $par.Name; Created = $p.CreationDate; Path = $p.ExecutablePath; CommandLine = $p.CommandLine }
    }
  } elseif (-not $errors.Count) { $errors += 'process list: services.exe not found' }
  return [pscustomobject]@{ Odd = @($odd); Errors = @($errors) }
}

# Defender. Only settings this malware is known to change are looked at, and only values that match what it sets are Targets:
#   an exclusion of the nest folder (or something in it);
#   an exclusion of C:\ProgramData, but only together with the two cloud settings the malware changes at the same time;
#   the default action of all four threat levels set to Allow (6).
# Anything less is somebody's own setting for all we know: it is pointed out and left alone. The cloud settings themselves
# are never changed, because that would send data to Microsoft and the user may have switched them off on purpose.
function Get-DefenderFacts {
  $r = [pscustomobject]@{ Codes = @(); Targets = @(); Look = @(); CloudOff = $false; Values = ''; Errors = @() }
  $mp = $null
  try { $mp = Get-MpPreference -ErrorAction Stop } catch { $r.Errors = @("Defender settings (another antivirus may have replaced Defender): $($_.Exception.Message)"); return $r }
  if (-not $mp) { $r.Errors = @('Defender settings: empty answer'); return $r }
  $cloud = "MAPSReporting=$($mp.MAPSReporting) SubmitSamplesConsent=$($mp.SubmitSamplesConsent)"
  $r.CloudOff = ($mp.MAPSReporting -eq 0 -and $mp.SubmitSamplesConsent -eq 2)
  foreach ($e in @($mp.ExclusionPath | Where-Object { $_ })) {
    $n = (Expand-Norm $e).TrimEnd('\')
    if ($n -ieq $Nest -or $n.StartsWith($Nest + '\', [StringComparison]::OrdinalIgnoreCase)) { $r.Targets += New-Target 'defexcl' $e 'excluded' $e }
    elseif ($n -ieq $ProgData -and $r.CloudOff) { $r.Targets += New-Target 'defexcl' $e "excluded $cloud" $e }
    elseif ($n -ieq $ProgData -or $n -ieq "$ProgData\Microsoft OneDrive") { $r.Look += "exclusion $e" }
    else { continue }
    $r.Codes += 'defexcl'
  }
  $four = @($mp.LowThreatDefaultAction, $mp.ModerateThreatDefaultAction, $mp.HighThreatDefaultAction, $mp.SevereThreatDefaultAction)
  $r.Values = "Low=$($four[0]) Moderate=$($four[1]) High=$($four[2]) Severe=$($four[3]) Unknown=$($mp.UnknownThreatDefaultAction) $cloud"
  $allow = @($four | Where-Object { $_ -eq 6 }).Count
  if ($allow -eq 4) { $r.Targets += New-Target 'defaction' 'default actions' ($four -join ',') 'Low, Moderate, High, Severe = Allow' }
  elseif ($allow) { $r.Look += 'a default action is Allow' }
  if ($mp.UnknownThreatDefaultAction -eq 6) { $r.Look += 'the default action for unknown threats is Allow'; $allow++ }
  if ($allow) { $r.Codes += 'defaction' }
  return $r
}

# The two C2 domains only: is one of them in the DNS cache or in the hosts file?
function Get-C2Traces {
  $dns = @(); $hosts = @(); $dnsErr = @(); $hostsErr = @()
  try {
    foreach ($c in @(Get-DnsClientCache -ErrorAction Stop)) { foreach ($d in $C2Domains) { if ("$($c.Entry) $($c.Name) $($c.RecordName)" -like "*$d*") { $dns += $d } } }
  } catch { $dnsErr += "DNS cache: $($_.Exception.Message)" }
  try {
    foreach ($line in [IO.File]::ReadAllLines("$System32\drivers\etc\hosts")) { $x = $line.Split('#')[0]; foreach ($d in $C2Domains) { if ($x -like "*$d*") { $hosts += $d } } }
  } catch [System.IO.FileNotFoundException] {} catch [System.IO.DirectoryNotFoundException] {} catch { $hostsErr += "hosts file: $($_.Exception.Message)" }
  return [pscustomobject]@{ Dns = @($dns | Select-Object -Unique); Hosts = @($hosts | Select-Object -Unique); DnsErrors = @($dnsErr); HostsErrors = @($hostsErr) }
}

function Get-ProfileDirs {
  $list = @(); $errors = @()
  try {
    Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' -ErrorAction Stop |
      Where-Object { $_.PSChildName -match '^S-1-(5-21|12-1)-' } | ForEach-Object { $list += "$($_.GetValue('ProfileImagePath'))" }
  } catch { $errors += "profile list: $($_.Exception.Message)" }
  try {
    Get-ChildItem -LiteralPath "$SysDrive\Users" -Directory -Force -ErrorAction Stop |
      Where-Object { -not (Test-LinkItem $_) } | ForEach-Object { $list += $_.FullName }
  } catch { $errors += "Users folder: $($_.Exception.Message)" }
  $dirs = @($list | Where-Object { $_ -and (Get-ChainState $_).State -ne 'absent' } | Sort-Object -Unique)
  return [pscustomobject]@{ Dirs = $dirs; Errors = @($errors) }
}

# LINE abuse tool and the decrypted chat database, per user profile. Recognised by exact place and exact name:
#   Temp\LineTraitor\ : e2ee_keypack.json, edb_key.txt (keys), LineTraitor.log ; Temp\LineTraitor_plugin.log
#   LINE\Data\db\*.edb.decrypted (and its -wal, -shm, -journal)
# An empty folder, empty files of these names or other files in it prove nothing: code linename (weak), nothing is touched.
# Original .edb / .edb-wal / .edb-shm never match the pattern below and are never returned.
# If any level of a profile's LINE paths is a link, none of that profile's LINE items are returned at all.
function Get-LineFacts {
  $r = [pscustomobject]@{ Codes = @(); Targets = @(); Left = @(); Links = @(); Errors = @() }
  $profiles = Get-ProfileDirs
  $r.Errors += $profiles.Errors
  foreach ($p in $profiles.Dirs) {
    $temp = [IO.Path]::Combine($p, 'AppData\Local\Temp')
    $dir = "$temp\LineTraitor"
    $plugin = "$temp\LineTraitor_plugin.log"
    $db = [IO.Path]::Combine($p, 'AppData\Local\LINE\Data\db')
    $sDir = Get-ChainState $dir; $sPlugin = Get-ChainState $plugin; $sDb = Get-ChainState $db
    $linked = @($sDir, $sPlugin, $sDb | Where-Object { $_.State -eq 'link' })
    if ($linked.Count) { $r.Links += @($linked | ForEach-Object At | Select-Object -Unique); continue }
    foreach ($s in $sDir, $sPlugin, $sDb) { if ($s.State -eq 'error') { $r.Errors += "$($s.At) cannot be read" } }
    $wanted = @()
    try {
      if ($sDir.State -eq 'ok') {
        if (-not (Get-Item -LiteralPath $dir -Force -ErrorAction Stop).PSIsContainer) { $r.Left += New-Left 'line' $dir; $r.Codes += 'linename' }
        else {
          $tree = Get-TreeNoFollow $dir
          $r.Errors += $tree.Errors
          $content = @($tree.Files | Where-Object { $_.Length -gt 0 -and $_.DirectoryName -ieq $dir -and $_.Name -match '(?i)^(e2ee_keypack\.json|edb_key\.txt|LineTraitor\.log)$' }).Count
          $r.Codes += $(if ($content) { 'linetraitor' } else { 'linename' })
          foreach ($f in $tree.Files) {
            $here = ($f.DirectoryName -ieq $dir)
            if ($content -and $here -and $f.Name -match '(?i)^(e2ee_keypack\.json|edb_key\.txt)$') { $wanted += , @('linekey', $f, $dir) }
            elseif ($content -and $here -and $f.Name -ieq 'LineTraitor.log') { $wanted += , @('linelog', $f, $dir) }
            else { $r.Left += New-Left 'line' $f.FullName }
          }
          foreach ($l in $tree.Links) { $r.Left += New-Left 'line' $l.FullName }
        }
      }
      if ($sPlugin.State -eq 'ok') {
        $i = Get-Item -LiteralPath $plugin -Force -ErrorAction Stop
        if (-not $i.PSIsContainer -and $i.Length -gt 0) { $r.Codes += 'linetraitor'; $wanted += , @('linelog', $i, $temp) }
        else { $r.Codes += 'linename'; $r.Left += New-Left 'line' $plugin }
      }
      if ($sDb.State -eq 'ok') {
        $dec = @(Get-ChildItem -LiteralPath $db -Force -File -ErrorAction Stop | Where-Object { $_.Name -match '(?i)\.edb\.decrypted(-wal|-shm|-journal)?$' })
        $full = @($dec | Where-Object { $_.Length -gt 0 -and -not (Test-LinkItem $_) } | ForEach-Object { $_.Name -replace '(?i)(\.edb\.decrypted).*$', '$1' })
        foreach ($i in $dec) {
          if (Test-LinkItem $i) { $r.Links += $i.FullName }
          elseif ($full -contains ($i.Name -replace '(?i)(\.edb\.decrypted).*$', '$1')) { $r.Codes += 'decrypted'; $wanted += , @('decrypted', $i, $db) }
          else { $r.Codes += 'linename'; $r.Left += New-Left 'line' $i.FullName }
        }
      }
    } catch { $r.Errors += "$p : $($_.Exception.Message)" }
    foreach ($w in $wanted) {
      $path = $w[1].FullName
      try { $r.Targets += New-Target $w[0] $path (Get-FileFact $path) $path $path $w[2] ($w[0] -ne 'linelog') }
      catch { $r.Errors += "$path : $($_.Exception.Message)"; $r.Left += New-Left 'locked' $path }
    }
  }
  if ($r.Links.Count) { $r.Codes += 'linelink' }
  $r.Codes = @($r.Codes | Select-Object -Unique)
  return $r
}

# Content of one Target right now. '' = it is gone. Throws when it cannot be read or a link has appeared on its path.
function Get-CurrentFact($t) {
  if ($t.Path) {
    $c = Get-ChainState $t.Path
    if ($c.State -eq 'absent') { return '' }
    if ($c.State -ne 'ok') { throw "link or unreadable level at $($c.At)" }
    return (Get-FileFact $t.Path)
  }
  if ($t.Kind -eq 'service') {
    $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("SYSTEM\CurrentControlSet\Services\$($t.Name)")
    if (-not $k) { return '' }
    try { return "$($k.GetValue('ImagePath', $null, 'DoNotExpandEnvironmentNames'))" } finally { $k.Close() }
  }
  if ($t.Kind -eq 'run') {
    $hive, $sub = $t.Key -split '\\', 2
    $k = $(if ($hive -eq 'HKEY_USERS') { [Microsoft.Win32.Registry]::Users } else { [Microsoft.Win32.Registry]::LocalMachine }).OpenSubKey($sub)
    if (-not $k) { return '' }
    try { if ($k.GetValueNames() -notcontains $t.Name) { return '' }; return "$($k.GetValueKind($t.Name))|$($k.GetValue($t.Name, $null, 'DoNotExpandEnvironmentNames'))" } finally { $k.Close() }
  }
  $d = Get-DefenderFacts
  if ($d.Errors.Count) { throw $d.Errors[0] }
  foreach ($x in $d.Targets) { if ($x.Kind -eq $t.Kind -and $x.Id -eq $t.Id) { return $x.Fact } }
  return ''
}

function Get-Findings {
  $codes = @(); $unread = @(); $notes = @()
  $services = Get-ServiceHits
  $nestFacts = Get-NestFacts $services.Targets   # not "nest": PowerShell names ignore case and callees would see it instead of the path
  $tasks = Get-TaskHits
  $run = Get-RunHits
  $line = Get-LineFacts
  $def = Get-DefenderFacts
  $drv = Get-DriverHits
  $svchost = Get-OddSvchost
  $c2 = Get-C2Traces
  $codes += $nestFacts.Codes
  # startup entries that name a program in the nest over a path that cannot be believed: pointed out, never removed
  $unsure = @(@($tasks.Doubts) + @($services.Doubts) + @($run.Doubts) | Where-Object { $_ })
  if (@($unsure | Where-Object { $_.State -eq 'link' }).Count) { $codes += 'nestlink' }
  $nestErrors = @($nestFacts.Errors) + @($unsure | Where-Object { $_.State -eq 'error' } | ForEach-Object { "$($_.Text) : this path cannot be checked" })
  if ($tasks.Found) { $codes += 'task' }
  if ($tasks.Alike.Count) { $codes += 'tasklike' }
  if ($services.Targets.Count) { $codes += 'service' }
  if ($run.Targets.Count) { $codes += 'run' }
  $codes += $line.Codes
  $codes += $def.Codes
  if ($drv.Files.Count -or $drv.Services.Count) { $codes += 'driver' }
  if ($svchost.Odd.Count) { $codes += 'svchost' }
  if ($c2.Dns.Count) { $codes += 'dns' }
  if ($c2.Hosts.Count) { $codes += 'hosts' }
  $codes = @($codes | Where-Object { $_ } | Select-Object -Unique)
  # Texts can hold names that have nothing to do with this malware: see Add-Unread in check_readonly.ps1
  foreach ($a in @(@('nest', $nestErrors), @('tasks', $tasks.Errors), @('services', $services.Errors), @('run', $run.Errors), @('line', $line.Errors),
                   @('defender', $def.Errors), @('drivers', $drv.Errors), @('processes', $svchost.Errors), @('dns', $c2.DnsErrors), @('hosts', $c2.HostsErrors))) {
    if (@($a[1]).Count) { $unread += [pscustomobject]@{ Area = $a[0]; Texts = @($a[1]) } }
  }
  $mention = @($tasks.Mention) + @($services.Mention) + @($run.Mention)
  if ($services.TsMgrElsewhere.Count) { $notes += 'tsmgr_elsewhere' }
  if ($mention.Count) { $notes += 'nest_in_args' }
  if ($def.CloudOff) { $notes += 'defcloud' }
  # files first in the list are removed last on purpose: what restarts them goes before them
  $targets = @($tasks.Targets) + @($services.Targets) + @($run.Targets) + @($nestFacts.Targets) + @($line.Targets)
  # a Defender setting on its own is never a reason to change anything
  if ($targets.Count) { $targets += @($def.Targets) }
  return [pscustomobject]@{
    Codes = $codes; Strong = @(Select-Codes $codes $StrongCodes); Alert = @(Select-Codes $codes $AlertCodes); Weak = @(Select-Codes $codes $WeakCodes)
    Targets = @($targets | Where-Object { $_ }); Left = @(@($nestFacts.Left) + @($line.Left) + @($unsure | ForEach-Object { New-Left 'manual' $_.Text }) | Where-Object { $_ }); Unread = @($unread); Notes = @($notes); Mention = @($mention)
    Nest = $nestFacts; Tasks = $tasks; Services = $services; Run = $run; Line = $line; Defender = $def; Drivers = $drv; Svchost = $svchost; C2 = $c2
  }
}

# Read by the Chinese front end (start.ps1) instead of scraping screen text.
function Write-ResultFile($path, $data) {
  if ($path) { $data | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $path -Encoding UTF8 }
}

# Keep this as the last line: the two engines run only when the whole file was loaded.
$CommonLoaded = 'ok'
