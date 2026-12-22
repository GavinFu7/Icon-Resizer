//
//  AssetCatalogContents.swift
//  Icon Resizer
//

import Foundation

enum AssetCatalogError: LocalizedError {
    case invalidJSON
    case noResizableEntries
    case unreadable(underlying: Error)
    case writeFailed(path: String, underlying: Error)

    var errorDescription: String? {
        switch self {
        case .invalidJSON:
            return "無法解析 Contents.json。"
        case .noResizableEntries:
            return "Contents.json 裡沒有同時包含 size 與 scale 的項目。"
        case .unreadable(let underlying):
            return "無法讀取 Contents.json：\(underlying.localizedDescription)"
        case .writeFailed(let path, let underlying):
            return "無法寫入 Contents.json：\(path)\n\(underlying.localizedDescription)"
        }
    }
}

struct AssetCatalogOutput: Identifiable, Hashable {
    var filename: String
    var width: Int
    var height: Int

    var id: String { filename }
}

struct PreparedAssetCatalog {
    var root: [String: Any]
    var outputs: [AssetCatalogOutput]
    var didFillFilenames: Bool
}

enum AssetCatalogContents {
    static func prepare(from url: URL) throws -> PreparedAssetCatalog {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw AssetCatalogError.unreadable(underlying: error)
        }

        guard var root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              var images = root["images"] as? [[String: Any]]
        else {
            throw AssetCatalogError.invalidJSON
        }

        struct Slot {
            var index: Int
            var width: Int
            var height: Int
            var filename: String?
        }

        var slots: [Slot] = []
        for (index, image) in images.enumerated() {
            guard let sizeRaw = image["size"] as? String,
                  let scaleRaw = image["scale"] as? String,
                  let size = parseSize(sizeRaw),
                  let scale = parseScale(scaleRaw)
            else {
                continue
            }

            let filename = (image["filename"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            slots.append(
                Slot(
                    index: index,
                    width: size.width * scale,
                    height: size.height * scale,
                    filename: (filename?.isEmpty == false) ? filename : nil
                )
            )
        }

        guard !slots.isEmpty else {
            throw AssetCatalogError.noResizableEntries
        }

        var filenameByPixel: [String: String] = [:]
        for slot in slots {
            guard let filename = slot.filename else { continue }
            let key = pixelKey(width: slot.width, height: slot.height)
            if filenameByPixel[key] == nil {
                filenameByPixel[key] = filename
            }
        }

        var didFillFilenames = false
        for slot in slots where slot.filename == nil {
            let key = pixelKey(width: slot.width, height: slot.height)
            let filename = filenameByPixel[key] ?? generatedFileName(width: slot.width, height: slot.height)
            filenameByPixel[key] = filename
            images[slot.index]["filename"] = filename
            didFillFilenames = true
        }

        root["images"] = images

        var outputs: [AssetCatalogOutput] = []
        var seenFilenames = Set<String>()
        for slot in slots {
            let filename = (images[slot.index]["filename"] as? String) ?? ""
            guard !filename.isEmpty, !seenFilenames.contains(filename) else { continue }
            seenFilenames.insert(filename)
            outputs.append(
                AssetCatalogOutput(filename: filename, width: slot.width, height: slot.height)
            )
        }

        return PreparedAssetCatalog(
            root: root,
            outputs: outputs,
            didFillFilenames: didFillFilenames
        )
    }

    static func write(_ catalog: PreparedAssetCatalog, to url: URL) throws {
        do {
            let data = try JSONSerialization.data(
                withJSONObject: catalog.root,
                options: [.prettyPrinted]
            )
            try data.write(to: url, options: .atomic)
        } catch {
            throw AssetCatalogError.writeFailed(path: url.path, underlying: error)
        }
    }

    private static func parseSize(_ raw: String) -> (width: Int, height: Int)? {
        let parts = raw.lowercased().split(separator: "x")
        guard parts.count == 2,
              let width = Int(parts[0].trimmingCharacters(in: .whitespaces)),
              let height = Int(parts[1].trimmingCharacters(in: .whitespaces)),
              width > 0, height > 0
        else {
            return nil
        }
        return (width, height)
    }

    private static func parseScale(_ raw: String) -> Int? {
        let trimmed = raw.lowercased().trimmingCharacters(in: .whitespaces)
        guard trimmed.hasSuffix("x"),
              let value = Int(trimmed.dropLast()),
              value > 0
        else {
            return nil
        }
        return value
    }

    private static func pixelKey(width: Int, height: Int) -> String {
        "\(width)x\(height)"
    }

    private static func generatedFileName(width: Int, height: Int) -> String {
        if width == height {
            return "Icon-\(width).png"
        }
        return "Icon-\(width)x\(height).png"
    }
}
