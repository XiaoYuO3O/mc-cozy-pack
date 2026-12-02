# AGENTS.md — Cozy Farmer's Delight 1.20.1 客戶端安裝（給 AI Agent）

> 情境：**網咖的 Windows 電腦**（通常沒有 git、重開機會還原），使用**官方 Minecraft Launcher**。
> 你的任務：在這台電腦裝好本模組包，讓玩家能連進同一間網咖另一台電腦開的伺服器。全程約 3–8 分鐘。
> 本倉庫只放安裝腳本與 1 個自製 Fork 模組（SJAP +cozy.2）；其餘 39 個模組由腳本從 **Modrinth 官方 CDN** 下載並逐一驗證 SHA-1。

## 0. 先確認（任何一項不符就停下來請玩家處理，不要代為登入或輸入密碼）
1. 玩家已在**官方 Minecraft Launcher** 登入自己的帳號，並**按過一次「遊玩」進到主選單後關閉遊戲**（這會產生 `%APPDATA%\.minecraft\launcher_profiles.json` 與 Java 執行環境）。
2. **Minecraft 目前沒有在執行**。
3. 取得**伺服器位址**：開服那台的 Agent 會給一個區網 IP（例如 `192.168.0.23`）。還不知道就先留空，之後在遊戲內「新增伺服器」輸入。

## 1. 下載本倉庫（不需要 git、不需要 GitHub 帳號）
```powershell
$base = "$env:USERPROFILE"
Invoke-WebRequest https://github.com/XiaoYuO3O/mc-cozy-pack/archive/refs/heads/main.zip -OutFile "$base\mc-cozy-pack.zip" -UseBasicParsing
Expand-Archive "$base\mc-cozy-pack.zip" $base -Force      # 解壓後資料夾為 $base\mc-cozy-pack-main
```
（若電腦已有 git，也可 `git clone --depth 1 https://github.com/XiaoYuO3O/mc-cozy-pack.git "$base\mc-cozy-pack-main"`。）

## 2. 執行安裝（必須回傳 Exit Code 0）
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\mc-cozy-pack-main\install_client.ps1" -ServerAddress "<伺服器位址>"
```
- 位址未知時省略 `-ServerAddress`。
- 腳本會：下載並驗證 40 個模組 → 安裝 Forge `1.20.1-47.4.28`（已裝過自動略過）→ 把舊 `mods\*.jar` 備份到 `.minecraft\mods_backup_<時間>` 再裝新版 → 安裝並啟用材質包（無縫玻璃、繁中補完）、首次寫入 Tweakerge 預設熱鍵 → 依電腦記憶體設定 RAM → 把伺服器加進多人清單（僅在 `servers.dat` 不存在時）。
- 腳本可重複執行（已下載的模組會快取在 `.cache\`）。

## 3. 失敗時
| 訊息 | 處理 |
|---|---|
| `launcher_profiles.json not found` | 請玩家開啟 Minecraft Launcher 登入、按一次「遊玩」後關閉，再重跑 |
| 連不上伺服器 | 確認位址正確、兩台 IP 前三段相同；請開服那台允許 Java 通過防火牆，或洽網咖人員是否封鎖電腦互連 |
| `SHA-1 mismatch` / `Download failed` | 網路問題，直接重跑步驟 2 |
| `Forge installer failed` | 重跑步驟 2（壞掉的安裝檔會自動刪除） |
| `Backup failed (is Minecraft still running?)` | 請玩家關閉 Minecraft 後重跑；舊模組已自動還原 |

舊模組永遠留在 `.minecraft\mods_backup_*`，不要刪除。

## 4. 完成後告訴玩家
1. 開啟 Minecraft Launcher → 左下角選 **Cozy Farmer's Delight**（forge 1.20.1-47.4.28）→ 遊玩。
2. 多人遊戲 → 選 **Cozy Farmer's Delight**（或「新增伺服器」輸入主機給的位址）。
3. 第一次進遊戲載入較久（1–2 分鐘）屬正常。

## 禁止事項
- 不要修改本倉庫檔案、不要刪除 `.minecraft` 內任何存檔或 `mods_backup_*`。
- 不要另外加裝或移除模組（伺服器會因模組不一致拒絕連線）。
- 本倉庫的客戶端完全不需要 GitHub 帳號；**不要執行任何 GitHub 登出／`cmdkey` 刪除指令**（同一台若也是伺服器主機，收工一律交給伺服器倉庫的 `end_session.ps1`）。
