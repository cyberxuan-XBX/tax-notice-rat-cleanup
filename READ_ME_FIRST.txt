Tax notice phishing RAT: self-rescue kit    HOW TO USE
Released: 2026-12-31
Platform: Windows

This file is in English first, then Traditional Chinese.
The Chinese part is the same text as the file named in Chinese in this folder.

================================
1. What this is
================================
In late December 2026 an archive posing as a tax audit notice spread over LINE in Taiwan.
It carries a remote access trojan.
This kit checks whether a Windows PC is infected with this specific malware and removes the parts it recognises.
It only recognises this one malware. It is not an antivirus.

================================
2. Before you start
================================
1. Get the kit onto this PC first. Safest: download it on another, clean PC and bring it over on a USB stick.
   If it is already on this PC that is fine too; make sure it came from this project's GitHub page.
   Do not use a copy somebody sent you by LINE or mail.
2. Then unplug the network cable and turn off WiFi at once. The attacker can control an infected PC remotely.
3. Do not restart first. Do not run an antivirus scan first.
4. Do not open Process Explorer, Autoruns, TCPView or similar tools. Analysis shows the malware can detect such tools
   and crash the PC with a blue screen, so opening one may do that.

================================
3. How to use
================================
Administrator rights are required.
The screen text is Traditional Chinese. The Chinese wording you will see is given below.

1. Extract the whole archive to a simple place such as the desktop. The folder name should not contain % or &.
   Do not run anything from inside the archive.
2. Double click START.cmd.
3. Windows asks whether to allow this app to make changes to your device. Choose Yes.
   If it asks for a password, you are not using an administrator account.
   Enter the administrator password or ask whoever manages the PC.
   If you choose No, the kit does nothing. Double click START.cmd again to retry.
4. Wait for the check, usually a few minutes depending on the PC. A screen that does not move is normal.
   This step changes nothing and only writes a report.
5. Read the result:
   沒有找到這隻木馬的已知痕跡  = nothing found. Press Enter to finish.
   找到以下跡象                = something found. The items it would remove are listed one by one. Read the list, then
                                 type Y and press Enter to clean. Anything else leaves the PC untouched.
                                 If it does not ask, it cannot remove them: follow the instructions on screen.
   有些地方看起來不尋常，但不足以判斷是這隻木馬，本工具不會自動處理
                               = unusual, but not enough to say it is this malware. Nothing is changed.
                                 Ask someone who knows computers.
6. After cleaning choose Restart from the power button in the Start menu. Do not use Shut down and power on.
   Keep the network unplugged.
7. After the restart double click START.cmd again and choose Yes again.
8. Only when the second run says nothing found is the known part removed.

If a blue window says Windows protected your PC:
first think about where the file came from. Only if you downloaded it from this project's GitHub page,
choose More info, then Run anyway. If you are not sure, close the window.
Windows often shows this for programs downloaded from the internet. It does not mean the file is malicious,
and it does not mean it is safe.

================================
4. After cleaning, always do this
================================
1. On your phone open LINE, log out every PC in Settings, then change the LINE password.
   This is the most urgent step. If the login token was stolen it may stay valid for about a week,
   and cleaning the PC does not revoke it.
2. Change every password that was typed on this PC, from another phone or PC. Online banking first.
3. Tell your LINE contacts not to open files you sent recently.
4. Reinstalling Windows is still recommended on a PC that had this malware, even more so if it was used for online
   banking or digital certificates. Ask your bank to check for unusual transactions.

================================
5. When something goes wrong
================================
Nothing happens, or the window flashes and disappears
    Make sure the whole archive was extracted. Move the folder to the desktop, give it a simple English name, try again.
    If it still does not start, antivirus may be blocking it: ask someone who knows computers.
這次是用 32 位元的程式啟動的，看不到完整的系統，所以沒有檢查，不能當作沒事
    = started from a 32-bit program, which cannot see the whole system, so nothing was checked.
      Do not start it from the window of an unzip program. Open the tool folder in File Explorer and double click START.cmd.
