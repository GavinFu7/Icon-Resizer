//
//  BuiltinPresets.swift
//  Icon Resizer
//

import Foundation

enum BuiltinPresets {
    static func makeDefaultPresets() -> [Preset] {
        [iosAppIcon, macosAppIcon, androidMipmap]
    }

    static var iosAppIcon: Preset {
        let sizes: [(Int, String)] = [
            (1024, "Icon-1024.png"),
            (180, "Icon-180.png"),
            (167, "Icon-167.png"),
            (152, "Icon-152.png"),
            (120, "Icon-120.png"),
            (87, "Icon-87.png"),
            (80, "Icon-80.png"),
            (76, "Icon-76.png"),
            (60, "Icon-60.png"),
            (58, "Icon-58.png"),
            (40, "Icon-40.png"),
            (29, "Icon-29.png"),
        ]
        return Preset(
            name: "iOS App Icon",
            sizes: sizes.map { SizeOutput(width: $0.0, height: $0.0, fileName: $0.1) }
        )
    }

    static var macosAppIcon: Preset {
        let sizes: [(Int, String)] = [
            (1024, "Icon-1024.png"),
            (512, "Icon-512.png"),
            (256, "Icon-256.png"),
            (128, "Icon-128.png"),
            (64, "Icon-64.png"),
            (32, "Icon-32.png"),
            (16, "Icon-16.png"),
        ]
        return Preset(
            name: "macOS App Icon",
            sizes: sizes.map { SizeOutput(width: $0.0, height: $0.0, fileName: $0.1) }
        )
    }

    static var androidMipmap: Preset {
        let entries: [(Int, String)] = [
            (48, "mipmap-mdpi/ic_launcher.png"),
            (72, "mipmap-hdpi/ic_launcher.png"),
            (96, "mipmap-xhdpi/ic_launcher.png"),
            (144, "mipmap-xxhdpi/ic_launcher.png"),
            (192, "mipmap-xxxhdpi/ic_launcher.png"),
        ]
        return Preset(
            name: "Android mipmap",
            sizes: entries.map { SizeOutput(width: $0.0, height: $0.0, fileName: $0.1) }
        )
    }
}
