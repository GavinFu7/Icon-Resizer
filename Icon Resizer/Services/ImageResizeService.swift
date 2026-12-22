//
//  ImageResizeService.swift
//  Icon Resizer
//

import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum ImageResizeError: LocalizedError {
    case invalidImage
    case invalidSize(width: Int, height: Int)
    case emptyFileName
    case writeFailed(path: String, underlying: Error?)
    case createDirectoryFailed(path: String, underlying: Error)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "無法讀取圖片。"
        case .invalidSize(let width, let height):
            return "無效尺寸：\(width)×\(height)。"
        case .emptyFileName:
            return "輸出檔名不可為空。"
        case .writeFailed(let path, let underlying):
            if let underlying {
                return "寫入失敗：\(path)\n\(underlying.localizedDescription)"
            }
            return "寫入失敗：\(path)"
        case .createDirectoryFailed(let path, let underlying):
            return "無法建立資料夾：\(path)\n\(underlying.localizedDescription)"
        }
    }
}

struct ConvertResult {
    var writtenCount: Int
    var outputPaths: [String]
}

enum ImageResizeService {
    static func convert(
        sourceURL: URL,
        preset: Preset,
        destinationFolder: URL
    ) throws -> ConvertResult {
        let startedSourceAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if startedSourceAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        guard let sourceImage = NSImage(contentsOf: sourceURL),
              sourceImage.isValid,
              let cgSource = sourceImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
                ?? rasterize(sourceImage)
        else {
            throw ImageResizeError.invalidImage
        }

        var writtenPaths: [String] = []

        for size in preset.sizes {
            guard size.width > 0, size.height > 0 else {
                throw ImageResizeError.invalidSize(width: size.width, height: size.height)
            }

            let trimmedName = size.fileName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else {
                throw ImageResizeError.emptyFileName
            }

            let outputURL = destinationFolder.appendingPathComponent(trimmedName)
            let parent = outputURL.deletingLastPathComponent()
            if parent.path != destinationFolder.path {
                do {
                    try FileManager.default.createDirectory(
                        at: parent,
                        withIntermediateDirectories: true
                    )
                } catch {
                    throw ImageResizeError.createDirectoryFailed(path: parent.path, underlying: error)
                }
            }

            guard let resized = resize(cgImage: cgSource, width: size.width, height: size.height) else {
                throw ImageResizeError.invalidImage
            }

            do {
                try writePNG(resized, to: outputURL)
            } catch {
                throw ImageResizeError.writeFailed(path: outputURL.path, underlying: error)
            }

            writtenPaths.append(outputURL.path)
        }

        return ConvertResult(writtenCount: writtenPaths.count, outputPaths: writtenPaths)
    }

    static func convert(
        sourceURL: URL,
        contentsJSONURL: URL,
        destinationFolder: URL
    ) throws -> ConvertResult {
        let startedSourceAccess = sourceURL.startAccessingSecurityScopedResource()
        let startedJSONAccess = contentsJSONURL.startAccessingSecurityScopedResource()
        let startedFolderAccess = destinationFolder.startAccessingSecurityScopedResource()
        let folderURL = destinationFolder
        defer {
            if startedSourceAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
            if startedJSONAccess {
                contentsJSONURL.stopAccessingSecurityScopedResource()
            }
            if startedFolderAccess {
                destinationFolder.stopAccessingSecurityScopedResource()
            }
        }

        guard let sourceImage = NSImage(contentsOf: sourceURL),
              sourceImage.isValid,
              let cgSource = sourceImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
                ?? rasterize(sourceImage)
        else {
            throw ImageResizeError.invalidImage
        }

        let catalog = try AssetCatalogContents.prepare(from: contentsJSONURL)
        var writtenPaths: [String] = []

        for output in catalog.outputs {
            guard output.width > 0, output.height > 0 else {
                throw ImageResizeError.invalidSize(width: output.width, height: output.height)
            }

            let trimmedName = output.filename.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else {
                throw ImageResizeError.emptyFileName
            }

            let outputURL = folderURL.appendingPathComponent(trimmedName)
            let parent = outputURL.deletingLastPathComponent()
            if parent.path != folderURL.path {
                do {
                    try FileManager.default.createDirectory(
                        at: parent,
                        withIntermediateDirectories: true
                    )
                } catch {
                    throw ImageResizeError.createDirectoryFailed(path: parent.path, underlying: error)
                }
            }

            guard let resized = resize(cgImage: cgSource, width: output.width, height: output.height) else {
                throw ImageResizeError.invalidImage
            }

            do {
                try writePNG(resized, to: outputURL)
            } catch {
                throw ImageResizeError.writeFailed(path: outputURL.path, underlying: error)
            }

            writtenPaths.append(outputURL.path)
        }

        if catalog.didFillFilenames {
            try AssetCatalogContents.write(catalog, to: contentsJSONURL)
        }

        return ConvertResult(writtenCount: writtenPaths.count, outputPaths: writtenPaths)
    }

    private static func resize(cgImage: CGImage, width: Int, height: Int) -> CGImage? {
        let colorSpace = cgImage.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }

    private static func writePNG(_ image: CGImage, to url: URL) throws {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw ImageResizeError.writeFailed(path: url.path, underlying: nil)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw ImageResizeError.writeFailed(path: url.path, underlying: nil)
        }
        do {
            try (data as Data).write(to: url, options: .atomic)
        } catch {
            throw ImageResizeError.writeFailed(path: url.path, underlying: error)
        }
    }

    private static func rasterize(_ image: NSImage) -> CGImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let pixelWidth = Int(size.width.rounded(.up))
        let pixelHeight = Int(size.height.rounded(.up))
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return nil
        }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(
            in: NSRect(origin: .zero, size: size),
            from: .zero,
            operation: .copy,
            fraction: 1.0
        )
        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage
    }
}
