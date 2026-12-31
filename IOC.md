# 入侵指標 (Indicators of Compromise)

整理日期：2026-12-30。網域以中括號處理避免誤點，加入封鎖清單時拿掉中括號。
標示 static 的項目來自第一個版本的靜態分析，沒有在執行中觀察。標示 observed 的項目在實際中毒的電腦上看過。

## 雜湊 (SHA-256)

### 版本一 (campaign 1229)

| 檔案 | 大小 (bytes) | SHA-256 |
|---|---|---|
| 誘餌壓縮檔 `2027年最新稅務審查通告查閱，請電腦查閲.zip` | 640639 | `5DA6F42C708DEBEBED3F5433E7E2DB2D07347FE71AADB8A6428F6E576F6EBBBF` |
| 誘餌光碟映像 `.img` | 2686976 | `A06199FDAA17864E8C50963A06BB717D1352572D34AFB8FBE1A770951D9124C9` |
| `Rainmeter.dll` (惡意載入器) | 446976 | `374DA6D43D643ED399E9CDEA27F8C70B861F4E661DE64D37B751B0B305322A7B` |
| `Rainmeter.bin` (加密酬載) | 561836 | `B94BCF76B2CEF845E0DDB6583C75173AF74BC5FB965F5AB5061C1457B45F3C02` |
| `P1MUS*.exe` (合法簽章的 Rainmeter SkinInstaller，被濫用；兩個版本是同一個檔。**不可單憑此雜湊封鎖或判定中毒**) | 476464 | `2F05F62E970CC03A5EFB97BAA7FE235724C741A1A2B692F5E0A3C09E206A82AD` |

### 版本二 (campaign 1228)，observed

| 檔案 | 大小 (bytes) | SHA-256 |
|---|---|---|
| `Rainmeter.dll` (惡意載入器) | 547328 | `272A83090EC5469A39AC73DC0CBE205DFC2D1C09571F2F1469BE76E64E2D48E7` |
| `Rainmeter.bin.bak` (原始格式酬載) | 561755 | `B230897710ADBE2DCB939324F217484CA2B844E02F1B530BA47B66D23C56C73D` |

**注意：`P1MUS*.exe` 那一列（版本一表格的最後一列，`2F05F62E...`）是有合法簽章的 Rainmeter SkinInstaller，只是被木馬借用。不可單憑這個雜湊封鎖或判定中毒，請搭配路徑與其他跡象判斷。**

版本二的主程式 `P1MUS*.exe` 和版本一是同一個簽章執行檔，雜湊見上表。安裝後 `Rainmeter.bin` 會被改寫，每台電腦不同，所以不列它的雜湊。

版本二的誘餌映像檔 `2027年最新稅務審查通告，請電腦查閲.img`（2752512 bytes）沒有取得雜湊。

### 第二階段，observed

`TSMgrSvc.exe` 與 `NSecRpter.exe` 是被濫用的既有程式，單憑雜湊封鎖可能影響合法安裝，請搭配路徑判斷。`*.cfg`、`*.hlp`、`install.lock` 這類檔名很普通，單獨出現不能當作中毒的證據。

| 檔案 | 大小 (bytes) | SHA-256 |
|---|---|---|
| `TSMgrSvc.exe` | 314368 | `5979E938EC2084CA35B5120A8712DD20578D80A3726FAD04137414EA4379D9CF` |
| `plugins\NSecRpter.exe` | 59536 | `935451EFDED98CB8E92852B87BB9A6CA240053BEC8BCB2CD847636A5F45D3D17` |
| `plugins\NvSmartMax64.dll` (側載) | 91648 | `34EE1517748F547E977D6FCE9DFEE5C50CF319D81A5E1035E67523E713E9C3EE` |
| `plugins\NvSmartMax64.bin` | 559684 | `945A089D7E91F183EDC502654C31218F52A292247698BA24247FC35BBDEF82DB` |

## 網路

| 項目 | 值 |
|---|---|
| C2 網域 | `gfhfbvjyewsd[.]cn` |
| 連線 | TCP 8443，WSS（WebSocket over TLS） |
| LINE 工具的連線位址 (observed) | `pakihjaknmcbag[.]cn`，TCP 8443，WSS |
| 寫死的 IP | 沒有看到 (static) |
| 備註 | 對方可遠端更換 C2，新設定存在惡意資料夾的 `.cfg` (static) |

## 檔案與資料夾

