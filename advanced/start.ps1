# One-click front end (all on-screen text in Traditional Chinese). Started by START.cmd.
# Step 1 only checks. Nothing is changed unless something was recognised AND the user types Y to the list shown.
$env:PSModulePath = "$PSHOME\Modules"   # only Windows' own PowerShell modules, never one placed in a user folder
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$adv  = $PSScriptRoot
$root = Split-Path $adv -Parent

function Say($t, $color = 'Gray') { Write-Host $t -ForegroundColor $color }
function Done { Say ''; [void](Read-Host '按 Enter 關閉視窗') }
function Clear-Text($t) { return ("$t" -replace '[\x00-\x1f\x7f]', ' ') }

function Show-LineWarning {
  Say ''
  Say '【重要】你的 LINE 聊天記錄與金鑰可能已經被讀取' 'Red'
  Say '  帳號可能被拿去對所有好友發送病毒檔。請現在做三件事：' 'Red'
  Say '  1. 用手機打開 LINE，在設定裡把其他裝置全部登出。' 'Yellow'
  Say '  2. 改 LINE 密碼。登入憑證如果被拿走，大約一週內可能仍然有效，不要拖。' 'Yellow'
  Say '  3. 通知好友：最近收到你傳的檔案不要打開。' 'Yellow'
}

function Show-Privacy {
  Say '報告裡有這台電腦的名稱和檔案路徑（可能帶有使用者名稱）；備份資料夾裡可能有真的病毒檔、密碼和私人對話。' 'Yellow'
  Say '不要貼到公開的地方。需要請人幫忙時，只給你信任、實際幫你處理這台電腦的人看。' 'Yellow'
}

# Runs one of the engine scripts in its own PowerShell with the English output hidden, then reads the
# result file. A separate process so one small error inside it cannot abort it half way. $null = did not finish.
function Invoke-Engine($script, $extra) {
  $ErrorActionPreference = 'Continue'
  $result = Join-Path ([IO.Path]::GetTempPath()) ('taxphish_' + [guid]::NewGuid().ToString('N') + '.json')
  $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $adv $script), '-ResultFile', $result, '-OutRoot', $root) + $extra
  & "$([Environment]::SystemDirectory)\WindowsPowerShell\v1.0\powershell.exe" @a *> $null
  $data = $null
  if (Test-Path -LiteralPath $result) {
    try { $data = Get-Content -LiteralPath $result -Raw -Encoding UTF8 | ConvertFrom-Json } catch {}
    Remove-Item -LiteralPath $result -Force -ErrorAction SilentlyContinue
  }
  return $data
}

function Format-Failure($f) {
  $map = [ordered]@{
    '^changed (.*)$' = '和你剛才看到的不一樣，所以沒有刪，要再跑一次： $1'
    '^lost (.*)$' = '剛才有列出來，但現在不見了、變了或讀不到，所以沒有動，要再跑一次： $1'
    '^save (.*)$' = '備份沒有成功，所以沒有刪： $1'
    '^manual (.*)$' = '路徑上有捷徑式連結、讀不到或名稱不尋常，所以沒有刪，需要人工確認： $1'
    '^delete (.*)$' = '刪不掉： $1'
    '^locked (.*)$' = '被鎖住，重新啟動後再跑一次： $1'
    '^task (.*)$' = '排程的刪除指令失敗，重開機後要再檢查一次： $1'
    '^service (.*)$' = '服務沒有移掉： $1'
    '^Run value (.*)$' = '開機啟動項沒有移掉： $1'
    '^defender (.*)$' = '防毒（Defender）設定沒有改回來，請到 Windows 安全性檢查： $1'
    '^still (.*)$' = '清除之後還在，或又出現了： $1'
  }
  foreach ($k in $map.Keys) { if ($f -match $k) { return ($f -replace $k, $map[$k]) } }
  return $f
}

