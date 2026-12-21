//
//  DropZoneView.swift
//  Icon Resizer
//

import SwiftUI
import UniformTypeIdentifiers

struct DropZoneView: View {
    @Binding var sourceURL: URL?
    @Binding var previewImage: NSImage?

    @State private var accessedSourceURL: URL?

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .foregroundStyle(.secondary)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            }
            .overlay {
                if let previewImage {
                    VStack(spacing: 12) {
                        Image(nsImage: previewImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 200, maxHeight: 200)
                        if let sourceURL {
                            Text(sourceURL.lastPathComponent)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        Text("拖放其他圖片以取代")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding()
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("將 Icon 圖片拖放到這裡")
                            .font(.headline)
                        Text("支援 PNG、JPEG、TIFF、WebP 等格式")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(minHeight: 220)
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
            guard let url, isSupportedImage(url) else { return }
            DispatchQueue.main.async {
                loadImage(from: url)
            }
        }
        return true
    }

    private func pickFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .webP, .gif, .bmp, .heic]
        panel.message = "選擇要轉換的 Icon 圖片"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        loadImage(from: url)
    }

    private func loadImage(from url: URL) {
        releaseAccess()
        let started = url.startAccessingSecurityScopedResource()
        guard let image = NSImage(contentsOf: url), image.isValid else {
            if started {
                url.stopAccessingSecurityScopedResource()
            }
            return
        }
        if started {
            accessedSourceURL = url
        }
        sourceURL = url
        previewImage = image
    }

    private func releaseAccess() {
        if let accessedSourceURL {
            accessedSourceURL.stopAccessingSecurityScopedResource()
            self.accessedSourceURL = nil
        }
    }

    private func isSupportedImage(_ url: URL) -> Bool {
        guard let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
            let ext = url.pathExtension.lowercased()
            return ["png", "jpg", "jpeg", "tiff", "tif", "webp", "gif", "bmp", "heic"].contains(ext)
        }
        return type.conforms(to: .image)
    }
}
