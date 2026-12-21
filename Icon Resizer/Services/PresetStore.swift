//
//  PresetStore.swift
//  Icon Resizer
//

import Foundation
import Observation

@Observable
final class PresetStore {
    private static let presetsKey = "presets"
    private static let selectedPresetIDKey = "selectedPresetID"
    private static let saveFolderBookmarkKey = "saveFolderBookmark"

    var presets: [Preset] {
        didSet { savePresets() }
    }

    var selectedPresetID: UUID? {
        didSet {
            if let selectedPresetID {
                UserDefaults.standard.set(selectedPresetID.uuidString, forKey: Self.selectedPresetIDKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.selectedPresetIDKey)
            }
        }
    }

    /// Security-scoped bookmark data for the last chosen save folder.
    private(set) var saveFolderBookmark: Data? {
        didSet {
            if let saveFolderBookmark {
                UserDefaults.standard.set(saveFolderBookmark, forKey: Self.saveFolderBookmarkKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.saveFolderBookmarkKey)
            }
        }
    }

    var selectedPreset: Preset? {
        guard let selectedPresetID else { return presets.first }
        return presets.first { $0.id == selectedPresetID } ?? presets.first
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.presetsKey),
           let decoded = try? JSONDecoder().decode([Preset].self, from: data),
           !decoded.isEmpty {
            presets = decoded
        } else {
            presets = BuiltinPresets.makeDefaultPresets()
            savePresets()
        }

        if let idString = UserDefaults.standard.string(forKey: Self.selectedPresetIDKey),
           let id = UUID(uuidString: idString),
           presets.contains(where: { $0.id == id }) {
            selectedPresetID = id
        } else {
            selectedPresetID = presets.first?.id
        }

        saveFolderBookmark = UserDefaults.standard.data(forKey: Self.saveFolderBookmarkKey)
    }

    func addPreset(_ preset: Preset) {
        presets.append(preset)
        selectedPresetID = preset.id
    }

    func updatePreset(_ preset: Preset) {
        guard let index = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        presets[index] = preset
    }

    func deletePreset(id: UUID) {
        presets.removeAll { $0.id == id }
        if selectedPresetID == id {
            selectedPresetID = presets.first?.id
        }
        if presets.isEmpty {
            presets = BuiltinPresets.makeDefaultPresets()
            selectedPresetID = presets.first?.id
        }
    }

    func duplicatePreset(id: UUID) {
        guard let original = presets.first(where: { $0.id == id }) else { return }
        let copy = Preset(
            name: "\(original.name) 副本",
            sizes: original.sizes.map {
                SizeOutput(width: $0.width, height: $0.height, fileName: $0.fileName)
            }
        )
        addPreset(copy)
    }

    func resetToBuiltins() {
        presets = BuiltinPresets.makeDefaultPresets()
        selectedPresetID = presets.first?.id
    }

    func setSaveFolder(_ url: URL) {
        do {
            let bookmark = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            saveFolderBookmark = bookmark
        } catch {
            // Fallback: still store without security scope if bookmark fails.
            saveFolderBookmark = try? url.bookmarkData(
                options: [],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        }
    }

    /// Resolves the saved folder bookmark. Caller must call `stopAccessingSecurityScopedResource()` when done if `startedAccess` is true.
    func resolveSaveFolder() -> (url: URL, startedAccess: Bool)? {
        guard let bookmark = saveFolderBookmark else { return nil }
        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: bookmark,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            if isStale {
                setSaveFolder(url)
            }
            let started = url.startAccessingSecurityScopedResource()
            return (url, started)
        } catch {
            return nil
        }
    }

    func saveFolderDisplayPath() -> String? {
        guard let resolved = resolveSaveFolder() else { return nil }
        defer {
            if resolved.startedAccess {
                resolved.url.stopAccessingSecurityScopedResource()
            }
        }
        return resolved.url.path
    }

    private func savePresets() {
        guard let data = try? JSONEncoder().encode(presets) else { return }
        UserDefaults.standard.set(data, forKey: Self.presetsKey)
    }
}
