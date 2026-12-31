# 稅務通告釣魚木馬 自救包

發布日期：2026-12-31
適用系統：Windows
English version below.

## 這是什麼

2026 年 12 月底，LINE 上流傳一個假冒稅務審查通告的壓縮檔，裡面是遠端控制木馬。
這個自救包可以檢查 Windows 電腦有沒有中這一隻，並把認得的部分清掉。
免費，原始碼公開。
本工具已成功清除兩台真實中毒的 Windows 11 電腦，重開機後確認（2026-12-30，當時用的是較早版本）。
之後改寫過的目前這一版沒有在真的中毒的電腦上測過，只在一台乾淨的 Windows 11 ARM64 測試筆電用假物測過。

## 在台灣的發作時間

| 時間 | 發生的事 |
|---|---|
| 2026-12-28 上午 | 對方註冊連線用的網域 |
| 2026-12-28 | 稅務通告壓縮檔開始在 LINE 流傳，開始有電腦中毒 |
| 2026-12-29 | 中毒電腦的 LINE 帳號開始被用來轉發同一個檔案給好友 |
| 2026-12-29 | 媒體與事實查核單位開始示警 |
| 2026-12-29 | 出現第二種誘餌，檔名是違規違紀人員稽查名單 |
| 2026-12-30 | 仍有中毒電腦的帳號在自動廣發給好友 |
| 2026-12-31 | 本自救包發布 |

從網域註冊、電腦中毒到帳號被拿去廣發，都發生在幾天之內。
以上是公開資料與我們看到的日期，整波開始的時間可能更早。

## 怎麼用

需要系統管理員權限，沒有這個權限很多地方讀不到。
檢查會讀取系統設定、排程、服務、開機啟動項和幾個固定資料夾裡的檔案，不會改它們，只在工具資料夾寫報告。輸入 Y 清除才會改電腦。

1. 先把工具拿到手。最安全的做法是在另一台乾淨的電腦下載，用隨身碟帶過來。已經下載在這台也可以，確認是從本專案頁面下載的。
2. 工具到手之後，拔網路線，關 WiFi。
3. 整包解壓縮，放在簡單的位置（例如桌面），資料夾名稱不要有 `%` 或 `&`。點兩下 `START.cmd`。
4. Windows 會跳出視窗，問你是否允許這個應用程式變更你的裝置。按是。
   如果它要你輸入密碼，表示你現在用的不是系統管理員帳號，請輸入管理員的密碼，或請管電腦的人來按。
   按了否，工具什麼都不會做，再點兩下 `START.cmd` 重來就好。
5. 它會先檢查，不會改電腦。有認得的木馬項目時，會把要刪的東西一項一項列出來，問你要不要清除，輸入 Y 才動手。
   沒列出來的不會刪。每一項刪除前先備份，備份失敗的那一項不刪（金鑰檔和被解開的聊天資料庫例外，不備份直接刪，見下面的技術說明）。
   如果畫面寫（找到以下跡象：）但工具沒有問要不要清除，表示它沒辦法自動清，請照畫面指示做。
   如果畫面寫（有些地方看起來不尋常，但不足以判斷是這隻木馬，本工具不會自動處理），它不會改任何東西，請找懂電腦的人確認。
6. 清完從開始功能表按電源，選重新啟動（不是關機再開），網路繼續拔著，再點一次 `START.cmd`，同樣按是。
7. 第二次沒有找到，已知的部分才算清掉。

如果 Windows 先跳出藍色視窗寫 Windows 已保護您的電腦：先想一下這個檔是從哪裡下載的。確定是從本專案頁面下載的，才按其他資訊，再按仍要執行。別人用 LINE 或信件傳給你的，不要執行。
Windows 對網路下載的程式常會這樣提醒，跳出來不代表有毒，也不代表安全。
畫面是繁體中文。其他語系的 Windows 可能顯示成方框或問號。

簡短教學（純文字）：`使用說明.txt`，英文加中文版是 `READ_ME_FIRST.txt`
完整教學，包含出問題時怎麼辦：[HOW_TO_USE.html](HOW_TO_USE.html)

## 清完一定要做

1. 用手機把 LINE 登入中的電腦全部登出，再改 LINE 密碼。這步最急，登入憑證如果被拿走，大約一週內可能仍然有效，清電腦收不回來。
2. 這台電腦打過的密碼，用別的裝置全部改掉。網路銀行優先。
3. 通知 LINE 好友不要開你傳的檔。
4. 中過這隻木馬的電腦，清完仍建議重灌，用過網路銀行或憑證的更應該。木馬拿過系統管理員權限的話，對方可能做過本工具看不到的事。

## 請先知道

