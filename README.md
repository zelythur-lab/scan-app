# Scan Flutter App

單程式碼碼（Flutter）的文件掃描 App，支援 Android 與 iOS，取代已取消的 scan-space 空間版。

## 功能

- 首頁大按鈕一鍵開始掃描
- 使用 Google ML Kit Document Scanner 掃描文件
- 掃描選項：允許從相簿匯入、單次最多 20 頁、輸出 PDF 格式
- 掃描完成後列出各頁縮圖，可刪除單頁
- 匯出為 PDF，並使用 share_plus 分享至其他 App
- 繁體中文介面，錯誤以中文 SnackBar 提示

## 隱私與本地處理

- 掃描與 PDF 產生全部在本機裝置上進行，不上傳任何圖片或文件到雲端。
- 輸出檔案不帶浮水印。

## 建置方式

### Android (APK)

專案包含 GitHub Actions 工作流 `.github/workflows/build.yml`，於每次 `push` 時自動使用 [subosito/flutter-action](https://github.com/subosito/flutter-action) 編譯 Android APK，並上傳為工作流 artifact 下載。

### iOS

iOS 建置需要 macOS 環境與 Xcode，並須使用自簽憑證或 Apple 開發者帳號進行簽章與安裝。GitHub Actions 預設工作流僅編譯 Android APK，iOS 需自行在本機以 Xcode 建置或另設 macOS runner。

### 本機建置

```bash
flutter pub get
flutter build apk --release
```

## 專案結構（骨架）

- `pubspec.yaml`：相依套件與 Flutter SDK 版本限制
- `lib/main.dart`：App 主程式與掃描/匯出邏輯
- `.github/workflows/build.yml`：Android APK CI 工作流
