//
//  ContentsJSONDropView.swift
//  Icon Resizer
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentsJSONDropView: View {
    @Binding var contentsURL: URL?
    @Binding var outputs: [AssetCatalogOutput]
    @Binding var folderURL: URL?

    @State private var accessedContentsURL: URL?
    @State private var accessedFolderURL: URL?
    @State private var loadError: String?

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .foregroundStyle(.secondary)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            }
            .overlay {
                if let contentsURL {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 28))
                            .foregroundStyle(.secondary)
                        Text(contentsURL.path)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .truncationMode(.middle)
                            .multilineTextAlignment(.center)
                        Text("已讀取 \(outputs.count) 個輸出檔")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        if folderURL == nil {
                            Text("需要授權寫入此資料夾才能儲存圖片")
                                .font(.caption)
                                .foregroundStyle(.red)
                            Button("授權寫入資料夾…", action: requestFolderAccessForCurrentJSON)
                                .buttonStyle(.bordered)
                        }
                        HStack(spacing: 12) {
                            Text("拖放其他 Contents.json 以取代")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                            Button("清除") {
                                clear()
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    .padding()
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "doc.badge.plus")
                            .font(.system(size: 28))
                            .foregroundStyle(.secondary)
                        Text("將 Contents.json 拖放到這裡（可選）")
                            .font(.headline)
                        Text("依 size × scale 輸出到同一資料夾")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let loadError {
                            Text(loadError)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    .padding()
                }
            }
            .frame(minHeight: 140)
            .contentShape(Rectangle())
            .onDrop(of: [.fileURL], isTargeted: nil, perform: handleDrop)
            .onTapGesture(perform: pickFile)
            .onDisappear(perform: releaseAccess)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            let url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let urlItem = item as? URL {
                url = urlItem
            } else {
                url = nil
            }
            guard let url, isContentsJSON(url) else { return }
            DispatchQueue.main.async {
                loadContents(from: url)
            }
        }
        return true
    }

    private func pickFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.json]
        panel.message = "選擇 Contents.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        loadContents(from: url)
    }

    private func loadContents(from url: URL) {
        releaseAccess()
        let started = url.startAccessingSecurityScopedResource()
        do {
            let prepared = try AssetCatalogContents.prepare(from: url)
            if started {
                accessedContentsURL = url
            }
            contentsURL = url
            outputs = prepared.outputs
            loadError = nil
            grantFolderAccessIfNeeded(for: url)
        } catch {
            if started {
                url.stopAccessingSecurityScopedResource()
            }
            contentsURL = nil
            outputs = []
            folderURL = nil
            loadError = error.localizedDescription
        }
    }

    private func requestFolderAccessForCurrentJSON() {
        guard let contentsURL else { return }
        grantFolderAccessIfNeeded(for: contentsURL)
    }

    private func grantFolderAccessIfNeeded(for contentsURL: URL) {
        let parent = contentsURL.deletingLastPathComponent()
        if canWrite(to: parent) {
            retainFolderAccess(parent)
            return
        }

        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.directoryURL = parent
        panel.message = "請授權寫入 Contents.json 所在資料夾，才能儲存縮放後的圖片。"
        panel.prompt = "允許寫入"
        guard panel.runModal() == .OK, let selected = panel.url else {
            folderURL = nil
            return
        }

        let started = selected.startAccessingSecurityScopedResource()
        let matchesParent = selected.standardizedFileURL.path == parent.standardizedFileURL.path
        guard matchesParent, canWrite(to: selected) else {
            if started {
                selected.stopAccessingSecurityScopedResource()
            }
            folderURL = nil
            loadError = "請選擇 Contents.json 所在的同一個資料夾。"
            return
        }

        if started {
            accessedFolderURL = selected
        }
        folderURL = selected
    }

    private func retainFolderAccess(_ folder: URL) {
        if accessedFolderURL?.standardizedFileURL.path != folder.standardizedFileURL.path {
            if let accessedFolderURL {
                accessedFolderURL.stopAccessingSecurityScopedResource()
            }
            let started = folder.startAccessingSecurityScopedResource()
            accessedFolderURL = started ? folder : nil
        }
        folderURL = folder
    }

    private func canWrite(to folder: URL) -> Bool {
        let probe = folder.appendingPathComponent(".icon-resizer-write-test")
        do {
            try Data().write(to: probe, options: .atomic)
            try FileManager.default.removeItem(at: probe)
            return true
        } catch {
            return false
        }
    }

    private func clear() {
        releaseAccess()
        contentsURL = nil
        outputs = []
        folderURL = nil
        loadError = nil
    }

    private func releaseAccess() {
        if let accessedContentsURL {
            accessedContentsURL.stopAccessingSecurityScopedResource()
            self.accessedContentsURL = nil
        }
        if let accessedFolderURL {
            accessedFolderURL.stopAccessingSecurityScopedResource()
            self.accessedFolderURL = nil
        }
    }

    private func isContentsJSON(_ url: URL) -> Bool {
        url.lastPathComponent.lowercased() == "contents.json"
            || url.pathExtension.lowercased() == "json"
    }
}
