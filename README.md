<p align="center">
  <img src="Icon%20Resizer/Assets.xcassets/AppIcon.appiconset/Icon-256.png" width="128" alt="Icon Resizer">
</p>

# Icon Resizer

macOS 小工具：把一張 Icon 原圖一次縮放成多種尺寸，適合用於 iOS / macOS App Icon、Android mipmap，以及 Xcode `Contents.json`。

目前版本：**2.0**。變更紀錄見 [CHANGELOG.md](CHANGELOG.md)。

## 功能

- **拖放或選檔**：支援 PNG、JPEG、TIFF、WebP、GIF、BMP、HEIC 等常見圖片格式
- **內建 Preset**
  - **iOS App Icon**：1024、180、167、152、120… 等常用尺寸
  - **macOS App Icon**：1024、512、256、128、64、32、16
  - **Android mipmap**：mdpi～xxxhdpi 的 `ic_launcher.png`（含子資料夾路徑）
- **自訂 Preset**：新增、複製、刪除、重新命名；可編輯寬高與輸出檔名
- **相對路徑輸出**：檔名可含路徑（例如 `mipmap-hdpi/ic_launcher.png`），會自動建立子資料夾
- **Contents.json**：拖入 Xcode asset 的 `Contents.json` 後，依每項的 `size` × `scale` 輸出 PNG 到同一資料夾
  - 已有 `filename` 會沿用（例如 `app_icon_32.png`）
  - 缺少 `filename` 時補上 `Icon-{像素}.png`，並寫回 JSON
  - 相同像素尺寸共用同一檔（例如 `16x16@2x` 與 `32x32@1x`）
- **設定會記住**：Preset 與儲存資料夾會透過 UserDefaults 保存

## 系統需求

- macOS（Deployment Target：26.5）
- Xcode（開啟 `Icon Resizer.xcodeproj`）

## 使用方式

### 用 Preset 轉換

1. 用 Xcode 開啟專案並執行（⌘R）
2. 在「轉換」分頁拖入或點選 Icon 原圖
3. 選擇 Preset，並指定儲存資料夾
4. 按「轉換」——會輸出 PNG，同名檔案會覆寫

### 用 Contents.json 轉換

1. 拖入或點選 Icon 原圖
2. 拖入 Xcode asset 的 `Contents.json`（例如 `AppIcon.appiconset/Contents.json`）
3. 若系統要求，授權寫入 `Contents.json` 所在資料夾
4. 按「轉換」——PNG 會寫到與 JSON 同一資料夾，不必選 Preset 或儲存資料夾

在「設定」分頁可管理 Preset；若要還原預設內容，使用「重置為內建 Presets」。

## 專案結構

```
Icon Resizer/
├── Icon_ResizerApp.swift      # App 入口
├── ContentView.swift          # 轉換 / 設定分頁
├── Models/
│   └── Preset.swift           # Preset、SizeOutput
├── Services/
│   ├── AssetCatalogContents.swift  # 解析 / 寫回 Contents.json
│   ├── BuiltinPresets.swift        # 內建 iOS / macOS / Android Preset
│   ├── ImageResizeService.swift
│   └── PresetStore.swift           # 持久化與儲存資料夾 bookmark
└── Views/
    ├── HomeView.swift
    ├── DropZoneView.swift
    ├── ContentsJSONDropView.swift
    └── SettingsView.swift
```

## 授權

本專案採用 [BSD 3-Clause](LICENSE) 授權。