有些位置讀不到，檢查不完整，不能當作沒事
    = some places could not be read; the screen lists which. If it is only the Defender settings and you do use another
      antivirus, everything else was checked. Otherwise show the result to someone who knows computers.
有些項目沒有清掉，不能當作處理完畢
    = some items were not removed. Restart, run it again and read the new list. If it is the same, stay offline and get help.
沒有清除任何東西，因為備份沒有成功
    = nothing was removed because the backup failed. Usually low disk space, a locked file or antivirus. Fix that, run again.
沒有清除任何東西，因為清除前再看一次時，項目和剛才列的不一樣了
    = nothing was removed because the items had changed since the list was shown. Run START.cmd again and read the new list.
列出的項目清掉了，但還有工具不會處理或沒檢查到的部分，不能當作處理完畢
    = the listed items are gone, but something remains that the kit does not handle or could not check.
      Restart and check again, then get help with the rest.
檢查沒有正常跑完，不能當作沒事
清除程式沒有正常跑完，不能當作已清除
    = the check or the cleaning did not finish. Stay offline, restart and run it again. If it is the same, get help.
這些項目本工具沒辦法自動清除
    = the kit cannot remove these automatically. Restart and check again. If they are still there, get help.
自動啟動的項目又出現了
    = the startup entries came back after a restart. Consider reinstalling Windows.

================================
6. Know this first
================================
1. A result of nothing found does not mean the PC is safe.
2. This kit has cleaned two really infected Windows 11 PCs, confirmed after restart (2026-12-30, with an earlier revision).
3. The current version has not been tested on a really infected PC, only with dummy artifacts on one clean Windows 11
   ARM64 test laptop. Windows 10 and PCs with Intel or AMD processors are untested.
4. Only the items on the list are removed. Anything not recognised stays. Each item is backed up first, and an item whose
   backup fails stays. Exception: the key files of the data stealing tool and the decrypted chat database are removed
   without a backup.
5. An item that is different from what was shown before you typed Y stays, and you are asked to run the kit again.
6. No program is force closed. Tasks on the list are ended and removed, services on the list are stopped and removed.
7. A file that is in use is not removed. The screen says 被鎖住，重新啟動後再跑一次 (locked, restart and run again),
   so always check again after the restart.
8. The kit creates folders starting with report and evidence inside its own folder.
   A report folder is created by every check: results, computer name and file paths.
   An evidence folder is created by cleaning or backup. It can hold real malware, passwords and private conversations.
   Do not post them publicly. If you need help, show them only to someone you trust who is actually handling this PC.
   Do not rename or open the malware files inside.
9. The kit itself does not connect to the internet, does not upload anything, and does not switch on Defender cloud
   reporting or sample submission. When a file in a cloud synced folder (such as OneDrive) is read, Windows may
   download it on its own; the kit does not start that.
10. The full list of limitations is in README.md.

================================
7. Other files
================================
START.cmd          The only file most people need.
HOW_TO_USE.html    Detailed tutorial in Traditional Chinese. Open it in a browser.
README.md          Technical notes for IT staff, Chinese and English.
IOC.md             Indicators of compromise for IT staff.
advanced folder    Expert scripts for IT staff, English output.
SHA256SUMS.txt     Hash of every file. It travels with the kit, so comparing only means something if this file itself
                   came from a trustworthy source.
LICENSE            License terms (MIT).

================================
8. Reporting results or problems
================================
Open Issues at the top of this project's GitHub page, choose New issue and fill in the form.
The forms are in Traditional Chinese and are mostly dropdowns.
Issues are public and need a GitHub account. Do not paste screen output and do not attach files.
If you do not want an account, you do not have to report. Show the result to someone near you who knows computers.

Provided as is, without warranty. You use it at your own risk.

================================================================
以下是繁體中文版
================================================================

稅務通告釣魚木馬 自救包　使用說明
發布日期：2026-12-31
適用系統：Windows

