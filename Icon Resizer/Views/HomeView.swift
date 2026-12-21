//
//  HomeView.swift
//  Icon Resizer
//

import SwiftUI

struct HomeView: View {
    @Environment(PresetStore.self) private var store

    @State private var sourceURL: URL?
    @State private var previewImage: NSImage?
    @State private var saveFolderPath: String?
    @State private var isConverting = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showAlert = false

    var body: some View {
        @Bindable var store = store

        VStack(alignment: .leading, spacing: 20) {
            Text("轉換 Icon")
                .font(.largeTitle.bold())

            DropZoneView(sourceURL: $sourceURL, previewImage: $previewImage)

            Group {
                LabeledContent("Preset") {
                    if store.presets.isEmpty {
                        Text("尚無 Preset")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Preset", selection: Binding(
                            get: { store.selectedPresetID ?? store.presets[0].id },
                            set: { store.selectedPresetID = $0 }
                        )) {
                            ForEach(store.presets) { preset in
                                Text("\(preset.name)（\(preset.sizes.count) 個尺寸）")
                                    .tag(preset.id)
                            }
                        }
                        .labelsHidden()
                        .frame(maxWidth: 360)
                    }
                }

                LabeledContent("儲存資料夾") {
                    HStack(spacing: 8) {
                        Text(saveFolderPath ?? "尚未選擇")
                            .foregroundStyle(saveFolderPath == nil ? .secondary : .primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: 280, alignment: .leading)
                        Button("選擇資料夾…", action: pickSaveFolder)
                    }
                }
            }
            .padding(.horizontal, 4)

            HStack {
                Spacer()
                Button(action: convert) {
                    if isConverting {
                        ProgressView()
                            .controlSize(.small)
                            .padding(.trailing, 4)
                        Text("轉換中…")
                    } else {
                        Label("轉換", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canConvert || isConverting)
                Spacer()
            }

            if let preset = store.selectedPreset, !preset.sizes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("將輸出 \(preset.sizes.count) 個檔案")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(preset.sizes) { size in
                                Text("\(size.width)×\(size.height)")
                                    .font(.caption.monospacedDigit())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.quaternary, in: Capsule())
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear {
            refreshSaveFolderPath()
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("好", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var canConvert: Bool {
        guard sourceURL != nil,
              let preset = store.selectedPreset,
              !preset.sizes.isEmpty,
              store.saveFolderBookmark != nil
        else {
            return false
        }
        return true
    }

    private func pickSaveFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.message = "選擇轉換後檔案的儲存資料夾"
        panel.prompt = "選擇"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        store.setSaveFolder(url)
        refreshSaveFolderPath()
    }

    private func refreshSaveFolderPath() {
        saveFolderPath = store.saveFolderDisplayPath()
    }

    private func convert() {
        guard let sourceURL,
              let preset = store.selectedPreset,
              let resolved = store.resolveSaveFolder()
        else {
            presentAlert(title: "無法轉換", message: "請確認已選擇圖片、Preset 與儲存資料夾。")
            return
        }

        isConverting = true
        let destination = resolved.url
        let startedAccess = resolved.startedAccess

        DispatchQueue.global(qos: .userInitiated).async {
            let result: Result<ConvertResult, Error>
            do {
                let converted = try ImageResizeService.convert(
                    sourceURL: sourceURL,
                    preset: preset,
                    destinationFolder: destination
                )
                result = .success(converted)
            } catch {
                result = .failure(error)
            }

            if startedAccess {
                destination.stopAccessingSecurityScopedResource()
            }

            DispatchQueue.main.async {
                isConverting = false
                switch result {
                case .success(let converted):
                    presentAlert(
                        title: "轉換完成",
                        message: "已輸出 \(converted.writtenCount) 個檔案到：\n\(destination.path)\n\n同名檔案已覆寫。"
                    )
                case .failure(let error):
                    presentAlert(
                        title: "轉換失敗",
                        message: error.localizedDescription
                    )
                }
            }
        }
    }

    private func presentAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}
