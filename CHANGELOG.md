# Changelog

本專案的版本變更紀錄。

## [2.0.0]普通email

### Added

- 支援拖入 Xcode `Contents.json`，依每項的 `size` × `scale` 縮放並輸出 PNG
- 輸出位置為 `Contents.json` 所在資料夾；此模式下不必選擇 Preset 或儲存資料夾
- 沿用 JSON 內既有 `filename`；缺少時補上 `Icon-{像素}.png` 並寫回 JSON
- 相同像素尺寸共用同一輸出檔（例如 macOS App Icon 的 `16x16@2x` 與 `32x32@1x`）

## [1.0.0]

### Added

- 首發版本：把一張 Icon 原圖一次縮放成多種尺寸
- 拖放或選檔匯入圖片（PNG、JPEG、TIFF、WebP、GIF、BMP、HEIC 等）
- 內建 Preset：iOS App Icon、macOS App Icon、Android mipmap
- 自訂 Preset：新增、複製、刪除、重新命名，並可編輯寬高與輸出檔名
- 支援相對路徑輸出（例如 `mipmap-hdpi/ic_launcher.png`），自動建立子資料夾
- 記住選取的 Preset 與儲存資料夾
