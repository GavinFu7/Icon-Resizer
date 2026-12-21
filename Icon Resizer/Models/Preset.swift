//
//  Preset.swift
//  Icon Resizer
//

import Foundation

struct SizeOutput: Identifiable, Codable, Hashable {
    var id: UUID
    var width: Int
    var height: Int
    /// Output path relative to the save folder, e.g. `Icon-180.png` or `mipmap-hdpi/ic_launcher.png`.
    var fileName: String

    init(id: UUID = UUID(), width: Int, height: Int, fileName: String) {
        self.id = id
        self.width = width
        self.height = height
        self.fileName = fileName
    }
}

struct Preset: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var sizes: [SizeOutput]

    init(id: UUID = UUID(), name: String, sizes: [SizeOutput]) {
        self.id = id
        self.name = name
        self.sizes = sizes
    }
}
