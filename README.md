# Cozy Farmer's Delight 1.20.1 懶人包（客戶端）

以 **農夫樂事（Farmer's Delight）+ 料理延伸 + 輕量拔刀劍** 為主的 Minecraft 1.20.1（Forge `47.4.28`）休閒生活模組包。

> 🤖 **用 AI Agent 安裝**：請 Agent 讀取本倉庫的 [`AGENTS.md`](AGENTS.md) 照做即可。

## 手動一鍵安裝
1. 安裝並登入官方 Minecraft Launcher，開啟過一次後關閉遊戲。
2. 下載本倉庫（右上角 **Code → Download ZIP** 並解壓）。
3. 雙擊 **`一鍵安裝客戶端.bat`**，輸入主機給你的伺服器位址（不知道可直接按 Enter）。
4. 開啟 Launcher，選 **Cozy Farmer's Delight** 設定檔 → 遊玩 → 多人遊戲。

安裝程式會先把你原本的 `mods` 備份到 `.minecraft\mods_backup_<時間>`，不會刪掉任何東西。

## 模組（客戶端共 40 個）
- **農業與烹飪**：Farmer's Delight、Nether's Delight、End's Delight、Ocean's Delight、Crabber's Delight、Chef's Delight、Display Delight（料理 3D 擺盤）、Let's Do Vinery、Let's Do Bakery
- **輕戰鬥（零地形破壞）**：SlashBlade: Resharped（官方原版）、SJAP 日系名刀擴充（Cozy 版：補齊拔刀劍 192 條台灣繁體詞條、初始刀擊殺耀魂加倍；按 `L` 看進度）、playerAnimator。拔刀劍合成門檻減半、鍛造次數降為 1/4 由伺服器資料包提供，玩家不用另外安裝。
- **便利**：JEI、Jade、AppleSkin、Xaero's Minimap / World Map、Sophisticated Backpacks、Waystones、Carry On、Corpse、Mouse Tweaks、Inventory Essentials、Ore Excavation、Controlling、Inventory Profiles Next（一鍵整理＋自動補貨）、Tweakerge（實況主常用輔助：F6 靈魂出竅、F7 長按左鍵、F8 連點、X+C 開設定）
- **外觀**：Fusion＋材質包 Fusion Connected Glass（原版玻璃無縫，安裝時自動啟用）、Cozy 繁體中文補完材質包
- **效能**：Embeddium、FerriteCore、ModernFix（＋必要相依函式庫）

拔刀劍新手教學見 [`docs/拔刀劍繁體新手指引.md`](https://github.com/XiaoYuO3O/mc-cozy-pack/blob/main/docs/拔刀劍繁體新手指引.md)。

## 授權
- 上游模組（含 SlashBlade: Resharped，其美術資源為作者保留所有權利）與 Fusion Connected Glass 材質包一律由安裝程式從 Modrinth 官方 CDN 下載，本倉庫不重新散布。
- `resourcepacks/cozy-zh-tw.zip` 為 Tweakerge／MaFgLib（LGPL-3.0）、libIPN（AGPL-3.0）、Display Delight（LGPL-3.0）簡中語系轉換的繁中翻譯，沿用原授權，授權全文附於 zip 內 `licenses/`。
- `mods/` 內只有 `SJAP_Resharpened-1.20.1-1.2.16+cozy.2.jar`，改自全專案 MIT 授權的 [SlashBlade-Japanese-Addon-Pack-Reshaped](https://github.com/0999312/SlashBlade-Japanese-Addon-Pack-Reshaped)，授權全文見 [`licenses/`](licenses/)。
- SJAP Cozy 版內含的 `assets/slashblade/lang/zh_tw.json`（拔刀劍繁體詞條）沿用並補齊自 [SlashBlade_Resharped](https://github.com/0999312/SlashBlade_Resharped) 的 MIT 授權文字，授權見 [`licenses/slashblade-text-LICENSE.txt`](licenses/slashblade-text-LICENSE.txt)（僅文字，不含其保留權利的美術）。