$names = @{
  'nest'        = '木馬藏身資料夾裡有認得的木馬檔案'
  'task'        = '開機自動執行木馬的排程'
  'service'     = '木馬裝的系統服務'
  'run'         = '木馬的開機啟動項'
  'linetraitor' = '偷 LINE 資料的工具'
  'decrypted'   = '被解開成明文的 LINE 聊天資料庫'
  'sample'      = '硬碟上有木馬的檔案'
  'svchost'     = '有一個系統程式（svchost）的啟動來源不尋常，可能是木馬還在記憶體裡，也可能是別的原因'
  'driver'      = '系統裡有名稱是 tp_ 加數字的驅動暫存檔或服務，這隻木馬可能用這種名稱，也可能是別的軟體'
  'nestname'    = '木馬常用的藏身資料夾裡有木馬用過的檔名，但內容工具不認得'
  'nestunknown' = '木馬常用的藏身資料夾裡有工具不認得的東西'
  'nestlink'    = '木馬常用的藏身資料夾路徑上有捷徑式連結，工具沒有跟進去（需要人工確認）'
  'linelink'    = '有使用者的資料夾路徑上有捷徑式連結，該使用者的 LINE 相關項目沒有檢查（需要人工確認）'
  'linename'    = '有偷 LINE 資料工具用過的名稱，但沒看到那個工具的內容'
  'tasklike'    = '有一個名稱很像木馬排程、但不完全相同的排程'
  'defexcl'     = '防毒（Defender）設定了不掃描木馬藏身資料夾所在的位置'
  'defaction'   = '防毒（Defender）有預設動作設定為允許，原因不明'
  'rmexe'       = '這是被木馬借用的合法程式，單獨出現不代表中毒'
  'rmname'      = '有名稱是 Rainmeter.bin 的檔案，內容工具不認得'
  'dns'         = '這台電腦最近查過木馬用過的網址'
  'hosts'       = 'hosts 檔裡有木馬用過的網址，也可能是有人為了封鎖它加的'
  'wfp'         = '網路封鎖規則的名稱和木馬用的一樣'
}
$kinds = @{
  'task' = '排程'; 'service' = '系統服務'; 'run' = '開機啟動項'; 'nest' = '木馬檔案'
  'linekey' = '偷 LINE 資料工具的金鑰檔（不備份，直接刪除）'; 'linelog' = '偷 LINE 資料工具的記錄檔'
  'decrypted' = '被解開的 LINE 聊天資料庫（不備份，直接刪除）'
  'defexcl' = '防毒設定，取消不掃描'; 'defaction' = '防毒設定，把四個威脅等級的預設動作由允許改回 Windows 預設'
}
$areas = @{
  'nest' = '木馬藏身資料夾'; 'tasks' = '排程'; 'services' = '系統服務'; 'run' = '開機啟動項'; 'line' = '使用者的 LINE 相關資料夾'
  'defender' = 'Defender 設定（可能裝了別家防毒）'; 'drivers' = '驅動資料夾或服務清單'; 'processes' = '執行中的程式清單'
  'dns' = 'DNS 快取'; 'hosts' = 'hosts 檔'; 'admin' = '沒有系統管理員權限'; 'files' = '檔案搜尋'
}
function Show-Codes($codes, $color) { foreach ($c in $codes) { if ($names[$c]) { Say ('  * ' + $names[$c]) $color } else { Say ('  * ' + $c) $color } } }
function Show-Targets($list) {
  foreach ($t in $list) {
    $what = $(if ($t.Kind -in 'task', 'service', 'run') { $t.Detail } elseif ($t.Kind -ne 'defaction') { $t.Id })
    Say ('  * ' + $kinds[$t.Kind] + $(if ($what) { '： ' + (Clear-Text $what) })) 'Red'
  }
}
function Show-Left($list) {
  if (-not @($list).Count) { return }
  $locked = @($list | Where-Object { $_.Kind -eq 'locked' }); $manual = @($list | Where-Object { $_.Kind -eq 'manual' })
  $other = @($list | Where-Object { $_.Kind -ne 'locked' -and $_.Kind -ne 'manual' })
  if ($locked.Count) { Say '下面這些像是木馬的檔案，但被鎖住或讀不到，所以沒有動，重新啟動後再檢查一次：' 'Red' }
  foreach ($l in $locked) { Say ('  * ' + (Clear-Text $l.Path)) 'Red' }
  if ($manual.Count) { Say '下面這些開機自動執行的項目指向木馬藏身資料夾，但路徑上有捷徑式連結或查不到，所以沒有列為要刪，需要人工確認：' 'Yellow' }
  foreach ($l in $manual) { Say ('  * ' + (Clear-Text $l.Path)) 'Yellow' }
  if ($other.Count) { Say '下面這些工具不認得，不會動，請找懂電腦的人看：' 'Yellow' }
  foreach ($l in $other) { Say ('  * ' + (Clear-Text $l.Path)) 'Yellow' }
}
# alert and weak signs always get their own heading, never mixed with the strong ones
function Show-Alert($codes) {
  if (-not @($codes).Count) { return }
  Say '下面這些是警示，不能確定是這隻木馬，工具不會處理，請找懂電腦的人看：' 'Yellow'
  Show-Codes $codes 'Yellow'
  if ($codes -contains 'driver') { Say '如果同時有認得的木馬項目，對方可能對這台電腦做過更多動作，建議重灌。' 'Yellow' }
}
function Show-Weak($codes) {
  if (-not @($codes).Count) { return }
  Say '下面這些不尋常的地方，單獨出現不足以判斷是這隻木馬：' 'Yellow'
  Show-Codes $codes 'Yellow'
}
function Show-Unread($codes) {
  if (-not @($codes).Count) { return }
  Say '有些位置讀不到，檢查不完整，不能當作沒事。' 'Red'
  foreach ($c in $codes) { Say ('  * 沒有檢查到： ' + $(if ($areas[$c]) { $areas[$c] } else { $c })) 'Red' }
}
function Show-DefCloud { Say '防毒（Defender）的雲端回報和自動送出樣本是關閉的。可能是木馬關的，也可能是你自己關的。工具不會改，要開請到 Windows 安全性。' 'Yellow' }

