# Gunarena

手機優先的戰術撤離射擊遊戲，使用 Godot 4.8（Mobile 渲染器）製作。

**玩法：** 潛入港區，搜索 3 份情報，前往直升機撤離點並守住 30 秒。敵人會巡邏、聽聲辨位、互相呼叫支援、找掩體。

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
| | Q / E 側身、B 切換射擊模式、F 互動 |

設定裡可以調整觸控靈敏度、開鏡倍率、FOV、畫質、解析度比例、自動開火和左側開火鍵。

## 專案結構

- `scripts/`：全部遊戲程式（GDScript）
  - `assets.gd`：素材對照表，邏輯名稱對應到 `assets/` 下的檔案，缺檔時自動用替代品
  - `level.gd`：港區地圖、導航網格、光影
  - `player.gd`、`weapon_manager.gd`、`weapon_defs.gd`：玩家與武器
  - `enemy.gd`：敵人 AI（巡邏、調查、交戰、掩體、搜索）
  - `match.gd`：任務流程；`hud.gd`：介面；`touch_controls.gd`：手機操作
- `assets/`：全部為 CC0 素材，來源見 [assets/CREDITS.md](assets/CREDITS.md)
- `tools/autotest.gd`：自動冒煙測試，`godot -- --autotest --out=/tmp/shots` 會跑一局並存截圖

角色使用 Quaternius 角色與動作庫，透過 `assets/models/characters/bone_map_*.tres` 在匯入時重定向到 Godot 的人形骨架。

## 素材與檔案大小

- 模型大多取自同作者的 [Gray-arena](https://github.com/robloxrob05260526/Gray-arena) 已壓縮好的 glb（CC0 / CC BY，來源見 `assets/CREDITS.md`），用 `tools/pipeline/build_models.sh` 重建。
- 貼圖：顏色 1024 px、法線與 ARM 512 px；音效為單聲道 OGG；中文字型只保留遊戲用到的字（改了中文字後執行 `python3 tools/pipeline/subset_font.py`）。
- Android 匯出為 release 版，遊戲資料約 36 MB。
