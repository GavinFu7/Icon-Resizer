//
//  SettingsView.swift
//  Icon Resizer
//

import SwiftUI

struct SettingsView: View {
    @Environment(PresetStore.self) private var store

    @State private var selectedPresetID: UUID?
    @State private var showResetConfirm = false
    @State private var newPresetName = ""
    @State private var showRenameAlert = false
    @State private var renameText = ""

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedPresetID) {
                ForEach(store.presets) { preset in
                    Text(preset.name)
                        .tag(preset.id)
                }
            }
            .navigationTitle("Presets")
            .toolbar {
                ToolbarItemGroup {
                    Button(action: addPreset) {
                        Label("新增", systemImage: "plus")
                    }
                    Button(action: duplicateSelected) {
                        Label("複製", systemImage: "doc.on.doc")
                    }
                    .disabled(selectedPresetID == nil)
                    Button(role: .destructive, action: deleteSelected) {
                        Label("刪除", systemImage: "trash")
                    }
                    .disabled(selectedPresetID == nil)
                }
            }
        } detail: {
            if let binding = selectedPresetBinding {
                PresetEditorView(preset: binding, onRename: {
                    renameText = binding.wrappedValue.name
                    showRenameAlert = true
                })
            } else {
                ContentUnavailableView(
                    "選擇 Preset",
                    systemImage: "slider.horizontal.3",
                    description: Text("從左側選擇或新增一個 Preset。")
                )
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("重置為內建 Presets") {
                    showResetConfirm = true
                }
            }
        }
        .onAppear {
            if selectedPresetID == nil {
                selectedPresetID = store.presets.first?.id
            }
        }
        .onChange(of: store.presets.map(\.id)) { _, ids in
            if let selectedPresetID, ids.contains(selectedPresetID) { return }
            self.selectedPresetID = ids.first
        }
        .confirmationDialog(
            "重置為內建 Presets？",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("重置", role: .destructive) {
                store.resetToBuiltins()
                selectedPresetID = store.presets.first?.id
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("目前所有 Preset 都會被取代為內建的 iOS App Icon、macOS App Icon 與 Android mipmap。")
        }
        .alert("重新命名 Preset", isPresented: $showRenameAlert) {
            TextField("名稱", text: $renameText)
            Button("取消", role: .cancel) {}
            Button("儲存") {
                guard var preset = selectedPreset, !renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                preset.name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                store.updatePreset(preset)
            }
        }
    }

    private var selectedPreset: Preset? {
        guard let selectedPresetID else { return nil }
        return store.presets.first { $0.id == selectedPresetID }
    }

    private var selectedPresetBinding: Binding<Preset>? {
        guard let selectedPresetID,
              let index = store.presets.firstIndex(where: { $0.id == selectedPresetID })
        else {
            return nil
        }
        return Binding(
            get: { store.presets[index] },
            set: { store.updatePreset($0) }
        )
    }

    private func addPreset() {
        let preset = Preset(
            name: "新 Preset",
            sizes: [SizeOutput(width: 1024, height: 1024, fileName: "Icon-1024.png")]
        )
        store.addPreset(preset)
        selectedPresetID = preset.id
    }

    private func duplicateSelected() {
        guard let id = selectedPresetID else { return }
        store.duplicatePreset(id: id)
        selectedPresetID = store.selectedPresetID
    }

    private func deleteSelected() {
        guard let selectedPresetID else { return }
        store.deletePreset(id: selectedPresetID)
        self.selectedPresetID = store.presets.first?.id
    }
}

private struct PresetEditorView: View {
    @Binding var preset: Preset
    var onRename: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(preset.name)
                    .font(.title2.bold())
                Button("重新命名", action: onRename)
                Spacer()
                Button(action: addSize) {
                    Label("新增尺寸", systemImage: "plus")
                }
            }

            if preset.sizes.isEmpty {
                ContentUnavailableView(
                    "尚無尺寸",
                    systemImage: "square.resize",
                    description: Text("新增至少一個輸出尺寸與檔名。")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Table(of: SizeOutput.self) {
                    TableColumn("寬") { size in
                        TextField(
                            "寬",
                            value: binding(for: size.id, keyPath: \.width),
                            format: .number
                        )
                        .labelsHidden()
                    }
                    .width(min: 70, ideal: 80)

                    TableColumn("高") { size in
                        TextField(
                            "高",
                            value: binding(for: size.id, keyPath: \.height),
                            format: .number
                        )
                        .labelsHidden()
                    }
                    .width(min: 70, ideal: 80)

                    TableColumn("輸出檔名") { size in
                        TextField(
                            "檔名",
                            text: binding(for: size.id, keyPath: \.fileName)
                        )
                        .labelsHidden()
                    }

                    TableColumn("") { size in
                        Button(role: .destructive) {
                            preset.sizes.removeAll { $0.id == size.id }
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                    .width(36)
                } rows: {
                    ForEach(preset.sizes) { size in
                        TableRow(size)
                    }
                }
            }

            Text("檔名可含相對路徑，例如 mipmap-hdpi/ic_launcher.png")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func addSize() {
        preset.sizes.append(
            SizeOutput(width: 1024, height: 1024, fileName: "Icon-1024.png")
        )
    }

    private func binding(for id: UUID, keyPath: WritableKeyPath<SizeOutput, Int>) -> Binding<Int> {
        Binding(
            get: {
                preset.sizes.first(where: { $0.id == id })?[keyPath: keyPath] ?? 0
            },
            set: { newValue in
                guard let index = preset.sizes.firstIndex(where: { $0.id == id }) else { return }
                preset.sizes[index][keyPath: keyPath] = max(1, newValue)
            }
        )
    }

    private func binding(for id: UUID, keyPath: WritableKeyPath<SizeOutput, String>) -> Binding<String> {
        Binding(
            get: {
                preset.sizes.first(where: { $0.id == id })?[keyPath: keyPath] ?? ""
            },
            set: { newValue in
                guard let index = preset.sizes.firstIndex(where: { $0.id == id }) else { return }
                preset.sizes[index][keyPath: keyPath] = newValue
            }
        )
    }
}