try {
  # START.cmd always picks the 64-bit PowerShell; this is for any other way of getting here
  if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
    Say '這次是用 32 位元的程式啟動的，看不到完整的系統，所以沒有檢查，不能當作沒事。' 'Red'
    Say '請用檔案總管開啟工具資料夾，再點兩下 START.cmd。' 'Yellow'
    Done; return
  }
  $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  if (-not $isAdmin) { Say '沒有系統管理員權限，請關閉後重新點兩下 START.cmd，跳出詢問時按（是）。' 'Red'; Done; return }

  Say '稅務審查通告木馬  檢查與清除工具' 'White'
  Say '這一步只檢查，不會改你的電腦，只在工具資料夾寫一份報告。通常幾分鐘，依電腦而定。'
  Say '畫面不動是正常的，請不要關掉。正在檢查中...'

  $chk = Invoke-Engine 'check_readonly.ps1' @('-Quick')
  if (-not $chk) {
    Say ''
    Say '檢查沒有正常跑完，不能當作沒事。' 'Red'
    Say '請確認整個壓縮檔都解壓縮了、防毒沒有擋掉工具，再試一次。還是不行就找懂電腦的人處理。' 'Yellow'
    exit 3   # START.cmd pauses on a non-zero exit, so the window stays open
  }

  # state of an earlier cleaning run on this PC
  $stateFile = Join-Path $root ("state_{0}.json" -f $env:COMPUTERNAME)
  $state = $null
  if (Test-Path -LiteralPath $stateFile) { try { $state = Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
  $rebooted = $true
  if ($state) {
    try { $rebooted = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime -gt [datetime]::Parse($state.cleanedAt, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind) }
    catch { $rebooted = $false }
  }

  $strong = @($chk.strong | Where-Object { $_ })
  $alert = @($chk.alert | Where-Object { $_ })
  $weak = @($chk.weak | Where-Object { $_ })
  $unread = @($chk.unread | Where-Object { $_ })
  $targets = @($chk.targets | Where-Object { $_ })
  $left = @($chk.left | Where-Object { $_ })
  $notes = @($chk.notes | Where-Object { $_ })
  $lineExposed = ($strong -contains 'linetraitor' -or $strong -contains 'decrypted' -or [bool]($state -and $state.lineExposed))
  $report = Split-Path $chk.reportFile -Parent

  Say ''
  Say '===== 檢查結果 =====' 'White'
  Show-Unread $unread
  if ($notes -contains 'tsmgr_elsewhere') { Say '注意：有一個叫 TSMgrSvc 的服務，但位置不在木馬資料夾，可能是正常軟體，工具沒有動它。' 'Yellow' }
  if ($notes -contains 'nest_in_args') { Say '注意：有開機項目提到木馬藏身資料夾，但無法認定它執行的程式就在裡面，工具沒有動它。' 'Yellow' }

  # nothing strong: no verdict of infection, no question, nothing is changed
  if (-not $strong.Count) {
    if ($alert.Count -or $weak.Count) {
      Say '有些地方看起來不尋常，但不足以判斷是這隻木馬，本工具不會自動處理。' 'Yellow'
      Show-Alert $alert
      Show-Weak $weak
      Show-Left $left
      Say '沒有清除任何東西，也沒有改任何設定。請找懂電腦的人確認。' 'Yellow'
      if ($state -and -not $rebooted) { Say '清除之後還沒有重開機，這次不算數。請重新啟動後再點一次 START.cmd。' 'Yellow' }
    }
    elseif (-not $unread.Count) {
      if ($state -and -not $rebooted) { Say '這次沒有找到，但清除之後還沒有重開機，這次不算數。請重新啟動後再點一次 START.cmd。' 'Yellow' }
      elseif ($state) { Say '清除並重開機後的第二次檢查沒有找到這隻木馬的痕跡。' 'Green' }
      else { Say '沒有找到這隻木馬的已知痕跡。' 'Green' }
      Say '注意：這不代表電腦一定安全，本工具只認得這一隻木馬的已知位置。' 'Yellow'
    }
    else { Show-Left $left; Say '其他有檢查到的地方沒有看到已知的項目，但沒檢查到的部分請找懂電腦的人看 report.txt。' 'Yellow' }
    Say '還沒刪掉的稅務通告壓縮檔或映像檔請手動刪除，不要再打開。' 'Yellow'
    if ($lineExposed) { Show-LineWarning }
    Say ''
    Say ('檢查報告在： ' + $report)
    Show-Privacy
    Done; return
  }

  Say '找到以下跡象：' 'Red'
  Show-Codes $strong 'Red'
  Show-Alert $alert
  Show-Weak $weak
  if ($notes -contains 'defcloud') { Show-DefCloud }
  if ($lineExposed) { Show-LineWarning }

  if (-not $targets.Count) {
    Say ''
    Show-Left $left
    Say '沒有清除任何東西，也沒有改任何設定。' 'Yellow'
    if ($state -and -not $rebooted) { Say '清除之後還沒有重開機。請拔掉網路線、重新啟動電腦，再點一次 START.cmd。' 'Yellow' }
    else {
      Say '這些項目本工具沒辦法自動清除。請先拔掉網路線、重新啟動電腦，再點一次 START.cmd。' 'Yellow'
      Say '重開後還在，請找懂電腦的人處理。細節寫在 report.txt。' 'Yellow'
    }
    Say ('檢查報告在： ' + $report)
    Show-Privacy
    Done; return
  }

  if ($state -and $rebooted) {
    Say ''
    if ($strong -contains 'task' -or $strong -contains 'service' -or $strong -contains 'run') { Say '清除並重開機後，自動啟動的項目又出現了。視為沒有清乾淨，請保持離線並考慮重灌。' 'Red' }
    else { Say '上次清除後還有殘留。這在實際案例出現過：清完重開機後再清一次。' 'Yellow' }
  }

  Say ''
  Say ('輸入 Y 之後，工具只會刪除或改回下面這 ' + $targets.Count + ' 項：') 'White'
  Show-Targets $targets
  Show-Left $left
  Say ''
  Say '清除前請先拔掉網路線、關掉 WiFi。' 'Yellow'
  Say '每一項都會先備份到本工具資料夾再刪除，備份失敗的那一項不刪。和上面列的不一樣的也不刪。'
  if (@($targets | Where-Object { $_.Kind -eq 'decrypted' -or $_.Kind -eq 'linekey' }).Count) { Say '例外：被解開的 LINE 聊天資料庫和金鑰檔不備份，直接刪除。LINE 原本的聊天資料庫不會動。' }
  Say ''
  $answer = Read-Host '要清除請輸入 Y 再按 Enter（其他任何輸入都不會改電腦）'
  if ("$answer".Trim() -ine 'Y') { Say '沒有清除任何東西。電腦維持原狀，上面列的項目還在。' 'Yellow'; Say ('檢查報告在： ' + $report); Done; return }

  Say ''
  Say '備份並清除中，請不要關掉視窗...'
  # the list shown above goes with it: the cleaner keeps anything that is new or different by now
  $planFile = Join-Path ([IO.Path]::GetTempPath()) ('taxphish_' + [guid]::NewGuid().ToString('N') + '.json')
  [pscustomobject]@{ items = @($targets | Select-Object Kind, Id, Fact) } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $planFile -Encoding UTF8
  $cln = Invoke-Engine 'backup_and_clean.ps1' @('-Clean', '-PlanFile', $planFile)
  Remove-Item -LiteralPath $planFile -Force -ErrorAction SilentlyContinue
  if (-not $cln) {
    Say '清除程式沒有正常跑完，不能當作已清除。請保持離線，找懂電腦的人處理。' 'Red'
    Done; return
  }

  $failed = @($cln.failed | Where-Object { $_ })
  $cAlert = @($cln.alert | Where-Object { $_ }); $cWeak = @($cln.weak | Where-Object { $_ })
  $cLeft = @($cln.left | Where-Object { $_ }); $cUnread = @($cln.unread | Where-Object { $_ })
  Say ''
  Say '===== 清除結果 =====' 'White'
  if ($cln.cleaned) {
    @{ cleanedAt = (Get-Date).ToString('o'); lineExposed = [bool]$lineExposed } | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
  }
  if (-not $cln.cleaned -and $cln.skip -eq 'backup') {
    Say '沒有清除任何東西，因為備份沒有成功。' 'Red'
    Say '常見原因是磁碟空間不足、檔案被鎖住，或防毒擋住備份。排除後再點一次 START.cmd。' 'Yellow'
  }
  elseif (-not $cln.cleaned -and $cln.skip -eq 'changed') {
    Say '沒有清除任何東西，因為清除前再看一次時，項目和剛才列的不一樣了。' 'Yellow'
    Say '請再點一次 START.cmd，看過新的清單再決定。' 'Yellow'
  }
  elseif ($failed.Count) { Say '有些項目沒有清掉，不能當作處理完畢。' 'Red' }
  elseif ($cAlert.Count -or $cWeak.Count -or $cLeft.Count -or $cUnread.Count) { Say '列出的項目清掉了，但還有工具不會處理或沒檢查到的部分，不能當作處理完畢。' 'Yellow' }
  else { Say '清除完成（還要重開機再檢查一次才算數）。' 'Green' }
  foreach ($t in @($failed | ForEach-Object { Clear-Text (Format-Failure $_) } | Select-Object -Unique)) { Say ('  * ' + $t) 'Red' }
  Show-Left $cLeft
  Show-Alert $cAlert
  Show-Weak $cWeak
  Show-Unread $cUnread
  if (@($cln.notes) -contains 'defcloud') { Show-DefCloud }
  if (@($cln.pending | Where-Object { $_ }).Count) { Say '有些服務已標記刪除，重新啟動後才會移除。重開機後請再檢查一次確認。' 'Yellow' }
  if ($cln.cleaned) {
    Say ''
    Say '接下來請照順序做：' 'White'
    Say '  1. 網路線保持拔掉、WiFi 保持關閉。' 'Yellow'
    Say '  2. 從開始功能表按電源，選（重新啟動）。不要用關機再開，那樣不算重新開機。' 'Yellow'
    Say '  3. 開機後再點一次 START.cmd。第二次沒有找到才算好。' 'Yellow'
  }
  if ($lineExposed) { Show-LineWarning }
  Say ''
  Say ('備份與記錄在： ' + $cln.evidenceDir)
  Show-Privacy
  Say '要回報結果請看 HOW_TO_USE.html。' 'Yellow'
  Done
} catch {
  Say ''
  Say '工具發生錯誤，不能當作沒事。請把下面這行訊息告訴懂電腦的人：' 'Red'
  Say '下面這行是錯誤訊息原文（可能是英文）：' 'Yellow'
  Say $_.Exception.Message
  Done
}