================================
一、這是什麼
================================
2026 年 12 月底，LINE 上流傳一個假冒稅務審查通告的壓縮檔，裡面是遠端控制木馬。
這個自救包可以檢查 Windows 電腦有沒有中這一隻，並把認得的部分清掉。
它只認得這一隻木馬，不是防毒軟體。

================================
二、動手前
================================
1. 先把工具拿到這台電腦上。最安全的是用另一台乾淨的電腦下載，再用隨身碟帶過來。
   已經下載在這台也可以，確認是從本專案的 GitHub 頁面下載的。
   別人用 LINE 或信件傳給你的，不要用。
2. 工具到手後，馬上拔網路線，關 WiFi。對方可以遠端操作中毒的電腦。
3. 不要先重開機，不要先跑防毒。
4. 不要開 Process Explorer、Autoruns、TCPView 這類進階檢查工具。分析顯示木馬有偵測這類工具並讓電腦藍屏的功能，開了可能會藍屏。

================================
三、怎麼用
================================
需要系統管理員權限。

1. 把壓縮檔整包解壓縮到簡單的位置，例如桌面。資料夾名稱不要有 % 或 & 符號。
   不要直接在壓縮檔裡面點。
2. 點兩下 START.cmd。
3. Windows 會跳出視窗，問你是否允許這個應用程式變更你的裝置。按（是）。
   如果它要你輸入密碼，表示你用的不是系統管理員帳號。請輸入管理員密碼，或請管電腦的人來按。
   按了（否）也沒關係，工具什麼都不會做，再點兩下 START.cmd 重來。
4. 等它檢查，通常幾分鐘，依電腦而定。畫面不動是正常的。這一步不會改電腦，只寫一份報告。
5. 看結果：
   寫（沒有找到這隻木馬的已知痕跡），按 Enter 結束。
   寫（找到以下跡象），下面會一項一項列出要刪的東西。看完要清除，才輸入 Y 再按 Enter。
   輸入別的都不會動電腦。如果它沒有問，表示它沒辦法自動清，照畫面指示做。
   寫（有些地方看起來不尋常，但不足以判斷是這隻木馬，本工具不會自動處理），
   工具不會改任何東西。請找懂電腦的人確認。
6. 清除後，從開始功能表按電源，選（重新啟動）。不要用關機再開。網路繼續拔著。
7. 重新啟動後，再點兩下 START.cmd，同樣按（是）。
8. 第二次寫沒有找到，已知的部分才算清掉。

如果一開始跳出藍色視窗寫（Windows 已保護您的電腦）：
先想一下這個檔是從哪裡下載的。確定是從本專案的 GitHub 頁面下載的，
才按（其他資訊），再按（仍要執行）。不確定就關掉。
Windows 對網路下載的程式常會這樣提醒，跳出來不代表有毒，也不代表安全。

================================
四、清完一定要做
================================
1. 用手機打開 LINE，到設定把登入中的電腦全部登出，再改 LINE 密碼。
   這步最急。登入憑證如果被拿走，大約一週內可能仍然有效，清電腦收不回來。
2. 這台電腦打過的密碼，用別的手機或電腦全部改掉。網路銀行優先。
3. 通知 LINE 好友，最近收到你傳的檔案不要打開。
4. 中過這隻木馬的電腦，清完仍建議重灌。用過網路銀行或憑證的更應該，並請銀行確認有沒有異常交易。

================================
五、出問題怎麼辦
================================
點了沒反應，或視窗一閃就不見
   確認整包都解壓縮了。把資料夾搬到桌面，改成簡單的英文名稱，再點一次。
   還是不行，可能被防毒擋住，找懂電腦的人看。

（這次是用 32 位元的程式啟動的，看不到完整的系統，所以沒有檢查，不能當作沒事）
   不要從解壓縮軟體的視窗裡點。用檔案總管開啟工具資料夾，再點兩下 START.cmd。