- 它只認得這一隻木馬，不是防毒軟體。
- 顯示沒有找到，不代表電腦一定安全。
- 本工具已成功清除兩台真實中毒的 Windows 11 電腦，重開機後確認（2026-12-30，當時用的是較早版本）。
- 目前這一版沒有在真的中毒的電腦上測過，只在一台乾淨的 Windows 11 ARM64 測試筆電用假物測過。完整清單見[已知限制](#已知限制)。
- 工具自己不連網、不上傳，也不會打開 Defender 的雲端回報或自動送出樣本。雲端同步資料夾（如 OneDrive）裡的檔被讀取時，Windows 可能自己去下載，這不是工具發起的。
- 工具會產生 `report_`（每次檢查）和 `evidence_`（清除或備份）資料夾。報告裡有電腦名稱和檔案路徑；`evidence_` 裡可能有真的病毒檔、密碼和私人對話。不要貼到公開的地方，需要請人幫忙時，只給你信任、實際幫你處理這台電腦的人看。

## 回報結果

到本頁上方的 Issues，按 New issue，選回報檢查結果。
照表單用選的就好，不需要貼任何畫面文字，也不要上傳檔案。
那裡是公開的，所有人都看得到，需要 GitHub 帳號。不想註冊帳號就不用回報，把結果給身邊懂電腦的人看就好。

## 授權

MIT，全文見 [LICENSE](LICENSE)。按現狀提供，不附任何保證。

---

# Tax notice phishing RAT: self-rescue kit

Released: 2026-12-31
Platform: Windows

## What this is

In late December 2026 an archive posing as a tax audit notice spread over LINE in Taiwan. It carries a remote access trojan.
This kit checks whether a Windows PC is infected with this specific malware and removes the parts it recognises.
Free and open source.
This kit has cleaned two really infected Windows 11 PCs, confirmed after restart (2026-12-30, with an earlier revision).
The current version, revised since then, has not been tested on a really infected PC, only with dummy artifacts on one clean Windows 11 ARM64 test laptop.

## Timeline in Taiwan

| When (Taiwan time) | What happened |
|---|---|
| 2026-12-28 morning | The attacker registered the command and control domain |
| 2026-12-28 | The tax notice archive started spreading over LINE and PCs began to be infected |
| 2026-12-29 | LINE accounts on infected PCs started forwarding the same file to their contacts |
| 2026-12-29 | Media and fact checking groups started issuing warnings |
| 2026-12-29 | A second lure appeared, named as a list of people under disciplinary inspection |
| 2026-12-30 | Accounts on infected PCs were still mass sending to their contacts |
| 2026-12-31 | This kit was released |

The domain registration, the infections and the account abuse all happened within a few days.
These dates come from public data and from what we saw. The campaign may have started earlier.

## How to use

Administrator rights are required; without them many places cannot be read.
Checking reads system settings, scheduled tasks, services, startup entries and files in a few fixed folders. It does not change them and only writes its report inside the kit folder. Only cleaning, after you type Y, changes the PC.

1. Get the kit first. Safest: download it on another, clean PC and bring it over on a USB stick. If it is already on this PC that is fine too; make sure it came from this project page.
2. Once you have it, unplug the network cable and turn off WiFi.
3. Extract the whole archive to a simple place (the desktop, for example); the folder name should not contain `%` or `&`. Double click `START.cmd`.
4. Windows asks whether to allow this app to make changes to your device. Choose Yes.
   If it asks for a password, you are not using an administrator account. Enter the administrator password or ask whoever manages the PC.
   If you choose No, the kit does nothing. Double click `START.cmd` again to retry.
5. It checks first and changes nothing. When it recognises items of this malware it lists them one by one and asks; it cleans only if you type Y.
   Nothing that is not on the list is removed. Each item is backed up before it is removed, and an item whose backup fails stays (exception: the key files and the decrypted chat database are removed without a backup, see the technical notes).
   If the screen says 找到以下跡象： (the following signs were found) but the tool does not ask whether to clean, it cannot remove them automatically. Follow the instructions on screen.
   If the screen says 有些地方看起來不尋常，但不足以判斷是這隻木馬，本工具不會自動處理 (some things look unusual but not enough to say it is this malware), nothing is changed. Ask someone who knows computers.
6. After cleaning choose Restart from the power button in the Start menu (not Shut down and power on), keep the network unplugged, run `START.cmd` again and choose Yes again.
7. Only when the second run finds nothing is the known part removed.

If a blue window says Windows protected your PC: first think about where the file came from. Only if you downloaded it from this project page, choose More info, then Run anyway. Do not run a copy somebody sent you by LINE or mail.
Windows often shows this for programs downloaded from the internet. It does not mean the file is malicious, and it does not mean it is safe.
The interface is Traditional Chinese. On other Windows display languages the text may show as boxes or question marks.

Short plain text guide (English, then Traditional Chinese): `READ_ME_FIRST.txt`
Full tutorial with troubleshooting (Traditional Chinese): [HOW_TO_USE.html](HOW_TO_USE.html)

## After cleaning, always do this

1. On your phone, log out every PC from LINE, then change the LINE password. This is the most urgent step: if the login token was stolen it may stay valid for about a week, and cleaning the PC does not revoke it.
2. Change every password that was typed on this PC, from another device. Online banking first.
3. Tell your LINE contacts not to open the file you sent.
4. Reinstalling Windows is still recommended on a PC that had this malware, even more so if it was used for online banking or digital certificates. If the malware had administrator rights, the attacker may have done things this kit cannot see.

## Know this first

- It only recognises this one malware. It is not an antivirus.
- A result of nothing found does not mean the PC is safe.
- This kit has cleaned two really infected Windows 11 PCs, confirmed after restart (2026-12-30, with an earlier revision).
- The current version has not been tested on a really infected PC, only with dummy artifacts on one clean Windows 11 ARM64 test laptop. Full list: Known limitations at the end.
- The kit itself does not connect to the internet, does not upload anything, and does not switch on Defender cloud reporting or sample submission. When a file in a cloud synced folder (such as OneDrive) is read, Windows may download it on its own; the kit does not start that.
- The kit creates `report_` (every check) and `evidence_` (cleaning or backup) folders. A report holds the computer name and file paths; `evidence_` can hold real malware, passwords and private conversations. Do not post them publicly. If you need help, show them only to someone you trust who is actually handling this PC.

## Reporting results

Open Issues at the top of this page, choose New issue, then the result report form (in Traditional Chinese, mostly dropdowns).
Do not paste screen output and do not attach files.
Issues are public and need a GitHub account. If you do not want one, you do not have to report; just show the result to someone near you who knows computers.

## License

MIT, see [LICENSE](LICENSE). Provided as is, without warranty.

---

# 技術說明（給資訊人員）

這是一套事件處理工具，只認得下面描述的這一支木馬家族裡看過的兩個版本。它不是防毒軟體，也不能取代專業的資安事件處理。文末另有英文技術摘要（English technical summary at the end）。

動手前：

1. **先把工具拿到手，再拔網路線、關 WiFi。** 對方可以遠端下指令。
2. **不要開** Process Explorer、Autoruns、TCPView、Process Hacker、Process Monitor。分析顯示木馬有偵測這類工具並讓電腦藍屏的功能，開了可能會藍屏。
3. **不要先讓防毒掃除。** 先備份證據。
4. 清除前先看[可能誤判的情況](#可能誤判的情況)。

## 這是什麼惡意程式

假冒稅務審查通告的釣魚攻擊。看過的誘餌檔名：`2027年最新稅務審查通告查閱，請電腦查閲.zip`，以及 `2027年最新稅務審查通告，請電腦查閲.img`。

感染過程：

1. 收件人解開壓縮檔，裡面是光碟映像檔（`.img`）。
2. 映像檔裡的執行檔是有合法數位簽章的 Rainmeter SkinInstaller，它會載入同一資料夾裡的惡意 `Rainmeter.dll`（DLL 側載）。
3. 惡意 DLL 解開 `Rainmeter.bin`，裡面的遠端控制木馬（RAT）只在記憶體中執行。
4. 在 `C:\ProgramData\Microsoft OneDrive\setup\` 放檔案、建立開機排程、把 `C:\ProgramData` 加進 Defender 排除清單。
5. 對方之後可能**手動**投放第二階段：註冊一個服務 `TSMgrSvc` 和一個啟動項 `TSHost`（濫用有簽章的合法程式），並在 `plugins\` 子資料夾放側錄元件。
6. 另有一套操作 LINE 的工具（LineTraitor）放在使用者的暫存資料夾。木馬本體的程式碼裡沒有找到操作 LINE 的部分，這套是另外投放的。依它自己的記錄，它讀取 LINE 的金鑰、把整個聊天資料庫解成明文（`*.edb.decrypted`），已知案例中受害者的帳號被用來向聯絡人廣發檔案。

靜態分析看到的木馬功能包含：螢幕畫面、遠端指令、檔案傳輸、鍵盤側錄與剪貼簿、服務與登錄檔操作、封鎖網路連線、打包 Telegram 資料。這些是從程式內容判讀，沒有在執行中觀察。

完整指標見 [IOC.md](IOC.md)。

## 檔案清單

| 檔案 | 用途 | 會不會改電腦 |
|---|---|---|
| `START.cmd` | 一般使用者的單一入口（中文畫面）。先檢查並列出清單，輸入 Y 才清除 | 輸入 Y 才會 |
| `HOW_TO_USE.html` | 一頁教學 | |
| `使用說明.txt` | 純文字版的簡短教學，用記事本就能開 | |
| `READ_ME_FIRST.txt` | 同一份簡短教學的英文加中文版。檔名是英文，解壓縮後中文檔名變亂碼時看這份 | |
| `advanced\0_check_only.cmd` | 只檢查，另外用雜湊找已知的惡意檔案 | 不會 |
| `advanced\1_backup_only.cmd` | 只把認得的木馬項目備份一份 | 不會 |
| `advanced\2_backup_and_clean.cmd` | 逐項備份再清除。**不會再問一次**，執行就是同意 | **有認得的項目時會** |
| `advanced\*.ps1` | 上面各 `.cmd` 呼叫的本體；`common.ps1` 是檢查與清除共用的判斷規則 | |
| `IOC.md` | 入侵指標 | |
| `LICENSE` | MIT 授權全文 | |
| `SHA256SUMS.txt` | 各檔案雜湊。跟工具放在一起，只有這份檔本身來源可信時，比對才有意義 | |

`SHA256SUMS.txt` 只涵蓋本套工具的檔案，不含 `.github` 資料夾。那裡放的是 GitHub 回報表單，不屬於工具本體。

`advanced` 裡的 `.cmd` 要按右鍵選以系統管理員身分執行。

## 使用步驟（進階）

1. 工具到手後拔網路線。
2. `0_check_only.cmd`。先出現 `QUICK RESULT`，之後的檔案搜尋視檔案數量，幾分鐘到半小時。
3. 核對 `report.txt`，再跑 `2_backup_and_clean.cmd`。如果停止服務的瞬間藍屏，網路繼續拔著重開機再跑一次。
4. **重新啟動**（不是關機再開），再跑一次 `2_backup_and_clean.cmd`，直到 `FOUND: no item this cleaner handles`。這一行不代表整台電腦沒事。清除後幾秒側錄檔又被記憶體裡的木馬寫出來，在實際案例出現過，再清一次、再重開即可。排程、服務或啟動項又出現就考慮重灌。
5. 再跑一次 `0_check_only.cmd`，把標 `MATCH` 的檔案手動刪除。清除程式不會刪這些檔。只有雜湊和已知檔案相同才會標 `MATCH`，其他誘餌檔要自己找。

`check_readonly.ps1` 的參數：`-Quick` 略過檔案搜尋；`-FullDisk` 搜尋所有固定磁碟；`-Forensic` 見下一節。

## 報告裡有什麼

**預設報告**只有這些：每一項指標的檢查結果（命中、沒有、讀不到）、命中項目本身的路徑與屬性（排程只寫名稱、工作檔路徑與執行動作；異常的 `svchost.exe` 只寫行程編號、父行程名與執行檔路徑。整份工作檔和完整命令列只有 `-Forensic` 會寫）、同一個位置裡工具不認得而留下的東西、兩個木馬網域有沒有出現在 DNS 快取和 hosts 檔（只寫有或沒有）、木馬已知會改的那幾個 Defender 值。讀不到的位置，預設一律只寫是哪一類、有幾項，名稱只有加 `-Forensic` 才寫。路徑裡可能帶有使用者名稱，報告資料夾的名稱帶有電腦名稱。

**加上 `-Forensic`** 才會另外寫給調查人員看的一般清單：整份 DNS 快取、使用者資料夾與暫存區執行的程式和完整命令列、對外連線、Windows 以外的服務、排程、開機啟動項與啟動資料夾、本機帳號與管理員群組、事件紀錄（服務安裝、新增帳號、清除紀錄、防火牆規則變更）、近兩年的根憑證、防火牆過濾器匯出、Defender 全部排除項與偵測紀錄、`Windows\Temp` 檔名、使用者資料夾的光碟映像檔、近期新增的程式類檔名、LINE 與 Telegram 資料夾時間。**這些是私人資料，給別人之前要自己先看過。** `START.cmd` 和 `0_check_only.cmd` 都不會加這個參數。用系統管理員身分的 PowerShell 執行：

`powershell -NoProfile -ExecutionPolicy Bypass -File advanced\check_readonly.ps1 -Forensic`

## 判定分級

檢查與清除用同一套判定（`advanced\common.ps1` 的 `Get-Findings`）。

### 認得的項目（強指標，只有這些會被刪）

每一項各自要有自己的證據。別的地方有中毒跡象，不會讓不認得的東西變成可以刪。

| 項目 | 怎樣才算認得 |
|---|---|
| 排程 | 名稱完全等於 `Google  Chrome App Help Viewer`（兩個空格）；或動作的執行檔位於惡意資料夾；或動作的執行檔名以 `P1MUS014029raw` 開頭（不限資料夾） |
| 服務 | 執行檔位於惡意資料夾。只有名稱相同不算 |
| 開機啟動項 | 執行檔位於惡意資料夾；或名稱是 `TSHost` 而且執行的正好是 `Server\Dashboard\XOR.Server.Dashboard.exe`（整個加引號或都不加引號） |
| 惡意資料夾裡的檔案 | 見下面六條，符合任一條 |
| LINE 工具 | `AppData\Local\Temp\LineTraitor\` 第一層的 `e2ee_keypack.json`、`edb_key.txt`、`LineTraitor.log` 至少一個不是空的時，這三個檔（夾裡其他檔名不算數）；不是空的 `LineTraitor_plugin.log` |
| 解開的聊天資料庫 | `AppData\Local\LINE\Data\db\` 裡同一組的 `*.edb.decrypted` 和它的 `-wal`、`-shm`、`-journal`，組裡至少一個不是空的時整組都列（包含組裡的空檔） |

惡意資料夾 `C:\ProgramData\Microsoft OneDrive\setup\` 裡的檔案，符合下面任一條才算認得：

1. SHA-256 與 [IOC.md](IOC.md) 的已知惡意檔案相同。被木馬借用的合法程式（SkinInstaller、`TSMgrSvc.exe`、`NSecRpter.exe`）單憑雜湊不算：同一個資料夾裡要有雜湊相符的惡意檔案，或符合下面第 2 到 4 條。單獨出現只列為弱指標。
2. 同一個資料夾裡 Rainmeter 側載組合齊全：`Rainmeter.dll`、`Rainmeter.bin`（或 `Rainmeter.bin.bak`）、載入它們的程式（`P1MUS*.exe`，或雜湊是已知 SkinInstaller 的任何檔名）。齊全時這幾個檔名算認得。
3. `plugins\` 裡第二階段組合齊全：`NSecRpter.exe`、`NvSmartMax64.dll`、`NvSmartMax64.bin`。
4. `TSMgrSvc.exe`，而且名稱是 `TSMgrSvc` 的服務執行的就是這個檔。
5. `.hlp` 檔，檔頭 1 MB 內找得到側錄欄位（`[PROCESS:`、`[USERID:`、`[TITLE:`、`[TIME:` 任一個）的編碼標記（UTF-16LE 每個位元組 XOR 0x62）。只找這個標記，不解出內容，也不檢查整個檔案。
6. 空的 `install.lock`，而且旁邊有符合第 1 到 4 條的檔案。

（執行檔位於惡意資料夾）指路徑文字在那裡面，而且從磁碟根逐層查沒有捷徑式連結（junction 或符號連結）。路徑上有連結或查不到時，那個服務、啟動項或排程不列為要刪，改列為需要人工確認；程式檔已經不在而路徑上沒有連結時照認。排程名稱完全相同、`P1MUS014029raw` 開頭、`TSHost` 固定值這三種認法不看資料夾，照認。`PROGRA~1` 這類短名會先向檔案系統查它實際是哪個資料夾（`PROGRA~1` 通常是 Program Files，不是 ProgramData）；查不到時不算命中，只提示請人看。

**雜湊命中**（只有 `0_check_only.cmd` 會做）：惡意檔案的雜湊相符會列為發現，但清除程式不做檔案搜尋，不會因為它動手，也不會刪那個檔，要自己照報告裡的路徑手動刪除。

### 警示（請人看，不會處理）

- 惡意資料夾裡有木馬用過的特定檔名（例如 `Rainmeter.dll`、`P1MUS*`、`TSMgrSvc.exe`），但不符合上面任何一條。可能是新版本，也可能是殘留。
- 父行程不是 `services.exe` 的 `svchost.exe`。它不是這隻木馬專屬的現象。
- `C:\Windows\System32\drivers\tp_數字.tmp` 檔，或名稱是 `tp_數字` 的服務。靜態分析顯示這隻木馬可能用這種名稱放驅動程式，但單看名稱不能確定是它。

### 弱指標（列出來，不會處理）

- 惡意資料夾裡有其他不認得的東西，包含單獨的 `*.cfg`、`*.hlp`、`install.lock`。
- 空的 `LineTraitor` 資料夾，或同名的空檔案。
- Defender 排除了惡意資料夾所在的位置；有預設動作是允許（6）。
- DNS 快取或 hosts 檔裡有木馬用過的網址（hosts 裡的也可能是有人為了封鎖加的）、只差空格的相似排程名稱、路徑上有捷徑式連結。
- 惡意資料夾裡單獨出現、雜湊相符的借用程式（`START.cmd` 也會列）。
- 只有完整的 `0_check_only.cmd` 會列：惡意資料夾以外的 SkinInstaller、不認得內容的 `Rainmeter.bin`。只有 `-Forensic` 會列：同名的防火牆過濾器。

只有警示或弱指標時，不問 Y、不清除、不改 Defender。

### 檢查不完整

位置讀不到、列不完、查詢失敗（含排程工作檔是空的、只有空白或解析失敗），結果是（檢查不完整），畫面會寫是哪一類，不會寫成沒有找到。下面幾種另外處理，不算不完整：路徑上的捷徑式連結不跟進去，列為需要人工確認的不尋常項目；短檔名查不到實際名稱時只提示請人看；完整檔案搜尋的例外位置見下一段。每支 `.cmd` 啟動前只檢查自己會用到的程式檔，缺少或是空檔就停下：`START.cmd` 檢查全部四支 `.ps1`，寫找不到工具檔案；`advanced\` 的三支各檢查 `common.ps1` 和自己那一支引擎（0 號是 `check_readonly.ps1`，1 號和 2 號是 `backup_and_clean.ps1`），寫 `NOT CHECKED, NOTHING CHANGED`。檔案不是空的但內容只剩空白時，這項檢查擋不住，請從 `START.cmd` 進入。`common.ps1` 損壞、沒有整份載入或被擋住時，直接顯示沒有檢查。包含 Defender 設定：電腦裝了別家防毒而讀不到 Defender 時，也會一直是檢查不完整，畫面會寫明是 Defender 那一項。

檔案搜尋有一個例外：捷徑式連結，以及健康的 Windows 平常也不讓管理員讀的幾個位置，只在報告寫略過幾處，不算不完整。這些位置是：`ProgramData\Microsoft` 底下的 `Windows\CapabilityAccessManager`、`Windows\SystemData`、`Windows Defender`、`Windows Defender Advanced Threat Protection`；`Program Files` 底下的 `WindowsApps`、`Windows Defender Advanced Threat Protection`；`Windows\System32` 底下的 `config`、`LogFiles`、`WebThreatDefSvc`；`Windows\ServiceProfiles`、`Windows\CSC`；各磁碟的 `System Volume Information`。惡意資料夾和它的上層讀不到，一定算不完整。

## 清除會改什麼

只動上面認得的項目。每一項的順序是：

1. 備份。備份失敗，那一項不刪，其他項目照做。
2. 重新讀一次，跟列出清單時的內容比對（檔案比大小與 SHA-256，服務比執行檔路徑，啟動項比整個值，排程比整個工作檔）。不一樣就不刪，寫明原因。用 `START.cmd` 時比對的是你輸入 Y 之前看到的那份清單，之後才出現的東西也不刪。
3. 刪除。被佔用刪不掉的檔案不刪，畫面寫（被鎖住，重新啟動後再跑一次）。

| 項目 | 備份 | 動作 |
|---|---|---|
| 排程 | 工作檔副本 | 結束並刪除。刪除指令失敗一律記為失敗 |
| 服務 | 登錄匯出 | 停用、停止、刪除 |
| 開機啟動項 | 文字檔 | 只刪那一個值 |
| 惡意資料夾裡認得的檔案 | 副本，檔名加 `.vir` | 刪除。資料夾本身保留，`plugins\` 清空後移除 |
| `LineTraitor.log`、`LineTraitor_plugin.log` | 副本 | 刪除 |
| `e2ee_keypack.json`、`edb_key.txt`、`*.edb.decrypted` | **不備份**，避免金鑰和明文聊天多一份 | 直接刪除。需要留給警方鑑識的話先不要清除 |
| Defender 排除項 | 文字檔 | 見下 |
| Defender 預設動作 | 文字檔 | 見下 |

Defender 只還原符合木馬做法的設定，而且要同時有上面其他認得的項目才會動：

- 指向惡意資料夾（或裡面）的排除項：移除。
- `C:\ProgramData` 的排除項：這隻木馬已知會加，但管理員也可能自己加。只有雲端回報（`MAPSReporting=0`）和自動送出樣本（`SubmitSamplesConsent=2`）同時是木馬設的值時才移除，否則只列出。
- 低、中、高、嚴重四個威脅等級的預設動作全部是允許（6）：改回 Windows 預設。只有部分是允許，或不明威脅那一項是允許，只列出。
- 雲端回報、自動送出樣本、即時防護和其他排除項：**不改**。前兩項是關閉時會提醒你自己決定。

清除後會再檢查一次，還在或又出現的項目會記為失敗。

不會做：不強制結束程式；不刪帳號、驅動、`C:\Windows\Temp` 檔案、防火牆規則；不刪其他位置的誘餌檔；不解讀側錄檔；不碰 LINE 的 `.edb`、`.edb-wal`、`.edb-shm`；不穿過捷徑式連結。惡意資料夾本身或它的上層是連結時，整個資料夾不讀不動；資料夾裡面的連結不跟進去，只列出來，路徑經過它的服務、啟動項與排程不列為要刪（例外：排程名稱完全相同、程式名是木馬已知檔名開頭、`TSHost` 固定值這三種照認，因為刪的是啟動項本身）；某個使用者的 LINE 路徑有連結時，該使用者的 LINE 項目不讀不動。

## 可能誤判的情況

- **惡意資料夾**是 OneDrive 的正常資料夾。裡面不認得的檔案一律不動，只列出來。
- **同名排程**：名稱和木馬的排程完全相同（兩個空格）就會列為要刪的項目，不看它執行什麼。清單會顯示它執行的程式，刪前有備份。
- **`TSMgrSvc`** 是被濫用的合法軟體。執行檔不在惡意資料夾的同名服務只提醒、不刪。
- **Defender 排除 `C:\ProgramData`**：如果管理員剛好也自己關了雲端回報和自動送出樣本，工具分不出來，會列進清單。不想改就不要輸入 Y。

刪錯時 `evidence_` 資料夾有備份。副本檔名是編號加原檔名再加 `.vir`（例如 `001_名稱.vir`），`manifest.csv` 記錄每個副本原本的完整路徑，放回去時要改回原名。排程的副本是工作檔，要用工作排程器匯入；服務是登錄匯出檔（`.reg.vir`）。開機啟動項與 Defender 只有文字紀錄，要手動照紀錄設回。金鑰檔與解開的資料庫沒有備份。

## 產出的資料夾

| 資料夾或檔案 | 什麼時候產生 | 內容 |
|---|---|---|
| `report_電腦名稱_時間` | 每次檢查 | 見[報告裡有什麼](#報告裡有什麼) |
| `evidence_電腦名稱_時間` | 按 Y 清除，或執行 `1_backup_only.cmd`、`2_backup_and_clean.cmd` | 要刪的項目的備份：惡意檔案、**鍵盤側錄檔（可能含密碼與對話）**、LINE 工具記錄（可能含資料庫密碼）、排程、登錄匯出、Defender 原本的值，以及動作紀錄 |
| `state_電腦名稱.json` | 用 `START.cmd` 清除過之後 | 上次清除時間，用來判斷清除後有沒有重開機 |

`START.cmd` 執行中另外會在系統暫存區寫用完即刪的結果檔和同意清單。

## 已知限制

沒測過的：

- 真木馬實機沒有用這一版測過。兩台真實中毒的 Windows 11 電腦上清除成功，用的是**較早版本**腳本。
- Windows 10 沒測過。Intel 或 AMD 處理器（x64）的實機也沒測過。這一版只在一台乾淨的 Windows 11 ARM64 測試筆電用假物測過，32 位元啟動的轉向是用它的 x86 模擬驗的。
- Defender 的變更只用模擬指令測過，沒有動過真的設定。
- 真的使用者帳戶控制視窗，這一版沒看過（較早的版本在一台繁體中文 Windows 11 上看過正常）。從網路下載後的 Windows 安全警告畫面沒看過。
- 只做過靜態分析，作者沒有執行過樣本。

做不到或不處理的：

- 資料夾名稱含 `%變數%` 或 `&` 時，點 `START.cmd` 可能沒反應。請解壓到簡單的路徑。
- 不偵測這一隻以外的東西。對方遠端操作期間放在其他位置的東西看不到，新版本可能換名稱、路徑、網域。
- 木馬拿過系統管理員權限的電腦，清完仍建議重灌。
- 惡意檔案的指紋只有 [IOC.md](IOC.md) 列的那幾個。
- 沒有登入的其他使用者，他們的開機啟動登錄檔沒有載入，不檢查。
- 直接用 32 位元 PowerShell 執行腳本會被拒絕並說明沒有檢查。從 32 位元程式點 `.cmd` 會自動改用 64 位元的系統程式。
- 路徑寫成 `\\.\C:\`、網路路徑（UNC）、沒有磁碟代號、`\SystemRoot\..\` 這些少見寫法，或某一段以點或空格結尾（例如 `setup.`）時不算命中（漏抓，不會誤刪）。
- 只在參數或工作目錄裡提到惡意資料夾的開機項目（例如用 `cmd /c` 包一層）不算命中，只提示。
- 惡意資料夾裡 1024 位元組以內、名稱是 `refcount.ini` 的檔案當作 OneDrive 自己的，不檢查內容。NTFS 替代資料流不檢查。
- 側載組合是整組認的。同組的其他檔已經刪掉（例如某個檔被鎖住，下一次只剩它），剩下的是雜湊不在清單上的檔時變成警示，剩下的是借用的合法程式時變成弱指標，都不會自動刪。
- 工具自己的程式檔缺少或是空檔，或 `common.ps1` 沒有整份載入、被防毒擋掉時，會說明沒有檢查或找不到工具檔案。工具檔被改成還能執行的其他內容，不在保證內。
- 藏身資料夾（這本來是 OneDrive 的正常資料夾）裡的 Rainmeter 組合、`plugins\` 三件、`TSMgrSvc.exe` 加同名服務，是用檔名、位置與組合認定，沒有驗證檔案內容。理論上，內容無害但名稱與組合完全相同的檔也會被列為要刪（刪前有備份）。
- 完整掃描可能命中工具自己 `evidence_` 資料夾裡的備份檔（`.vir`），那不是復發。
- `%SystemRoot%` 環境變數被改掉的電腦不在保證內。
- 清單只能整份同意或不同意，不能逐項挑。
- 更新後的木馬設定檔（`*.cfg`）格式沒有可靠的辨認方法，只列出不刪。
- 側錄檔會一直變大。列清單後它又被寫入時，那一項這次不刪，重開機後再跑一次。
- LINE 資料若被移到非預設位置不會被找到。暫存資料夾搬過家（路徑上有連結）的電腦，會一直看到需要人工確認。
- `%LOCALAPPDATA%\Temp\IDC*.tmp\[1]bdeunlock.exe`（見 [IOC.md](IOC.md) 的提權痕跡）不檢查也不刪。
- 刪除前比對完到真的刪除之間有極短空檔。
- `0_check_only.cmd` 會開啟大小符合的檔算雜湊，OneDrive 只存在雲端的檔可能因此被 Windows 下載。這一點沒有實測。`START.cmd` 不做這個搜尋。
- 檔案搜尋只找使用者資料夾、`ProgramData`、`Program Files`、`Windows\Temp` 與各磁碟前兩層；`-FullDisk` 可搜尋整顆。上面沒列到的受保護資料夾會讓結果變成檢查不完整，健康的電腦也可能遇到。
- 已經有系統管理員權限、專門針對本工具造假的對手，不在防範範圍內。

## 清完之後

改密碼（用乾淨裝置）；手機 LINE 登出其他裝置並改密碼，通知好友別開檔；建議重灌；檢查陌生管理員帳號與 Guest；防火牆封鎖 `gfhfbvjyewsd[.]cn` 與 `pakihjaknmcbag[.]cn`（TCP 8443）。這隻木馬是 Windows 程式，不會在手機與 Mac 上執行，但 LINE 帳號仍可能受影響。

## 免責聲明

本工具按現狀提供，不附任何明示或默示的保證。作者不保證它能偵測或清除所有感染，也不保證不會造成資料遺失或系統異常。是否執行、執行後的任何結果，由使用者自行承擔。檢查結果沒有找到指標，不代表電腦是安全的。重要系統請找專業人員處理。

## 授權

本套工具採用 MIT 授權，全文見 [LICENSE](LICENSE)。[IOC.md](IOC.md) 的指標內容可自由轉載。

---

# English technical summary

Incident response kit for one Windows malware campaign that uses a fake tax audit notice as the lure (signed Rainmeter host, malicious `Rainmeter.dll`, in-memory RAT, plus a separately dropped LINE abuse tool called LineTraitor). Not an antivirus.

**Usage.** Get the kit first, then unplug the network, extract everything, double click `START.cmd` (Traditional Chinese interface). It checks, lists what it would remove, and cleans only if you type Y. Use Restart, then run it again. Expert entry points are in `advanced/`; `2_backup_and_clean.cmd` does not ask again.

**What is recognised, and therefore removable.** Every item needs its own evidence; a strong indicator elsewhere never makes an unrecognised item removable. Tasks: the exact name, or a program inside the malware folder, or a program whose name begins with `P1MUS014029raw`. Services and Run values: program inside the malware folder. "Inside the folder" also requires that no junction or symbolic link sits on the path; with a link, or when the path cannot be checked, the entry is listed for a person and not removed. Also `TSHost` starting exactly `Server\Dashboard\XOR.Server.Dashboard.exe`. The exact task name, the `P1MUS014029raw` program name and the fixed `TSHost` value do not depend on the folder: they are still recognised when a link sits on a path, because what gets removed is the startup entry itself. Files in `%ProgramData%\Microsoft OneDrive\setup\`: the SHA-256 of a known malicious file (a borrowed legitimate program needs such a file in the same folder, or one of the following rules; alone it is only listed); the complete Rainmeter set in one folder; the complete second-stage set in `plugins\`; `TSMgrSvc.exe` started by the service of that name; a `.hlp` file with an encoded key log field name in its first 1 MB; an empty `install.lock` next to one of the former. LINE tool: its two key files and its log in the `LineTraitor` folder when at least one of those three names is not empty; a non-empty `LineTraitor_plugin.log`; `*.edb.decrypted` sets (the file with its `-wal`, `-shm`, `-journal`) where at least one is not empty.

**Listed but never touched.** Warning signs: a name this malware uses in that folder with unrecognised content, an `svchost.exe` whose parent is not `services.exe`, a `drivers\tp_<number>.tmp` file or a `tp_<number>` service (a name this malware can use, which alone proves nothing). Weak signs: anything else in that folder, empty files or folders with LineTraitor names, Defender exclusions and Allow actions that do not match the malware's pattern, a C2 domain in the DNS cache or hosts file, a similar task name, links on a path. With only these, nothing is asked and nothing is changed.

**Per item.** Copy, read again and compare with what was listed before Y, remove. A failed copy or any difference keeps that one item and says so; items that appear after the list was shown are kept too. The two LineTraitor key files and `*.edb.decrypted` are removed **without** a copy. Original LINE `.edb`, `-wal` and `-shm` files are never touched. No process is force closed. A file that is in use is not removed and is reported as locked; restart and run again.

**Defender.** Only together with another recognised item: an exclusion of the malware folder is removed; an exclusion of `C:\ProgramData` only when `MAPSReporting=0` and `SubmitSamplesConsent=2` are also set as the malware does; default actions are reset only when Low, Moderate, High and Severe are all Allow (6). Cloud reporting, sample submission, real-time protection and other exclusions are never changed.

**Incomplete.** A place that cannot be read, listed or queried (including a task file that is empty, blank or cannot be parsed) makes the result incomplete, never "nothing found". Handled differently: links on a path are not followed and are listed for a person; a short file name that cannot be resolved is only noted; the full file search skips the places Windows itself keeps closed. That includes Defender settings on a PC where another antivirus replaced Defender.

**Report.** The normal report holds only the result of each check and the matching items. Places that could not be read are given only as category and number; their names are written only with `-Forensic`. Without `-Forensic` a task hit shows name, path and actions only, and an odd `svchost.exe` shows process id, parent name and program path only. `check_readonly.ps1 -Forensic` adds the whole task file, full command lines and general lists (DNS cache, processes with command lines, connections, services, tasks, startup entries, accounts, event logs, certificates, firewall, file names in user folders). That is private data: read it before you give it to anyone. No `.cmd` file uses this switch.

**Network.** The kit does not connect to the internet or upload anything. When a file in a cloud synced folder (such as OneDrive) is read, Windows may download it on its own; the kit does not start that. `0_check_only.cmd` opens files whose size matches in order to hash them, so a OneDrive file that exists only in the cloud may get downloaded by Windows (not tested). `START.cmd` does not run that search.

**Known limitations.** This version was tested only with dummy artifacts on one clean Windows 11 ARM64 laptop, with Defender changes simulated. Not tested: real malware with this version (earlier revisions cleaned two really infected Windows 11 PCs), Windows 10, Intel/AMD x64 hardware (redirection from 32-bit programs was only verified with x86 emulation on ARM64), the real UAC and SmartScreen windows. Each `.cmd` checks only the `.ps1` files it uses and stops with a message if one is missing or empty (`START.cmd` checks all four; the three in `advanced\` check `common.ps1` plus their own engine). A file that is not empty but holds only blank lines is not caught by this check; if `common.ps1` is damaged, not loaded to the end or blocked, it says nothing was checked. A tool file changed into something else that still runs is not covered. Inside the OneDrive `setup` folder (a normal OneDrive folder, not one only the malware uses) the Rainmeter set, the second-stage set and `TSMgrSvc.exe` with its service are recognised by file name, place and combination, not by content, so harmless files with exactly those names in exactly that combination would also be listed for removal (they are copied first). A set is recognised as a whole: if only part of it could be removed because the rest was locked, what remains after the restart may no longer be recognised. A full scan may match the kit's own `.vir` copies in `evidence_`; that is not a reinfection. PCs where the `%SystemRoot%` variable was altered are not covered. The list can only be accepted or refused as a whole. `START.cmd` may do nothing if the folder name contains `%variable%` or `&`. User registry hives that are not loaded are not checked. An attacker who already has administrator rights and targets this kit is out of scope. Reinstalling is still recommended after an infection with administrator rights.

**No warranty.** Provided as is. You run it at your own risk.

**License.** MIT, see `LICENSE`. The indicators in `IOC.md` may be freely reused.