惡意資料夾：`C:\ProgramData\Microsoft OneDrive\setup\`
（這是 OneDrive 的正常資料夾，正常內容只看過小檔 `refcount.ini`。惡意檔案帶隱藏與系統屬性。）

| 路徑（相對於惡意資料夾） | 說明 |
|---|---|
| `P1MUS*.exe` | 側載用的主程式。檔名以 `P1MUS` 開頭，後面的編號每次不同；之後也可能整個改名 |
| `Rainmeter.dll`、`Rainmeter.bin`、`Rainmeter.bin.bak` | 載入器與酬載 |
| `P1MUS*.hlp` | 鍵盤側錄檔（格式見文末） |
| `*.cfg` | 更新後的 C2 設定 (static) |
| `install.lock`、`plugins\install.lock` | 標記檔（空檔案） |
| `TSMgrSvc.exe` | 第二階段服務程式 |
| `plugins\NSecRpter.exe`、`plugins\NvSmartMax64.dll`、`plugins\NvSmartMax64.bin` | 第二階段側錄元件 |
| `plugins\NSecRpter.hlp` | 第二階段側錄檔 |

## 持久化

| 類型 | 值 |
|---|---|
| 排程工作名稱 | `Google  Chrome App Help Viewer`（`Google` 後面是**兩個空格**） |
| 排程位置 | `\Microsoft\Windows\` 底下的子資料夾（observed: `\Microsoft\Windows\NetTrace\`、`\Microsoft\Windows\AccountHealth\`，可能是任意子夾），SYSTEM 身分、開機執行 |
| 服務名稱 | `TSMgrSvc` |
| 服務顯示名稱 | `TinyServer Manager Service` |
| 服務 ImagePath | `C:\ProgramData\Microsoft OneDrive\setup\TSMgrSvc.exe -r`（自動啟動，LocalSystem） |
| Run 機碼 | `HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run` |
| Run 值名稱 | `TSHost` |
| Run 值資料 | `Server\Dashboard\XOR.Server.Dashboard.exe` |

## 執行中的特徵

| 項目 | 值 |
|---|---|
| 互斥鎖 (static) | `analpluggfhfbvjyewsd.cn`（此為原始字串，未做中括號處理） |
| 具名管道字串 (static) | `\\.\{F8284233-48F4-4680-ADDD-F8284233}` |
| 行程 | 父行程不是 `services.exe` 的 `svchost.exe` (observed) |
| 活動標記 | `1229新`、`1229`、`1228` |

## LINE 工具，observed

| 路徑 |
|---|
| `%LOCALAPPDATA%\Temp\LineTraitor_plugin.log` |
| `%LOCALAPPDATA%\Temp\LineTraitor\LineTraitor.log` |
| `%LOCALAPPDATA%\Temp\LineTraitor\edb_key.txt` |
| `%LOCALAPPDATA%\Temp\LineTraitor\e2ee_keypack.json` |
| `%LOCALAPPDATA%\LINE\Data\db\*.edb.decrypted` |

依這個 LINE 工具自己留下的記錄：它注入 LINE 行程、讀取本機資料庫密碼與端對端加密金鑰、把整個聊天資料庫解成明文存成 `.edb.decrypted`、取用登入憑證，再對聯絡人廣發檔案。
同資料夾的 `.edb`、`.edb-wal`、`.edb-shm` 是 LINE 正常檔案，不要刪。

## 解壓位置，observed

`%LOCALAPPDATA%\Temp\Rar$DIa*\` 底下的誘餌 `.img`（直接從壓縮軟體開啟時的暫存位置）。

## 提權痕跡

依據：對其中一個版本的靜態分析，加上實機上看到的檔案。

路徑：`%LOCALAPPDATA%\Temp\IDC*.tmp\[1]bdeunlock.exe`

- 這個檔是微軟原版的 `cmd.exe` 被改了名字。靜態分析顯示木馬會借 Windows 內建元件繞過使用者帳戶控制（UAC），這個檔可能是那個流程留下的。
- 看到它只能說木馬可能嘗試過取得系統管理員權限，不能確定有沒有成功，需搭配其他跡象判斷。
- **只能用路徑加檔名判斷，絕對不要把它的雜湊加入封鎖清單。** 那是合法的 `cmd.exe`，雜湊會隨 Windows 版本不同。
- 本工具不檢查、也不刪這個檔，可以手動刪除。

## Defender 變更

| 項目 | 值 | 依據 |
|---|---|---|
| 排除路徑 | `C:\ProgramData` | observed |
| `MAPSReporting` | 0（關閉雲端回報）。使用者也可能自己這樣設 | observed |
| `SubmitSamplesConsent` | 2（永不送出樣本）。使用者也可能自己這樣設 | observed |
| 各威脅等級預設動作 | 6（允許） | static |
| `UnknownThreatDefaultAction` | 6 | 實機上看到，是否為木馬所設未證實 |

## 對方遠端指令才會出現的項目 (static)

- 新增的本機管理員帳號（名稱由對方決定）
- 驅動程式 `C:\Windows\System32\drivers\tp_<數字>.tmp` 與同名服務 `tp_<數字>`（單看名稱不能確定是這隻木馬放的）
- 下載到 `C:\Windows\Temp` 的檔案
- 防火牆 WFP 過濾器 `BlockAll*`、`BlockAddr_*`

## 側錄檔格式

`.hlp` 側錄檔是 UTF-16LE 文字，**每個位元組再 XOR 0x62**。解開後有 `[PROCESS:]`、`[USERID:]`、`[TITLE:]`、`[TIME:]` 欄位與按鍵內容（剪貼簿內容另有標記）。解開的內容可能包含密碼與私人對話，請當作敏感資料處理。