（有些位置讀不到，檢查不完整，不能當作沒事）
   看畫面列的是哪一項。只有 Defender 設定那一項，而且你確實裝了別家防毒，
   表示其他項目都檢查過了，只有這一項沒辦法查。
   是其他項目，或你不確定，就把結果給懂電腦的人看。

（有些項目沒有清掉，不能當作處理完畢）
   重新啟動後再跑一次，看新的清單。第二次還是一樣，網路繼續拔著，找懂電腦的人。

（沒有清除任何東西，因為備份沒有成功）
   多半是空間不足、檔案被鎖住或防毒擋住，排除後再跑一次。

（沒有清除任何東西，因為清除前再看一次時，項目和剛才列的不一樣了）
   再點一次 START.cmd，看過新的清單再決定。

（列出的項目清掉了，但還有工具不會處理或沒檢查到的部分，不能當作處理完畢）
   重新啟動後再查一次。剩下的找懂電腦的人看。

（檢查沒有正常跑完，不能當作沒事）或（清除程式沒有正常跑完，不能當作已清除）
   保持離線，重新啟動後再跑一次。還是一樣就找懂電腦的人。

（這些項目本工具沒辦法自動清除）
   重新啟動後再查一次，還在就找懂電腦的人。

（自動啟動的項目又出現了）
   考慮重灌。

================================
六、請先知道
================================
1. 寫沒有找到，不代表電腦一定安全。
2. 本工具已成功清除兩台真實中毒的 Windows 11 電腦，重開機後確認（2026-12-30，當時用的是較早版本）。
3. 目前這一版沒有在真的中毒的電腦上測過，只在一台乾淨的 Windows 11 ARM64 測試筆電用假物測過。
   Windows 10、Intel 或 AMD 處理器的電腦都沒測過。
4. 只刪清單上列出來的項目，不認得的東西一律留著。每一項刪除前先備份，備份失敗的那一項不刪。
   例外：偷資料工具的金鑰檔和被解開的聊天資料庫不備份，直接刪除。
5. 跟你輸入 Y 之前看到的不一樣的項目不刪，會請你再跑一次。
6. 不會強制結束程式。清單上的排程會先結束再刪除，服務會先停止再刪除。
7. 被佔用刪不掉的檔案不會刪，畫面會寫（被鎖住，重新啟動後再跑一次）。所以重新啟動後一定要再檢查一次。
8. 工具會在自己的資料夾裡產生 report 和 evidence 開頭的資料夾。
   report 開頭的每次檢查都會產生，裡面是檢查結果，有電腦名稱和檔案路徑。
   evidence 開頭的在清除或備份時產生，裡面可能有真的病毒檔、密碼和私人對話。
   不要貼到公開的地方。需要請人幫忙時，只給你信任、實際幫你處理這台電腦的人看。
   不要改名，不要打開裡面的病毒檔。
9. 工具自己不連網、不上傳，也不會幫你打開 Defender 的雲端回報或自動送出樣本。
    雲端同步資料夾（如 OneDrive）裡的檔被讀取時，Windows 可能自己去下載，這不是工具發起的。
10. 完整的限制清單在 README.md。

================================
七、其他檔案是什麼
================================
START.cmd　　　　一般人只需要點這個。
HOW_TO_USE.html　比較詳細的教學，用瀏覽器打開。
README.md　　　　技術說明，給資訊人員。
IOC.md　　　　　 病毒特徵，給資訊人員。
advanced 資料夾　進階腳本，給資訊人員。一般人不用進去。
SHA256SUMS.txt　 每個檔案的雜湊。它跟工具放在一起，只有這份檔本身來源可信時，比對才有意義。
LICENSE　　　　　授權條款（MIT）。

================================
八、回報結果或工具出問題
================================
到本專案 GitHub 頁面上方的 Issues，按 New issue，照表單用選的就好。
那裡是公開的，所有人都看得到，需要 GitHub 帳號。不要貼畫面文字，不要上傳檔案。
不想註冊帳號就不用回報，把結果給身邊懂電腦的人看就好。

本工具按現狀提供，不附任何保證，使用者自行承擔風險。
