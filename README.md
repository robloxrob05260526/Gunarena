# Gunarena

手機優先的戰術撤離射擊遊戲，使用 Godot 4.8（Mobile 渲染器）製作。

**玩法（搜打撤）：** 在大廳整備裝備（槍、頭盔、護甲、背包、子彈、藥品），進入港區搜刮物資、擊倒敵人，在時限內走到撤離點才能把東西帶回倉庫。陣亡會失去身上與背包的一切，只有安全箱裡的物品保留。

- 子彈分 6 級穿透，頭盔與護甲分 6 級並有耐久；子彈等級比防具高才容易打穿。
- 物品有大小，背包、安全箱、倉庫、箱子都是網格。搜索時物品逐格揭曉，越稀有越久。
- 敵人身上也有甲，擊倒後可以搜刮他的槍、子彈和防具。
- 3 個撤離點：碼頭快艇隨時可用、直升機坪 4 分鐘後開放、東側貨運閘門需付費。
- 交易行可買賣裝備、彈藥、藥品，擴充安全箱；收藏品全額賣出，其他物品七成回收。
- 物品與經濟數值沿用 [Gray-arena](https://github.com/robloxrob05260526/Gray-arena) 的設計。

## 下載

每次更新 `main`，GitHub Actions 會自動建置並發布到 [Releases → latest](../../releases/tag/latest)：

- `Gunarena.apk`：Android 手機（允許「安裝未知來源應用程式」後安裝）
- `Gunarena-windows.zip`：Windows 電腦

## 操作

| 手機 | 電腦 |
|---|---|
| 左下拖曳：移動（推到最上方自動衝刺） | WASD 移動、Shift 衝刺 |
| 右半邊拖曳：轉視角 | 滑鼠 |
| 開火鍵（按住時也能拖曳瞄準）、左側開火鍵 | 左鍵開火 |
| 瞄準（切換） | 右鍵 |
| 跳、蹲、換彈、手雷、治療、換槍 | 空白鍵、C、R、G、H、1–3 / Tab |
| 背包鍵：局內背包 | Q / E 側身、B 切換射擊模式、F 互動、I 背包、T 換彈種 |

設定裡可以調整觸控靈敏度、開鏡倍率、FOV、畫質、解析度比例、自動開火和左側開火鍵。

## 專案結構

- `scripts/`：全部遊戲程式（GDScript）
  - `assets.gd`：素材對照表，邏輯名稱對應到 `assets/` 下的檔案，缺檔時自動用替代品
  - `level.gd`：港區地圖、導航網格、光影
  - `player.gd`、`weapon_manager.gd`、`weapon_defs.gd`：玩家與武器
  - `enemy.gd`：敵人 AI（巡邏、調查、交戰、掩體、搜索）
  - `items.gd`：物品資料庫與網格背包；`profile.gd`：存檔（資金、倉庫、裝備）
  - `menu.gd`：大廳（整備、倉庫、交易行）；`raid_inventory.gd`：局內搜索與背包
  - `match.gd`：任務流程；`hud.gd`：介面；`touch_controls.gd`：手機操作
- `assets/`：全部為 CC0 素材，來源見 [assets/CREDITS.md](assets/CREDITS.md)
- `tools/hubtest.gd`：經濟流程測試，`godot -- --hubtest --out=/tmp/hub`（買賣、裝備、搜索、擊殺搜屍、撤離結算）
- `tools/autotest.gd`：自動冒煙測試，`godot -- --autotest --out=/tmp/shots` 會跑一局並存截圖

角色使用 Quaternius 角色與動作庫，透過 `assets/models/characters/bone_map_*.tres` 在匯入時重定向到 Godot 的人形骨架。

## 素材與檔案大小

- 模型大多取自同作者的 [Gray-arena](https://github.com/robloxrob05260526/Gray-arena) 已壓縮好的 glb（CC0 / CC BY，來源見 `assets/CREDITS.md`），用 `tools/pipeline/build_models.sh` 重建。
- 貼圖：顏色 1024 px、法線與 ARM 512 px；音效為單聲道 OGG；中文字型只保留遊戲用到的字（改了中文字後執行 `python3 tools/pipeline/subset_font.py`）。
- Android 匯出為 release 版，遊戲資料約 36 MB。
