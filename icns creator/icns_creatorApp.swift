//
//  icns_creatorApp.swift
//  icns creator
//
//  Created by alp tugan on 10.08.2023.
//  Update: v2.2 on 07.09.2024
//  Update: v2.4 on 08.09.2024
//  Update: v3.4 on 09.09.2024 -scaleFactor warnings cleared, Thread optimization (waiting)
//  Update: v3.5 on 14.09.2024 -ask for destination path: destinationPath,selectedImageName
//  Update: v3.6.1 on 19.03.2025 -fix blank spaced input issue
//  Update: v3.6.2 on 11.04.2025 - generateCombinedIcns() replaced with safer version
//                               - Rounded corner preview fixed
//                               - runShellCommand2() updated. Image generation might be problematic
//  Copyright © 2024-2026. All rights reserved.

import SwiftUI
import AppKit
import Darwin
import ImageIO
import UniformTypeIdentifiers

// MARK: - Supporting Models

enum IconExportMode: Int, CaseIterable, Identifiable, Sendable {
    case iconset = 0
    case icns = 1

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .iconset: return ".iconset"
        case .icns: return ".icns"
        }
    }
}

enum CanvasBackdrop: String, CaseIterable, Identifiable {
    case auto
    case light
    case dark
    case checkerboard
    case wallpaper

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Auto"
        case .light: return "Light"
        case .dark: return "Dark"
        case .checkerboard: return "Grid"
        case .wallpaper: return "Wallpaper"
        }
    }

    var systemImage: String {
        switch self {
        case .auto: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        case .checkerboard: return "checkerboard.rectangle"
        case .wallpaper: return "photo"
        }
    }
}

enum IconResolution: Int, CaseIterable, Identifiable {
    case r16 = 16
    case r32 = 32
    case r64 = 64
    case r128 = 128
    case r256 = 256
    case r512 = 512
    case r1024 = 1024

    var id: Int { rawValue }

    var label: String {
        "\(rawValue)×\(rawValue)"
    }

    var dpiLabel: String {
        switch self {
        case .r32, .r64, .r256, .r512, .r1024:
            return "144 dpi"
        case .r16, .r128:
            return "72 dpi"
        }
    }
}

struct ExportToast: Equatable {
    let title: String
    let subtitle: String
    let outputURL: URL?
    let revealURLs: [URL]
    let isError: Bool

    init(
        title: String,
        subtitle: String,
        outputURL: URL?,
        revealURLs: [URL]? = nil,
        isError: Bool
    ) {
        self.title = title
        self.subtitle = subtitle
        self.outputURL = outputURL
        if let revealURLs {
            self.revealURLs = revealURLs
        } else if let outputURL {
            self.revealURLs = [outputURL]
        } else {
            self.revealURLs = []
        }
        self.isError = isError
    }
}

struct PersistedRGBA: Codable, Equatable, Sendable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    init(color: NSColor) {
        let converted = color.usingColorSpace(.sRGB)
            ?? color.usingColorSpace(.deviceRGB)
            ?? NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
        self.red = Double(converted.redComponent)
        self.green = Double(converted.greenComponent)
        self.blue = Double(converted.blueComponent)
        self.alpha = Double(converted.alphaComponent)
    }

    var nsColor: NSColor {
        NSColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }

    func matches(_ other: PersistedRGBA, tolerance: Double = 0.005) -> Bool {
        abs(red - other.red) < tolerance
            && abs(green - other.green) < tolerance
            && abs(blue - other.blue) < tolerance
            && abs(alpha - other.alpha) < tolerance
    }
}

struct PersistedAppSettings: Codable, Equatable, Sendable {
    var enableRoundedCorners: Bool = true
    var enableIconShadow: Bool = true
    var enablePadding: Bool = true
    var backgroundColor: PersistedRGBA = PersistedRGBA(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
    var colorOption: String = "white"
    var savedSwatches: [PersistedRGBA] = PersistedAppSettings.defaultSwatches
    var exportModeRawValue: Int = IconExportMode.iconset.rawValue
    var selectedResolutions: [Int] = IconResolution.allCases.map(\.rawValue)
    var canvasBackdropRawValue: String = CanvasBackdrop.auto.rawValue
    var showIconGrid: Bool = false
    var showDockPreview: Bool = false
    var showInspector: Bool = true
    var destinationPath: String = ""
    var imageScale: Double = 1.0
    var previewScale: Double? = nil

    static let defaultSwatches: [PersistedRGBA] = [
        PersistedRGBA(red: 0.99, green: 0.93, blue: 0.80, alpha: 1.0),
        PersistedRGBA(red: 0.67, green: 0.87, blue: 0.56, alpha: 1.0),
        PersistedRGBA(red: 0.92, green: 0.96, blue: 0.62, alpha: 1.0),
        PersistedRGBA(red: 0.97, green: 0.77, blue: 0.65, alpha: 1.0),
        PersistedRGBA(red: 0.80, green: 0.12, blue: 0.08, alpha: 1.0),
        PersistedRGBA(red: 0.51, green: 0.71, blue: 0.97, alpha: 1.0)
    ]

    static let defaults = PersistedAppSettings()

    init(
        enableRoundedCorners: Bool = true,
        enableIconShadow: Bool = true,
        enablePadding: Bool = true,
        backgroundColor: PersistedRGBA = PersistedRGBA(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        colorOption: String = "white",
        savedSwatches: [PersistedRGBA] = PersistedAppSettings.defaultSwatches,
        exportModeRawValue: Int = IconExportMode.iconset.rawValue,
        selectedResolutions: [Int] = IconResolution.allCases.map(\.rawValue),
        canvasBackdropRawValue: String = CanvasBackdrop.auto.rawValue,
        showIconGrid: Bool = false,
        showDockPreview: Bool = false,
        showInspector: Bool = true,
        destinationPath: String = "",
        imageScale: Double = 1.0,
        previewScale: Double? = nil
    ) {
        self.enableRoundedCorners = enableRoundedCorners
        self.enableIconShadow = enableIconShadow
        self.enablePadding = enablePadding
        self.backgroundColor = backgroundColor
        self.colorOption = colorOption
        self.savedSwatches = savedSwatches
        self.exportModeRawValue = exportModeRawValue
        self.selectedResolutions = selectedResolutions
        self.canvasBackdropRawValue = canvasBackdropRawValue
        self.showIconGrid = showIconGrid
        self.showDockPreview = showDockPreview
        self.showInspector = showInspector
        self.destinationPath = destinationPath
        self.imageScale = imageScale
        self.previewScale = previewScale
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let d = Self.defaults
        enableRoundedCorners = try container.decodeIfPresent(Bool.self, forKey: .enableRoundedCorners) ?? d.enableRoundedCorners
        enableIconShadow = try container.decodeIfPresent(Bool.self, forKey: .enableIconShadow) ?? d.enableIconShadow
        enablePadding = try container.decodeIfPresent(Bool.self, forKey: .enablePadding) ?? d.enablePadding
        backgroundColor = try container.decodeIfPresent(PersistedRGBA.self, forKey: .backgroundColor) ?? d.backgroundColor
        colorOption = try container.decodeIfPresent(String.self, forKey: .colorOption) ?? d.colorOption
        savedSwatches = try container.decodeIfPresent([PersistedRGBA].self, forKey: .savedSwatches) ?? d.savedSwatches
        exportModeRawValue = try container.decodeIfPresent(Int.self, forKey: .exportModeRawValue) ?? d.exportModeRawValue
        selectedResolutions = try container.decodeIfPresent([Int].self, forKey: .selectedResolutions) ?? d.selectedResolutions
        canvasBackdropRawValue = try container.decodeIfPresent(String.self, forKey: .canvasBackdropRawValue) ?? d.canvasBackdropRawValue
        showIconGrid = try container.decodeIfPresent(Bool.self, forKey: .showIconGrid) ?? d.showIconGrid
        showDockPreview = try container.decodeIfPresent(Bool.self, forKey: .showDockPreview) ?? d.showDockPreview
        showInspector = try container.decodeIfPresent(Bool.self, forKey: .showInspector) ?? d.showInspector
        destinationPath = try container.decodeIfPresent(String.self, forKey: .destinationPath) ?? d.destinationPath
        let decodedScale = try container.decodeIfPresent(Double.self, forKey: .imageScale) ?? d.imageScale
        imageScale = GlobalVariables.clampedImageScale(decodedScale)
        if let decodedPreview = try container.decodeIfPresent(Double.self, forKey: .previewScale) {
            previewScale = GlobalVariables.clampedPreviewScale(decodedPreview, maxScale: 20.0)
        } else {
            previewScale = nil
        }
    }
}

// MARK: - Application State

@MainActor
final class GlobalVariables: ObservableObject {
    @Published var isToggled_All = true
    @Published var isToggled_16 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var isToggled_32 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var isToggled_64 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var isToggled_128 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var isToggled_256 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var isToggled_512 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var isToggled_1024 = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }

    @Published var imagePath: String?
    @Published var outputText = ""
    @Published var outputText2 = ""

    @Published var dragOver: Bool = false
    @Published var selectedImage: NSImage? = nil

    // Options
    nonisolated static let minImageScale: Double = 0.25
    nonisolated static let maxImageScale: Double = 2.00
    nonisolated static let defaultImageScale: Double = 1.00
    nonisolated static let imageScaleStep: Double = 0.05

    nonisolated static let minPreviewScale: Double = 0.50
    nonisolated static let maxPreviewScale: Double = 8.00
    nonisolated static let previewScaleStep: Double = 0.25
    nonisolated static let fallbackSystemIconSize: CGFloat = 64.0
    nonisolated static let fallbackDesktopIconSize: CGFloat = 64.0
    nonisolated static let fallbackDockIconSize: CGFloat = 48.0

    @Published var enableRoundedCorners: Bool = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var enableIconShadow: Bool = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var enablePadding: Bool = true { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var imageScale: Double = GlobalVariables.defaultImageScale {
        didSet {
            let clamped = Self.clampedImageScale(imageScale)
            if abs(clamped - imageScale) > 0.0001 {
                imageScale = clamped
                return
            }
            if !isRestoringSettings {
                scheduleDebouncedSave()
            }
        }
    }

    // Color Selection
    @Published var selectedBackgroundColor: NSColor = NSColor(white: 1.0, alpha: 1.0) {
        didSet {
            if !isRestoringSettings {
                scheduleDebouncedSave()
            }
        }
    }
    @Published var colorOption: String = "white" { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var savedSwatches: [NSColor] = PersistedAppSettings.defaultSwatches.map(\.nsColor) {
        didSet {
            if !isRestoringSettings {
                saveSettingsNow()
            }
        }
    }

    // Destination Path
    @Published var destinationPath = ""
    @Published var selectedImageName = ""

    // Modern UI State
    @Published var exportMode: IconExportMode = .iconset { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var canvasBackdrop: CanvasBackdrop = .auto {
        didSet {
            if canvasBackdrop == .wallpaper {
                refreshDesktopWallpaper()
            }
            if !isRestoringSettings {
                saveSettingsNow()
            }
        }
    }
    @Published var showIconGrid: Bool = false { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var showDockPreview: Bool = false { didSet { if !isRestoringSettings { saveSettingsNow() } } }
    @Published var showInspector: Bool = true { didSet { if !isRestoringSettings { scheduleDebouncedSave() } } }
    @Published var previewScale: Double? = nil {
        didSet {
            if let value = previewScale {
                let clamped = Self.clampedPreviewScale(value, maxScale: max(Self.maxPreviewScale, 20.0))
                if abs(clamped - value) > 0.0001 {
                    previewScale = clamped
                    return
                }
            }
            if !isRestoringSettings {
                scheduleDebouncedSave()
            }
        }
    }
    @Published private(set) var systemAppIconSize: CGFloat = GlobalVariables.fallbackDockIconSize
    @Published private(set) var systemAppIconSizeFromDock: Bool = false
    @Published private(set) var systemDesktopIconSize: CGFloat = GlobalVariables.fallbackDesktopIconSize
    @Published private(set) var systemDesktopIconSizeFromFinder: Bool = false
    @Published private(set) var desktopWallpaperImage: NSImage? = nil
    @Published var isSamplingImageColor: Bool = false
    @Published var colorSampleCompletedCount: Int = 0
    @Published var isExporting: Bool = false
    @Published var exportToast: ExportToast? = nil
    @Published var imagePixelSize: CGSize? = nil
    @Published var selectedImageHasTransparency: Bool = false
    @Published var rememberUserSettings: Bool {
        didSet {
            defaults.set(rememberUserSettings, forKey: PersistenceKeys.rememberUserSettings)
            if rememberUserSettings {
                saveSettingsNow()
            } else {
                pendingSaveTask?.cancel()
                pendingSaveTask = nil
                defaults.removeObject(forKey: PersistenceKeys.savedSettings)
            }
        }
    }
    @Published var revealInFinderAfterExport: Bool {
        didSet {
            defaults.set(revealInFinderAfterExport, forKey: PersistenceKeys.revealInFinderAfterExport)
        }
    }
    @Published var rememberLastOpenLocation: Bool {
        didSet {
            defaults.set(rememberLastOpenLocation, forKey: PersistenceKeys.rememberLastOpenLocation)
        }
    }
    @Published var defaultOpenLocation: String {
        didSet {
            let normalized = Self.normalizedDirectoryPath(defaultOpenLocation)
            if normalized != defaultOpenLocation {
                defaultOpenLocation = normalized
                return
            }
            defaults.set(defaultOpenLocation, forKey: PersistenceKeys.defaultOpenLocation)
        }
    }
    @Published var lastOpenLocation: String {
        didSet {
            let normalized = Self.normalizedDirectoryPath(lastOpenLocation)
            if normalized != lastOpenLocation {
                lastOpenLocation = normalized
                return
            }
            defaults.set(lastOpenLocation, forKey: PersistenceKeys.lastOpenLocation)
        }
    }
    @Published var rememberLastSaveLocation: Bool {
        didSet {
            defaults.set(rememberLastSaveLocation, forKey: PersistenceKeys.rememberLastSaveLocation)
        }
    }
    @Published var defaultSaveLocation: String {
        didSet {
            let normalized = Self.normalizedDirectoryPath(defaultSaveLocation)
            if normalized != defaultSaveLocation {
                defaultSaveLocation = normalized
                return
            }
            defaults.set(defaultSaveLocation, forKey: PersistenceKeys.defaultSaveLocation)
        }
    }
    @Published var lastSaveLocation: String {
        didSet {
            let normalized = Self.normalizedDirectoryPath(lastSaveLocation)
            if normalized != lastSaveLocation {
                lastSaveLocation = normalized
                return
            }
            defaults.set(lastSaveLocation, forKey: PersistenceKeys.lastSaveLocation)
        }
    }

    private enum PersistenceKeys {
        static let savedSettings = "icnsCreator.savedSettings.v1"
        static let rememberUserSettings = "icnsCreator.rememberUserSettings"
        static let revealInFinderAfterExport = "icnsCreator.revealInFinderAfterExport"
        static let rememberLastOpenLocation = "icnsCreator.rememberLastOpenLocation"
        static let defaultOpenLocation = "icnsCreator.defaultOpenLocation"
        static let lastOpenLocation = "icnsCreator.lastOpenLocation"
        static let rememberLastSaveLocation = "icnsCreator.rememberLastSaveLocation"
        static let defaultSaveLocation = "icnsCreator.defaultSaveLocation"
        static let lastSaveLocation = "icnsCreator.lastSaveLocation"
    }

    private let defaults: UserDefaults
    private var isRestoringSettings = false
    private var pendingSaveTask: Task<Void, Never>?
    private var imageBitmapRep: NSBitmapImageRep?
    private var toastDismissTask: Task<Void, Never>?
    private var loadedWallpaperKey: String? = nil
    private var wallpaperLoadTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: PersistenceKeys.rememberUserSettings) == nil {
            self.rememberUserSettings = true
        } else {
            self.rememberUserSettings = defaults.bool(forKey: PersistenceKeys.rememberUserSettings)
        }
        if defaults.object(forKey: PersistenceKeys.revealInFinderAfterExport) == nil {
            self.revealInFinderAfterExport = true
        } else {
            self.revealInFinderAfterExport = defaults.bool(forKey: PersistenceKeys.revealInFinderAfterExport)
        }
        if defaults.object(forKey: PersistenceKeys.rememberLastOpenLocation) == nil {
            self.rememberLastOpenLocation = true
        } else {
            self.rememberLastOpenLocation = defaults.bool(forKey: PersistenceKeys.rememberLastOpenLocation)
        }
        self.defaultOpenLocation = Self.normalizedDirectoryPath(
            defaults.string(forKey: PersistenceKeys.defaultOpenLocation) ?? ""
        )
        self.lastOpenLocation = Self.normalizedDirectoryPath(
            defaults.string(forKey: PersistenceKeys.lastOpenLocation) ?? ""
        )
        if defaults.object(forKey: PersistenceKeys.rememberLastSaveLocation) == nil {
            self.rememberLastSaveLocation = true
        } else {
            self.rememberLastSaveLocation = defaults.bool(forKey: PersistenceKeys.rememberLastSaveLocation)
        }
        self.defaultSaveLocation = Self.normalizedDirectoryPath(
            defaults.string(forKey: PersistenceKeys.defaultSaveLocation) ?? ""
        )
        if defaults.object(forKey: PersistenceKeys.lastSaveLocation) != nil {
            self.lastSaveLocation = Self.normalizedDirectoryPath(
                defaults.string(forKey: PersistenceKeys.lastSaveLocation) ?? ""
            )
        } else if let data = defaults.data(forKey: PersistenceKeys.savedSettings),
                  let legacy = try? JSONDecoder().decode(PersistedAppSettings.self, from: data) {
            let migrated = Self.normalizedDirectoryPath(legacy.destinationPath)
            self.lastSaveLocation = migrated
            if !migrated.isEmpty {
                defaults.set(migrated, forKey: PersistenceKeys.lastSaveLocation)
            }
        } else {
            self.lastSaveLocation = ""
        }
        refreshSystemAppIconSize()
        if self.rememberUserSettings {
            loadSavedSettings()
        }
        self.destinationPath = self.lastSaveLocation
        if canvasBackdrop == .wallpaper {
            refreshDesktopWallpaper()
        }
    }

    var selectedResolutions: [Int] {
        IconResolution.allCases.compactMap { res in
            isResolutionEnabled(res) ? res.rawValue : nil
        }
    }

    var hasSelectedResolutions: Bool {
        !selectedResolutions.isEmpty
    }

    var canExport: Bool {
        selectedImage != nil && !isExporting && (exportMode == .iconset || hasSelectedResolutions)
    }

    var isInspectorVisible: Bool {
        selectedImage != nil && showInspector
    }

    var defaultExportFileName: String {
        Self.defaultExportFileName(for: selectedImageName)
    }

    static func defaultExportFileName(for importedName: String) -> String {
        let trimmed = importedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "icon" }
        if trimmed.lowercased().hasPrefix("icon-") {
            return trimmed
        }
        return "icon-\(trimmed)"
    }

    static func sanitizedExportFileName(_ rawInput: String, fallback: String) -> String {
        let safeFallback = fallback.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedFallback = safeFallback.isEmpty ? "icon" : safeFallback

        var cleaned = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .unicodeScalars
            .filter { $0.value >= 32 && $0.value != 127 }
            .map(String.init)
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)

        while true {
            let lower = cleaned.lowercased()
            if lower.hasSuffix(".iconset") {
                cleaned = String(cleaned.dropLast(".iconset".count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } else if lower.hasSuffix(".icns") {
                cleaned = String(cleaned.dropLast(".icns".count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                break
            }
        }

        while cleaned.hasPrefix(".") {
            cleaned.removeFirst()
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)

        return cleaned.isEmpty ? resolvedFallback : cleaned
    }

    func loadImage(from url: URL) {
        guard let image = NSImage(contentsOf: url) else {
            showToast(
                ExportToast(
                    title: "Unsupported File",
                    subtitle: "Could not load “\(url.lastPathComponent)” as an image.",
                    outputURL: nil,
                    isError: true
                )
            )
            return
        }

        let pixelSize = Self.resolvePixelSize(for: image)
        let bitmapRep = Self.makeBitmapRep(for: image)
        self.imageBitmapRep = bitmapRep
        self.selectedImageHasTransparency = Self.detectTransparency(in: bitmapRep)
        self.selectedImage = image
        self.imagePath = url.path
        self.selectedImageName = url.deletingPathExtension().lastPathComponent
        self.imagePixelSize = pixelSize
        self.isSamplingImageColor = false
        self.dismissToast()
    }

    func clearImage() {
        selectedImage = nil
        imagePath = nil
        selectedImageName = ""
        imagePixelSize = nil
        selectedImageHasTransparency = false
        imageBitmapRep = nil
        isSamplingImageColor = false
    }

    nonisolated static func clampedImageScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultImageScale }
        let clamped = min(max(value, minImageScale), maxImageScale)
        return (clamped * 100.0).rounded() / 100.0
    }

    nonisolated static func parseImageScale(_ raw: String) -> Double? {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }

        let isPercentage = cleaned.hasSuffix("%")
        if isPercentage {
            cleaned.removeLast()
        }

        cleaned = cleaned
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "×", with: "")
            .replacingOccurrences(of: "x", with: "")
            .replacingOccurrences(of: "X", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let parsed = Double(cleaned), parsed.isFinite else { return nil }
        let value = isPercentage ? (parsed / 100.0) : parsed
        return clampedImageScale(value)
    }

    nonisolated static func formattedImageScale(_ value: Double) -> String {
        String(format: "%.2f", clampedImageScale(value))
    }

    func resetImageScale() {
        imageScale = Self.defaultImageScale
    }

    func stepImageScale(by delta: Double) {
        imageScale = Self.clampedImageScale(imageScale + delta)
    }

    nonisolated static func applePaddedArtworkSize(for canvasSize: Int) -> Int {
        switch canvasSize {
        case 1024: return 824
        case 512: return 412
        case 256: return 206
        case 128: return 104
        case 64: return 52
        case 48: return 40
        case 32: return 26
        case 16: return 14
        default:
            return Int(round(applePaddedArtworkSize(for: CGFloat(canvasSize))))
        }
    }

    nonisolated static func applePaddedArtworkSize(for canvasSize: CGFloat) -> CGFloat {
        let ratio: CGFloat
        if canvasSize <= 16 {
            ratio = 14.0 / 16.0
        } else if canvasSize <= 32 {
            ratio = 26.0 / 32.0
        } else if canvasSize <= 48 {
            ratio = 40.0 / 48.0
        } else if canvasSize <= 128 {
            ratio = 52.0 / 64.0
        } else if canvasSize < 256 {
            let t = (canvasSize - 128.0) / 128.0
            ratio = (104.0 / 128.0) * (1.0 - t) + (824.0 / 1024.0) * t
        } else {
            ratio = 824.0 / 1024.0
        }
        return min(canvasSize, max(2, round((canvasSize * ratio) / 2.0) * 2.0))
    }

    var activeReferenceIconSize: CGFloat {
        showDockPreview ? systemAppIconSize : systemDesktopIconSize
    }

    var activeReferenceLabel: String {
        if showDockPreview {
            return systemAppIconSizeFromDock ? "Dock size" : "Standard Dock"
        }
        return systemDesktopIconSizeFromFinder ? "Desktop size" : "Standard Desktop"
    }

    nonisolated static func readSystemDockIconSize(fallback: CGFloat = fallbackDockIconSize) -> (size: CGFloat, isFromDock: Bool) {
        if let raw = CFPreferencesCopyAppValue("tilesize" as CFString, "com.apple.dock" as CFString) as? NSNumber {
            let value = CGFloat(raw.doubleValue.rounded())
            if value >= 16.0 && value <= 128.0 {
                return (value, true)
            }
        }
        return (fallback, false)
    }

    nonisolated static func readSystemDesktopIconSize(fallback: CGFloat = fallbackDesktopIconSize) -> (size: CGFloat, isFromFinder: Bool) {
        if let settings = CFPreferencesCopyAppValue("DesktopViewSettings" as CFString, "com.apple.finder" as CFString) as? [String: Any],
           let iconView = settings["IconViewSettings"] as? [String: Any],
           let raw = iconView["iconSize"] as? NSNumber {
            let value = CGFloat(raw.doubleValue.rounded())
            if value >= 16.0 && value <= 128.0 {
                return (value, true)
            }
        }
        return (fallback, false)
    }

    nonisolated static func resolveWallpaperFileURL(for screen: NSScreen? = nil) -> URL? {
        guard let targetScreen = screen ?? NSScreen.main ?? NSScreen.screens.first,
              let rawURL = NSWorkspace.shared.desktopImageURL(for: targetScreen) else {
            return nil
        }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: rawURL.path, isDirectory: &isDir) else {
            return nil
        }
        if isDir.boolValue {
            let supported: Set<String> = ["heic", "jpg", "jpeg", "png", "tiff", "tif", "webp"]
            let files = (try? FileManager.default.contentsOfDirectory(at: rawURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
            return files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }).first {
                supported.contains($0.pathExtension.lowercased())
            }
        }
        return rawURL
    }

    nonisolated static func loadDesktopWallpaperCGImage(from url: URL, maxPixelSize: Int = 1600) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    nonisolated static func loadDesktopWallpaperThumbnail(from url: URL, maxPixelSize: Int = 1600) -> NSImage? {
        guard let cgImage = loadDesktopWallpaperCGImage(from: url, maxPixelSize: maxPixelSize) else {
            return nil
        }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }

    nonisolated static func clampedPreviewScale(_ value: Double, maxScale: Double = maxPreviewScale) -> Double {
        guard value.isFinite else { return 1.0 }
        let upper = max(maxPreviewScale, maxScale)
        let clamped = min(max(value, minPreviewScale), upper)
        return (clamped * 100.0).rounded() / 100.0
    }

    nonisolated static func parsePreviewScale(_ raw: String, maxScale: Double = maxPreviewScale) -> Double? {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }

        let isPercentage = cleaned.hasSuffix("%")
        if isPercentage {
            cleaned.removeLast()
        }

        cleaned = cleaned
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "×", with: "")
            .replacingOccurrences(of: "x", with: "")
            .replacingOccurrences(of: "X", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let parsed = Double(cleaned), parsed.isFinite else { return nil }
        let value = isPercentage ? (parsed / 100.0) : parsed
        return clampedPreviewScale(value, maxScale: maxScale)
    }

    nonisolated static func formattedPreviewScale(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    func refreshSystemAppIconSize() {
        let dock = Self.readSystemDockIconSize()
        systemAppIconSize = dock.size
        systemAppIconSizeFromDock = dock.isFromDock

        let desktop = Self.readSystemDesktopIconSize()
        systemDesktopIconSize = desktop.size
        systemDesktopIconSizeFromFinder = desktop.isFromFinder

        if canvasBackdrop == .wallpaper {
            refreshDesktopWallpaper()
        }
    }

    func refreshDesktopWallpaper(force: Bool = false) {
        guard let url = Self.resolveWallpaperFileURL() else {
            loadedWallpaperKey = nil
            desktopWallpaperImage = nil
            return
        }

        let modTimestamp: TimeInterval
        if let values = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
           let date = values.contentModificationDate {
            modTimestamp = date.timeIntervalSinceReferenceDate
        } else {
            modTimestamp = 0
        }
        let cacheKey = "\(url.path)|\(modTimestamp)"
        if !force, cacheKey == loadedWallpaperKey, desktopWallpaperImage != nil {
            return
        }

        wallpaperLoadTask?.cancel()
        wallpaperLoadTask = Task { [weak self] in
            let cgImage = await Task.detached(priority: .userInitiated) {
                Self.loadDesktopWallpaperCGImage(from: url, maxPixelSize: 1600)
            }.value
            guard !Task.isCancelled, let self else { return }
            self.loadedWallpaperKey = cacheKey
            self.desktopWallpaperImage = cgImage.map {
                NSImage(cgImage: $0, size: NSSize(width: $0.width, height: $0.height))
            }
        }
    }

    func resetPreviewScale() {
        previewScale = nil
    }

    func stepPreviewScale(by delta: Double, fitScale: Double, maxScale: Double) {
        let current = previewScale ?? fitScale
        previewScale = Self.clampedPreviewScale(current + delta, maxScale: maxScale)
    }

    func sampleImageColor(at localPoint: CGPoint, in boxSize: CGFloat) -> NSColor? {
        guard let bitmapRep = imageBitmapRep,
              boxSize > 0,
              bitmapRep.pixelsWide > 0,
              bitmapRep.pixelsHigh > 0 else {
            return nil
        }

        let imgW = CGFloat(bitmapRep.pixelsWide)
        let imgH = CGFloat(bitmapRep.pixelsHigh)
        let effectiveScale = max(boxSize / imgW, boxSize / imgH) * CGFloat(imageScale)
        guard effectiveScale > 0 else { return nil }
        let originX = (boxSize - imgW * effectiveScale) / 2.0
        let originY = (boxSize - imgH * effectiveScale) / 2.0

        let px = Int(floor((localPoint.x - originX) / effectiveScale))
        let py = Int(floor((localPoint.y - originY) / effectiveScale))
        guard px >= 0, px < bitmapRep.pixelsWide, py >= 0, py < bitmapRep.pixelsHigh else {
            return nil
        }

        guard let sampled = bitmapRep.colorAt(x: px, y: py)?.usingColorSpace(.sRGB) else {
            return nil
        }
        if sampled.alphaComponent > 0.05 {
            return NSColor(
                srgbRed: sampled.redComponent,
                green: sampled.greenComponent,
                blue: sampled.blueComponent,
                alpha: 1.0
            )
        }
        return .clear
    }

    func addSavedSwatch(_ color: NSColor) {
        guard let newSRGB = color.usingColorSpace(.sRGB) else { return }
        let alreadyExists = savedSwatches.contains { existing in
            guard let oldSRGB = existing.usingColorSpace(.sRGB) else { return false }
            let tolerance: CGFloat = 0.02
            return abs(oldSRGB.redComponent - newSRGB.redComponent) < tolerance
                && abs(oldSRGB.greenComponent - newSRGB.greenComponent) < tolerance
                && abs(oldSRGB.blueComponent - newSRGB.blueComponent) < tolerance
                && abs(oldSRGB.alphaComponent - newSRGB.alphaComponent) < tolerance
        }
        guard !alreadyExists else { return }
        if savedSwatches.count >= 9 {
            savedSwatches.removeFirst()
        }
        savedSwatches.append(newSRGB)
    }

    func removeSavedSwatch(at index: Int) {
        guard savedSwatches.indices.contains(index) else { return }
        savedSwatches.remove(at: index)
    }

    func isResolutionEnabled(_ res: IconResolution) -> Bool {
        switch res {
        case .r16: return isToggled_16
        case .r32: return isToggled_32
        case .r64: return isToggled_64
        case .r128: return isToggled_128
        case .r256: return isToggled_256
        case .r512: return isToggled_512
        case .r1024: return isToggled_1024
        }
    }

    var hasCustomSettings: Bool {
        let d = PersistedAppSettings.defaults
        if enableRoundedCorners != d.enableRoundedCorners
            || enableIconShadow != d.enableIconShadow
            || enablePadding != d.enablePadding
            || abs(imageScale - d.imageScale) > 0.005
            || exportMode.rawValue != d.exportModeRawValue
            || canvasBackdrop.rawValue != d.canvasBackdropRawValue
            || showIconGrid != d.showIconGrid
            || showDockPreview != d.showDockPreview
            || showInspector != d.showInspector
            || Set(selectedResolutions) != Set(d.selectedResolutions) {
            return true
        }
        switch (previewScale, d.previewScale) {
        case (nil, nil):
            break
        case let (lhs?, rhs?):
            if abs(lhs - rhs) > 0.005 { return true }
        default:
            return true
        }
        if !PersistedRGBA(color: selectedBackgroundColor).matches(d.backgroundColor) {
            return true
        }
        let currentSwatches = savedSwatches.map(PersistedRGBA.init(color:))
        if currentSwatches.count != d.savedSwatches.count {
            return true
        }
        for (lhs, rhs) in zip(currentSwatches, d.savedSwatches) where !lhs.matches(rhs) {
            return true
        }
        return false
    }

    func saveSettingsNow() {
        guard !isRestoringSettings, rememberUserSettings else { return }
        pendingSaveTask?.cancel()
        pendingSaveTask = nil

        if let data = try? JSONEncoder().encode(currentPersistedSettings()) {
            defaults.set(data, forKey: PersistenceKeys.savedSettings)
        }
    }

    func resetSettingsToDefaults() {
        pendingSaveTask?.cancel()
        pendingSaveTask = nil

        isRestoringSettings = true
        apply(PersistedAppSettings.defaults)
        defaults.removeObject(forKey: PersistenceKeys.savedSettings)
        isRestoringSettings = false

        showToast(
            ExportToast(
                title: "Settings Reset",
                subtitle: "Restored default appearance and export preferences.",
                outputURL: nil,
                isError: false
            )
        )
    }

    private func scheduleDebouncedSave() {
        guard !isRestoringSettings, rememberUserSettings else { return }
        pendingSaveTask?.cancel()
        pendingSaveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 150_000_000)
            guard !Task.isCancelled else { return }
            self?.saveSettingsNow()
        }
    }

    private func loadSavedSettings() {
        guard let data = defaults.data(forKey: PersistenceKeys.savedSettings),
              let decoded = try? JSONDecoder().decode(PersistedAppSettings.self, from: data) else {
            return
        }
        isRestoringSettings = true
        defer { isRestoringSettings = false }
        apply(decoded)
    }

    private func apply(_ settings: PersistedAppSettings) {
        enableRoundedCorners = settings.enableRoundedCorners
        enableIconShadow = settings.enableIconShadow
        enablePadding = settings.enablePadding
        imageScale = Self.clampedImageScale(settings.imageScale)
        selectedBackgroundColor = settings.backgroundColor.nsColor
        colorOption = settings.colorOption
        savedSwatches = settings.savedSwatches.map(\.nsColor)
        exportMode = IconExportMode(rawValue: settings.exportModeRawValue) ?? .iconset
        canvasBackdrop = CanvasBackdrop(rawValue: settings.canvasBackdropRawValue) ?? .auto
        showIconGrid = settings.showIconGrid
        showDockPreview = settings.showDockPreview
        showInspector = settings.showInspector
        if let savedPreview = settings.previewScale {
            previewScale = Self.clampedPreviewScale(savedPreview, maxScale: max(Self.maxPreviewScale, 20.0))
        } else {
            previewScale = nil
        }

        let enabledSet = Set(settings.selectedResolutions)
        isToggled_16 = enabledSet.contains(IconResolution.r16.rawValue)
        isToggled_32 = enabledSet.contains(IconResolution.r32.rawValue)
        isToggled_64 = enabledSet.contains(IconResolution.r64.rawValue)
        isToggled_128 = enabledSet.contains(IconResolution.r128.rawValue)
        isToggled_256 = enabledSet.contains(IconResolution.r256.rawValue)
        isToggled_512 = enabledSet.contains(IconResolution.r512.rawValue)
        isToggled_1024 = enabledSet.contains(IconResolution.r1024.rawValue)
        isToggled_All = IconResolution.allCases.allSatisfy { enabledSet.contains($0.rawValue) }
    }

    private func currentPersistedSettings() -> PersistedAppSettings {
        PersistedAppSettings(
            enableRoundedCorners: enableRoundedCorners,
            enableIconShadow: enableIconShadow,
            enablePadding: enablePadding,
            backgroundColor: PersistedRGBA(color: selectedBackgroundColor),
            colorOption: colorOption,
            savedSwatches: savedSwatches.map(PersistedRGBA.init(color:)),
            exportModeRawValue: exportMode.rawValue,
            selectedResolutions: selectedResolutions,
            canvasBackdropRawValue: canvasBackdrop.rawValue,
            showIconGrid: showIconGrid,
            showDockPreview: showDockPreview,
            showInspector: showInspector,
            destinationPath: destinationPath,
            imageScale: imageScale,
            previewScale: previewScale
        )
    }

    func setResolution(_ res: IconResolution, enabled: Bool) {
        isRestoringSettings = true
        switch res {
        case .r16: isToggled_16 = enabled
        case .r32: isToggled_32 = enabled
        case .r64: isToggled_64 = enabled
        case .r128: isToggled_128 = enabled
        case .r256: isToggled_256 = enabled
        case .r512: isToggled_512 = enabled
        case .r1024: isToggled_1024 = enabled
        }
        isToggled_All = IconResolution.allCases.allSatisfy { isResolutionEnabled($0) }
        isRestoringSettings = false
        saveSettingsNow()
    }

    func toggleAllResolutions(_ enabled: Bool) {
        isRestoringSettings = true
        isToggled_All = enabled
        isToggled_16 = enabled
        isToggled_32 = enabled
        isToggled_64 = enabled
        isToggled_128 = enabled
        isToggled_256 = enabled
        isToggled_512 = enabled
        isToggled_1024 = enabled
        isRestoringSettings = false
        saveSettingsNow()
    }

    func showToast(_ toast: ExportToast) {
        toastDismissTask?.cancel()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
            exportToast = toast
        }
        guard !toast.isError else { return }
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled else { return }
            self?.dismissToast()
        }
    }

    func dismissToast() {
        toastDismissTask?.cancel()
        toastDismissTask = nil
        withAnimation(.easeOut(duration: 0.2)) {
            exportToast = nil
        }
    }

    nonisolated static var realUserHomePath: String {
        if let pw = getpwuid(getuid()), let dirPtr = pw.pointee.pw_dir {
            let raw = String(cString: dirPtr)
            let normalized = normalizedDirectoryPath(raw)
            if !normalized.isEmpty {
                return normalized
            }
        }
        let fallback = normalizedDirectoryPath(NSHomeDirectory())
        return fallback.isEmpty ? "/" : fallback
    }

    nonisolated static var realUserHomeDirectoryURL: URL {
        URL(fileURLWithPath: realUserHomePath, isDirectory: true)
    }

    nonisolated static func normalizedDirectoryPath(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return URL(fileURLWithPath: trimmed, isDirectory: true).standardizedFileURL.path
    }

    nonisolated static func displayLocationPath(_ raw: String) -> String {
        let normalized = normalizedDirectoryPath(raw)
        guard !normalized.isEmpty else { return "Home Folder (~)" }
        let home = normalizedDirectoryPath(realUserHomePath)
        if normalized == home {
            return "Home Folder (~)"
        }
        if home != "/", normalized.hasPrefix(home + "/") {
            return "~" + String(normalized.dropFirst(home.count))
        }
        return normalized
    }

    func resolvedOpenDirectoryURL() -> URL {
        let raw = rememberLastOpenLocation ? lastOpenLocation : defaultOpenLocation
        let candidate = Self.normalizedDirectoryPath(raw)
        return !candidate.isEmpty
            ? URL(fileURLWithPath: candidate, isDirectory: true)
            : Self.realUserHomeDirectoryURL
    }

    func resolvedSaveDirectoryURL() -> URL {
        let raw = rememberLastSaveLocation ? lastSaveLocation : defaultSaveLocation
        let candidate = Self.normalizedDirectoryPath(raw)
        return !candidate.isEmpty
            ? URL(fileURLWithPath: candidate, isDirectory: true)
            : Self.realUserHomeDirectoryURL
    }

    func recordOpenedImageLocation(for imageURL: URL) {
        guard rememberLastOpenLocation else { return }
        let folderPath = Self.normalizedDirectoryPath(imageURL.deletingLastPathComponent().path)
        guard !folderPath.isEmpty else { return }
        lastOpenLocation = folderPath
    }

    func recordSavedExportLocation(for targetURL: URL) {
        let folderPath = Self.normalizedDirectoryPath(targetURL.deletingLastPathComponent().path)
        destinationPath = folderPath
        guard rememberLastSaveLocation, !folderPath.isEmpty else { return }
        lastSaveLocation = folderPath
    }

    func clearDefaultOpenLocation() {
        defaultOpenLocation = ""
    }

    func clearDefaultSaveLocation() {
        defaultSaveLocation = ""
    }

    func chooseDefaultOpenLocation() {
        let seed = defaultOpenLocation.isEmpty ? lastOpenLocation : defaultOpenLocation
        presentDirectoryPicker(
            title: "Choose Default Open Location",
            message: "Select the default folder shown when opening images.",
            initialPath: seed
        ) { [weak self] selectedPath in
            self?.defaultOpenLocation = selectedPath
        }
    }

    func chooseDefaultSaveLocation() {
        let seed = defaultSaveLocation.isEmpty ? lastSaveLocation : defaultSaveLocation
        presentDirectoryPicker(
            title: "Choose Default Save Location",
            message: "Select the default folder shown when exporting icons.",
            initialPath: seed
        ) { [weak self] selectedPath in
            self?.defaultSaveLocation = selectedPath
        }
    }

    private func presentDirectoryPicker(
        title: String,
        message: String,
        initialPath: String,
        onSelect: @escaping @MainActor (String) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.title = title
        panel.message = message
        panel.prompt = "Select"

        let normalizedInitial = Self.normalizedDirectoryPath(initialPath)
        panel.directoryURL = !normalizedInitial.isEmpty
            ? URL(fileURLWithPath: normalizedInitial, isDirectory: true)
            : Self.realUserHomeDirectoryURL

        let handleResponse: (NSApplication.ModalResponse) -> Void = { response in
            Task { @MainActor in
                if response == .OK, let url = panel.url {
                    onSelect(Self.normalizedDirectoryPath(url.path))
                }
                PreferencesWindowController.shared.clearFocus()
            }
        }

        if let prefsPanel = PreferencesWindowController.shared.activePanel, prefsPanel.isVisible {
            panel.beginSheetModal(for: prefsPanel, completionHandler: handleResponse)
        } else {
            panel.begin(completionHandler: handleResponse)
        }
    }

    private static func activeMainWindow() -> NSWindow? {
        NSApp.windows.first {
            $0.canBecomeMain && $0.isVisible && !($0 is AboutPanel) && !($0 is PreferencesPanel)
        }
    }

    func makeOpenImagePanel() -> NSOpenPanel {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.image]
        openPanel.canChooseFiles = true
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.title = "Open Source Image"
        openPanel.prompt = "Open"
        openPanel.directoryURL = resolvedOpenDirectoryURL()
        return openPanel
    }

    func presentOpenImagePanel() {
        let openPanel = makeOpenImagePanel()

        let handleResponse: (NSApplication.ModalResponse) -> Void = { [weak self] result in
            guard result == .OK, let url = openPanel.url else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.recordOpenedImageLocation(for: url)
                self.loadImage(from: url)
            }
        }

        if let mainWindow = Self.activeMainWindow() {
            openPanel.beginSheetModal(for: mainWindow, completionHandler: handleResponse)
        } else {
            openPanel.begin(completionHandler: handleResponse)
        }
    }

    func makeExportSavePanel() -> NSSavePanel {
        let savePanel = NSSavePanel()
        savePanel.title = "Export Icon"
        savePanel.prompt = "Export"
        savePanel.canCreateDirectories = true
        savePanel.showsTagField = true
        savePanel.isExtensionHidden = false
        savePanel.allowsOtherFileTypes = false

        let isSingleIcnsExport = (exportMode == .icns && selectedResolutions.count == 1)
        if isSingleIcnsExport {
            savePanel.allowedContentTypes = [.icns]
            savePanel.nameFieldStringValue = "\(defaultExportFileName).icns"
            savePanel.message = "Choose a file name and location for the generated .icns icon."
        } else {
            savePanel.allowedContentTypes = [.folder]
            savePanel.nameFieldStringValue = defaultExportFileName
            savePanel.message = exportMode == .iconset
                ? "Choose a folder name and location to save the .iconset bundle and combined .icns file."
                : "Choose a folder name and location to save the \(selectedResolutions.count) generated .icns files."
        }

        savePanel.directoryURL = resolvedSaveDirectoryURL()

        return savePanel
    }

    func presentExportPanel() {
        guard canExport, let imagePath = imagePath else { return }

        let savePanel = makeExportSavePanel()
        let isSingleIcnsExport = (exportMode == .icns && selectedResolutions.count == 1)

        let handleResponse: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard response == .OK, let targetURL = savePanel.url else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                await self.performExport(
                    to: targetURL,
                    sourcePath: imagePath,
                    isSingleIcnsFile: isSingleIcnsExport
                )
            }
        }

        if let mainWindow = Self.activeMainWindow() {
            savePanel.beginSheetModal(for: mainWindow, completionHandler: handleResponse)
        } else {
            savePanel.begin(completionHandler: handleResponse)
        }
    }

    func revealExportedFiles(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        NSWorkspace.shared.activateFileViewerSelecting(urls)
    }

    private func performExport(to targetURL: URL, sourcePath: String, isSingleIcnsFile: Bool) async {
        recordSavedExportLocation(for: targetURL)
        isExporting = true
        dismissToast()

        let rgbColor = selectedBackgroundColor.usingColorSpace(.sRGB)
            ?? selectedBackgroundColor.usingColorSpace(.deviceRGB)
            ?? NSColor(white: 1.0, alpha: 1.0)

        let baseName: String
        let exportDestinationPath: String
        let explicitOutputURL: URL?

        if isSingleIcnsFile {
            baseName = Self.sanitizedExportFileName(
                targetURL.deletingPathExtension().lastPathComponent,
                fallback: defaultExportFileName
            )
            exportDestinationPath = targetURL.deletingLastPathComponent().path
            explicitOutputURL = targetURL
        } else {
            baseName = Self.sanitizedExportFileName(
                targetURL.lastPathComponent,
                fallback: defaultExportFileName
            )
            exportDestinationPath = targetURL.path
            explicitOutputURL = nil
        }

        let config = ExportConfiguration(
            imagePath: sourcePath,
            imageName: baseName,
            destinationPath: exportDestinationPath,
            mode: exportMode,
            resolutions: selectedResolutions,
            enableRoundedCorners: enableRoundedCorners,
            enableIconShadow: enableIconShadow,
            enablePadding: enablePadding,
            bgRed: rgbColor.redComponent,
            bgGreen: rgbColor.greenComponent,
            bgBlue: rgbColor.blueComponent,
            bgAlpha: rgbColor.alphaComponent,
            sourceHasTransparency: selectedImageHasTransparency,
            imageScale: CGFloat(imageScale),
            explicitOutputFileURL: explicitOutputURL
        )

        do {
            let result = try await IconGenerator.export(config: config)
            outputText = result.sipsLog
            outputText2 = result.iconutilLog
            isExporting = false

            let subtitle: String
            switch config.mode {
            case .iconset:
                subtitle = "\(config.imageName).iconset & \(config.imageName).icns"
            case .icns:
                if isSingleIcnsFile {
                    subtitle = targetURL.lastPathComponent
                } else {
                    subtitle = "\(config.resolutions.count) .icns files saved in \(targetURL.lastPathComponent)/"
                }
            }

            let urlsToReveal = result.generatedURLs.isEmpty ? [result.outputURL] : result.generatedURLs
            showToast(
                ExportToast(
                    title: "Export Complete",
                    subtitle: subtitle,
                    outputURL: result.outputURL,
                    revealURLs: urlsToReveal,
                    isError: false
                )
            )
            if revealInFinderAfterExport {
                revealExportedFiles(urlsToReveal)
            }
        } catch {
            isExporting = false
            showToast(
                ExportToast(
                    title: "Export Failed",
                    subtitle: error.localizedDescription,
                    outputURL: nil,
                    isError: true
                )
            )
        }
    }

    private static func makeBitmapRep(for image: NSImage) -> NSBitmapImageRep? {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return NSBitmapImageRep(cgImage: cgImage)
        }
        if let tiff = image.tiffRepresentation {
            return NSBitmapImageRep(data: tiff)
        }
        return nil
    }

    private static func detectTransparency(in bitmapRep: NSBitmapImageRep?) -> Bool {
        guard let bitmapRep else { return true }
        guard bitmapRep.hasAlpha else { return false }

        if let cgImage = bitmapRep.cgImage {
            switch cgImage.alphaInfo {
            case .none, .noneSkipFirst, .noneSkipLast:
                return false
            default:
                break
            }
        }

        guard !bitmapRep.isPlanar,
              bitmapRep.bitsPerSample == 8,
              bitmapRep.samplesPerPixel == 4,
              let data = bitmapRep.bitmapData else {
            return true
        }

        let width = bitmapRep.pixelsWide
        let height = bitmapRep.pixelsHigh
        let bytesPerRow = bitmapRep.bytesPerRow
        let alphaOffset = bitmapRep.bitmapFormat.contains(.alphaFirst) ? 0 : 3

        for y in 0..<height {
            let rowStart = y * bytesPerRow
            for x in 0..<width {
                if data[rowStart + x * 4 + alphaOffset] < 255 {
                    return true
                }
            }
        }
        return false
    }

    private static func resolvePixelSize(for image: NSImage) -> CGSize {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return CGSize(width: cgImage.width, height: cgImage.height)
        }
        if let rep = image.representations.max(by: { ($0.pixelsWide * $0.pixelsHigh) < ($1.pixelsWide * $1.pixelsHigh) }),
           rep.pixelsWide > 0, rep.pixelsHigh > 0 {
            return CGSize(width: rep.pixelsWide, height: rep.pixelsHigh)
        }
        return image.size
    }
}

// MARK: - App Entry Point

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var globalVariables: GlobalVariables?

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        globalVariables?.refreshSystemAppIconSize()
    }

    func applicationWillTerminate(_ notification: Notification) {
        globalVariables?.saveSettingsNow()
    }
}

@main
struct icns_creatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var globalVariables = GlobalVariables()
    @StateObject private var updateManager = UpdateManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 640, minHeight: 460)
                .environmentObject(globalVariables)
                .environmentObject(updateManager)
                .onAppear {
                    appDelegate.globalVariables = globalVariables
                }
        }
        .windowToolbarStyle(.unified(showsTitle: true))
        .modernWindowDefaults()
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About \(AppMetadata.appName)") {
                    AboutWindowController.shared.show(updateManager: updateManager)
                }

                Divider()

                Button("Check for Updates…") {
                    updateManager.checkForUpdatesManually()
                }

                Toggle("Automatically Check for Updates", isOn: $updateManager.automaticallyChecksForUpdates)
            }

            CommandGroup(replacing: .appSettings) {
                Button("Preferences…") {
                    PreferencesWindowController.shared.show(
                        globalVariables: globalVariables,
                        updateManager: updateManager
                    )
                }
                .keyboardShortcut(",", modifiers: .command)

                Divider()

                Button("Reset Settings to Defaults") {
                    globalVariables.resetSettingsToDefaults()
                }
                .disabled(!globalVariables.hasCustomSettings)
            }

            CommandGroup(replacing: .newItem) {
                Button("Open Image…") {
                    globalVariables.presentOpenImagePanel()
                }
                .keyboardShortcut("o", modifiers: .command)

                Button("Export…") {
                    globalVariables.presentExportPanel()
                }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(!globalVariables.canExport)
            }

            CommandGroup(after: .toolbar) {
                Button(globalVariables.showIconGrid ? "Hide Icon Grid" : "Show Icon Grid") {
                    withAnimation(.snappy(duration: 0.2)) {
                        globalVariables.showIconGrid.toggle()
                    }
                }
                .keyboardShortcut("g", modifiers: .command)

                Button(globalVariables.showDockPreview ? "Hide Dock Preview" : "Show Dock Preview") {
                    withAnimation(.snappy(duration: 0.2)) {
                        globalVariables.showDockPreview.toggle()
                    }
                }
                .keyboardShortcut("d", modifiers: [.command, .option])
                .disabled(globalVariables.selectedImage == nil)

                Button(globalVariables.isInspectorVisible ? "Hide Inspector" : "Show Inspector") {
                    globalVariables.showInspector.toggle()
                }
                .keyboardShortcut("i", modifiers: [.command, .option])
                .disabled(globalVariables.selectedImage == nil)
            }
        }
    }
}

// MARK: - Scene Availability Helpers

extension Scene {
    func modernWindowDefaults() -> some Scene {
        self
            .defaultWindowSizeIfAvailable(width: 740, height: 520)
            .defaultWindowPositionIfAvailable(.center)
            .backgroundDragBehaviorIfAvailable()
    }

    func defaultWindowSizeIfAvailable(width: CGFloat, height: CGFloat) -> some Scene {
        if #available(macOS 13.0, *) {
            return defaultSize(width: width, height: height)
        } else {
            return self
        }
    }

    func defaultWindowPositionIfAvailable(_ position: UnitPoint) -> some Scene {
        if #available(macOS 13.0, *) {
            return defaultPosition(position)
        } else {
            return self
        }
    }

    func backgroundDragBehaviorIfAvailable() -> some Scene {
        if #available(macOS 15.0, *) {
            return windowBackgroundDragBehavior(.enabled)
        } else {
            return self
        }
    }
}

// MARK: - App Metadata

enum AppMetadata {
    static let repositoryURL = URL(string: "https://github.com/alptugan/icns-creator")!
    static let releasesURL = URL(string: "https://github.com/alptugan/icns-creator/releases")!
    static let issuesURL = URL(string: "https://github.com/alptugan/icns-creator/issues")!
    static let licenseURL = URL(string: "https://github.com/alptugan/icns-creator/blob/main/LICENSE.md")!

    static var appName: String {
        let info = Bundle.main.infoDictionary
        if let display = info?["CFBundleDisplayName"] as? String, !display.isEmpty {
            return display
        }
        if let name = info?["CFBundleName"] as? String, !name.isEmpty {
            return name
        }
        return "icns creator"
    }

    static var shortVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .flatMap { $0.isEmpty ? nil : $0 } ?? "4.0"
    }

    static var buildNumber: String? {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .flatMap { $0.isEmpty ? nil : $0 }
    }

    static var versionDisplay: String {
        if let build = buildNumber, build != shortVersion {
            return "\(shortVersion) (\(build))"
        }
        return shortVersion
    }

    static var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "com.alptugan.icns-creator"
    }

    static var minimumMacOSVersion: String {
        (Bundle.main.infoDictionary?["LSMinimumSystemVersion"] as? String) ?? "12.0"
    }

    static var buildDate: Date? {
        let candidateURLs = [Bundle.main.executableURL, Bundle.main.bundleURL].compactMap { $0 }
        for url in candidateURLs {
            if let values = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
               let date = values.contentModificationDate {
                return date
            }
            if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
               let date = (attrs[.modificationDate] as? Date) ?? (attrs[.creationDate] as? Date) {
                return date
            }
        }
        return nil
    }

    static var architecture: String {
        #if arch(arm64)
        return "Apple Silicon"
        #elseif arch(x86_64)
        var translated: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("sysctl.proc_translated", &translated, &size, nil, 0) == 0, translated == 1 {
            return "Intel (Rosetta 2)"
        }
        return "Intel"
        #else
        return "Unknown"
        #endif
    }

    static var macOSVersionString: String {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        if os.patchVersion > 0 {
            return "macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        }
        return "macOS \(os.majorVersion).\(os.minorVersion)"
    }

    static func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    static func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    static func copyrightYear(referenceDate: Date? = nil) -> Int {
        let candidateDate = referenceDate ?? buildDate ?? Date()
        let latestDate = max(candidateDate, Date())
        let year = Calendar.current.component(.year, from: latestDate)
        return max(2023, year)
    }

    static func copyrightLine(referenceDate: Date? = nil) -> String {
        "© 2023–\(copyrightYear(referenceDate: referenceDate)) Alp Tuğan"
    }

    static func mitLicenseText(referenceDate: Date? = nil) -> String {
        """
        MIT License

        Copyright (c) 2023–\(copyrightYear(referenceDate: referenceDate)) Alp Tuğan

        Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
        """
    }

    static func diagnosticsSummary(releaseDate: Date? = nil) -> String {
        var lines: [String] = [
            "\(appName) \(versionDisplay)"
        ]
        if let releaseDate {
            lines.append("Released: \(formattedDate(releaseDate))")
        } else if let build = buildDate {
            lines.append("Build Date: \(formattedDate(build))")
        }
        lines.append("Architecture: \(architecture)")
        lines.append("System: \(macOSVersionString) (Min: macOS \(minimumMacOSVersion))")
        lines.append("Bundle ID: \(bundleIdentifier)")
        return lines.joined(separator: "\n")
    }
}

// MARK: - About Window

final class AboutPanel: NSPanel {
    override func cancelOperation(_ sender: Any?) {
        close()
    }
}

@MainActor
final class AboutWindowController {
    static let shared = AboutWindowController()
    private var panel: AboutPanel?

    func show(updateManager: UpdateManager) {
        if let existing = panel {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            clearFocus(existing)
            return
        }

        let rootView = AboutView()
            .environmentObject(updateManager)
        let hostingController = NSHostingController(rootView: rootView)

        let panel = AboutPanel(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 472),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "About \(AppMetadata.appName)"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.isFloatingPanel = false
        panel.hidesOnDeactivate = false
        panel.autorecalculatesKeyViewLoop = false
        panel.initialFirstResponder = nil
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.contentViewController = hostingController

        hostingController.view.layoutSubtreeIfNeeded()
        let fitHeight = hostingController.view.fittingSize.height
        panel.setContentSize(NSSize(width: 380, height: max(fitHeight, 440)))

        if let mainWindow = NSApp.windows.first(where: { $0.canBecomeMain && $0.isVisible && !($0 is AboutPanel) && !($0 is PreferencesPanel) }) {
            let mainFrame = mainWindow.frame
            let panelSize = panel.frame.size
            let originX = mainFrame.midX - panelSize.width / 2
            let originY = mainFrame.midY - panelSize.height / 2
            panel.setFrameOrigin(NSPoint(x: originX, y: originY))
        } else {
            panel.center()
        }

        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        clearFocus(panel)
    }

    func clearFocus() {
        guard let panel else { return }
        clearFocus(panel)
    }

    private func clearFocus(_ targetPanel: AboutPanel) {
        targetPanel.makeFirstResponder(nil)
        DispatchQueue.main.async {
            targetPanel.makeFirstResponder(nil)
        }
    }

    func close() {
        panel?.close()
    }
}

// MARK: - Preferences Window

final class PreferencesPanel: NSPanel {
    override func cancelOperation(_ sender: Any?) {
        close()
    }
}

@MainActor
final class PreferencesWindowController {
    static let shared = PreferencesWindowController()
    private var panel: PreferencesPanel?

    var activePanel: PreferencesPanel? { panel }

    func show(globalVariables: GlobalVariables, updateManager: UpdateManager) {
        if let existing = panel {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            clearFocus(existing)
            return
        }

        let rootView = PreferencesView()
            .environmentObject(globalVariables)
            .environmentObject(updateManager)
        let hostingController = NSHostingController(rootView: rootView)

        let panel = PreferencesPanel(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 540),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "Preferences"
        panel.titleVisibility = .visible
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.isFloatingPanel = false
        panel.hidesOnDeactivate = false
        panel.autorecalculatesKeyViewLoop = false
        panel.initialFirstResponder = nil
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.contentViewController = hostingController

        hostingController.view.layoutSubtreeIfNeeded()
        let fitHeight = hostingController.view.fittingSize.height
        panel.setContentSize(NSSize(width: 460, height: max(fitHeight, 440)))

        if let mainWindow = NSApp.windows.first(where: { $0.canBecomeMain && $0.isVisible && !($0 is AboutPanel) && !($0 is PreferencesPanel) }) {
            let mainFrame = mainWindow.frame
            let panelSize = panel.frame.size
            let originX = mainFrame.midX - panelSize.width / 2
            let originY = mainFrame.midY - panelSize.height / 2
            panel.setFrameOrigin(NSPoint(x: originX, y: originY))
        } else {
            panel.center()
        }

        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        clearFocus(panel)
    }

    func clearFocus() {
        guard let panel else { return }
        clearFocus(panel)
    }

    private func clearFocus(_ targetPanel: PreferencesPanel) {
        targetPanel.makeFirstResponder(nil)
        DispatchQueue.main.async {
            targetPanel.makeFirstResponder(nil)
        }
    }

    func close() {
        panel?.close()
    }
}

// MARK: - Software Updates

struct SemanticVersion: Comparable, Equatable, Sendable {
    let components: [Int]

    init?(_ raw: String) {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("v") || trimmed.hasPrefix("V") {
            trimmed.removeFirst()
        }
        if let suffixStart = trimmed.firstIndex(where: { $0 == "-" || $0 == "+" }) {
            trimmed = String(trimmed[..<suffixStart])
        }
        guard !trimmed.isEmpty else { return nil }

        let parts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        var parsed: [Int] = []
        parsed.reserveCapacity(parts.count)
        for part in parts {
            guard let num = Int(part), num >= 0 else { return nil }
            parsed.append(num)
        }
        self.components = parsed
    }

    var normalizedString: String {
        components.map(String.init).joined(separator: ".")
    }

    static func == (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)
        for i in 0..<count {
            let a = i < lhs.components.count ? lhs.components[i] : 0
            let b = i < rhs.components.count ? rhs.components[i] : 0
            if a != b { return false }
        }
        return true
    }

    static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)
        for i in 0..<count {
            let a = i < lhs.components.count ? lhs.components[i] : 0
            let b = i < rhs.components.count ? rhs.components[i] : 0
            if a != b { return a < b }
        }
        return false
    }
}

struct AppReleaseInfo: Equatable, Sendable {
    let rawTag: String
    let version: String
    let title: String
    let releaseNotes: String
    let releasePageURL: URL
    let downloadAssetURL: URL?
    let downloadAssetSizeBytes: Int64?
    let publishedDate: Date?

    var formattedFileSize: String? {
        guard let bytes = downloadAssetSizeBytes, bytes > 0 else { return nil }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

protocol UpdateCheckingProvider: Sendable {
    func fetchLatestRelease() async throws -> AppReleaseInfo
}

enum UpdateCheckError: LocalizedError {
    case invalidResponse
    case rateLimited
    case noPublishedReleases
    case httpError(Int)
    case invalidVersionTag(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "GitHub returned an unexpected response."
        case .rateLimited:
            return "GitHub API rate limit reached. Please try again in a few minutes."
        case .noPublishedReleases:
            return "No published GitHub releases were found."
        case .httpError(let status):
            return "GitHub returned HTTP status \(status)."
        case .invalidVersionTag(let tag):
            return "Release tag “\(tag)” is not a valid version number."
        }
    }
}

struct GitHubReleaseUpdateProvider: UpdateCheckingProvider {
    let owner: String
    let repo: String
    let userAgentVersion: String

    init(owner: String = "alptugan", repo: String = "icns-creator", userAgentVersion: String = "4.0") {
        self.owner = owner
        self.repo = repo
        self.userAgentVersion = userAgentVersion
    }

    private struct GitHubReleaseDTO: Decodable {
        struct AssetDTO: Decodable {
            let name: String
            let browserDownloadUrl: String
            let size: Int64?

            enum CodingKeys: String, CodingKey {
                case name
                case browserDownloadUrl = "browser_download_url"
                case size
            }
        }

        let tagName: String
        let name: String?
        let body: String?
        let htmlUrl: String
        let publishedAt: String?
        let draft: Bool?
        let prerelease: Bool?
        let assets: [AssetDTO]?

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case name
            case body
            case htmlUrl = "html_url"
            case publishedAt = "published_at"
            case draft
            case prerelease
            case assets
        }
    }

    func fetchLatestRelease() async throws -> AppReleaseInfo {
        guard let apiURL = URL(string: "https://api.github.com/repos/\(owner)/\(repo)/releases/latest") else {
            throw UpdateCheckError.invalidResponse
        }

        var request = URLRequest(url: apiURL)
        request.timeoutInterval = 12
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("icns-creator/\(userAgentVersion)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw UpdateCheckError.invalidResponse
        }

        switch http.statusCode {
        case 200..<300:
            break
        case 403:
            throw UpdateCheckError.rateLimited
        case 404:
            throw UpdateCheckError.noPublishedReleases
        default:
            throw UpdateCheckError.httpError(http.statusCode)
        }

        let dto = try JSONDecoder().decode(GitHubReleaseDTO.self, from: data)
        if dto.draft == true {
            throw UpdateCheckError.noPublishedReleases
        }
        guard let parsedVersion = SemanticVersion(dto.tagName) else {
            throw UpdateCheckError.invalidVersionTag(dto.tagName)
        }
        guard let pageURL = URL(string: dto.htmlUrl) else {
            throw UpdateCheckError.invalidResponse
        }

        let preferredAsset = dto.assets?.first { asset in
            let lower = asset.name.lowercased()
            return lower.hasSuffix(".zip") || lower.hasSuffix(".dmg")
        } ?? dto.assets?.first

        let downloadURL = preferredAsset.flatMap { URL(string: $0.browserDownloadUrl) }

        let publishedDate: Date?
        if let rawDate = dto.publishedAt {
            let isoWithFraction = ISO8601DateFormatter()
            isoWithFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let isoBasic = ISO8601DateFormatter()
            isoBasic.formatOptions = [.withInternetDateTime]
            publishedDate = isoWithFraction.date(from: rawDate) ?? isoBasic.date(from: rawDate)
        } else {
            publishedDate = nil
        }

        let cleanTitle = (dto.name?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? dto.tagName
        let cleanNotes = (dto.body ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        return AppReleaseInfo(
            rawTag: dto.tagName,
            version: parsedVersion.normalizedString,
            title: cleanTitle,
            releaseNotes: cleanNotes,
            releasePageURL: pageURL,
            downloadAssetURL: downloadURL,
            downloadAssetSizeBytes: preferredAsset?.size,
            publishedDate: publishedDate
        )
    }
}

@MainActor
final class UpdateManager: ObservableObject {
    enum UpdateCheckState: Equatable {
        case idle
        case checking
        case upToDate(currentVersion: String)
        case available(AppReleaseInfo)
        case error(String)
    }

    @Published var state: UpdateCheckState = .idle
    @Published var availableUpdate: AppReleaseInfo? = nil
    @Published var presentSheetCounter: Int = 0
    @Published var dismissSheetCounter: Int = 0
    @Published private(set) var currentVersionReleaseDate: Date? = nil
    @Published private(set) var lastCheckDate: Date? = nil
    @Published var automaticallyChecksForUpdates: Bool {
        didSet {
            defaults.set(automaticallyChecksForUpdates, forKey: Keys.autoCheckUpdates)
        }
    }

    let releasesPageFallbackURL = URL(string: "https://github.com/alptugan/icns-creator/releases")!

    private enum Keys {
        static let autoCheckUpdates = "icnsCreator.autoCheckUpdates"
        static let skippedVersion = "icnsCreator.skippedVersion"
        static let lastCheckDate = "icnsCreator.lastUpdateCheckDate"
        static let cachedReleaseDatePrefix = "icnsCreator.releaseDate."
    }

    private let defaults: UserDefaults
    private let provider: UpdateCheckingProvider
    private let checkInterval: TimeInterval = 24 * 60 * 60
    private var hasScheduledLaunchCheck = false
    private var activeCheckTask: Task<Void, Never>?

    var currentVersion: String {
        let raw = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.0"
        return SemanticVersion(raw)?.normalizedString ?? raw
    }

    init(defaults: UserDefaults = .standard, provider: UpdateCheckingProvider? = nil) {
        self.defaults = defaults
        if defaults.object(forKey: Keys.autoCheckUpdates) == nil {
            self.automaticallyChecksForUpdates = true
        } else {
            self.automaticallyChecksForUpdates = defaults.bool(forKey: Keys.autoCheckUpdates)
        }
        let appVer = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "4.0"
        self.provider = provider ?? GitHubReleaseUpdateProvider(userAgentVersion: appVer)
        self.lastCheckDate = defaults.object(forKey: Keys.lastCheckDate) as? Date
        self.currentVersionReleaseDate = defaults.object(forKey: Keys.cachedReleaseDatePrefix + currentVersion) as? Date
    }

    func scheduleLaunchCheckIfNeeded() {
        guard !hasScheduledLaunchCheck else { return }
        hasScheduledLaunchCheck = true
        guard automaticallyChecksForUpdates else { return }

        if let lastCheck = defaults.object(forKey: Keys.lastCheckDate) as? Date,
           Date().timeIntervalSince(lastCheck) < checkInterval {
            return
        }

        activeCheckTask?.cancel()
        activeCheckTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard !Task.isCancelled, let self else { return }
            await self.performCheck(userInitiated: false)
        }
    }

    func checkForUpdatesManually() {
        activeCheckTask?.cancel()
        state = .checking
        presentSheetCounter += 1

        activeCheckTask = Task { [weak self] in
            guard let self else { return }
            await self.performCheck(userInitiated: true)
        }
    }

    func presentAvailableUpdateSheet() {
        guard let release = availableUpdate else { return }
        state = .available(release)
        presentSheetCounter += 1
    }

    func openDownload(for release: AppReleaseInfo) {
        NSWorkspace.shared.open(release.downloadAssetURL ?? release.releasePageURL)
        dismissSheetCounter += 1
    }

    func openReleasePage(for release: AppReleaseInfo) {
        NSWorkspace.shared.open(release.releasePageURL)
    }

    func openReleasesFallbackPage() {
        NSWorkspace.shared.open(releasesPageFallbackURL)
    }

    func skipVersion(_ version: String) {
        defaults.set(version, forKey: Keys.skippedVersion)
        availableUpdate = nil
        dismissSheetCounter += 1
    }

    private func performCheck(userInitiated: Bool) async {
        do {
            let release = try await provider.fetchLatestRelease()
            guard !Task.isCancelled else { return }

            let now = Date()
            defaults.set(now, forKey: Keys.lastCheckDate)
            lastCheckDate = now

            let currentSemVer = SemanticVersion(currentVersion) ?? SemanticVersion("0.0")!
            let latestSemVer = SemanticVersion(release.version) ?? SemanticVersion("0.0")!

            if latestSemVer == currentSemVer, let published = release.publishedDate {
                defaults.set(published, forKey: Keys.cachedReleaseDatePrefix + currentVersion)
                currentVersionReleaseDate = published
            }

            if latestSemVer > currentSemVer {
                let skipped = defaults.string(forKey: Keys.skippedVersion)
                if !userInitiated && skipped == release.version {
                    return
                }
                availableUpdate = release
                state = .available(release)
                if !userInitiated {
                    presentSheetCounter += 1
                }
            } else {
                availableUpdate = nil
                if userInitiated {
                    state = .upToDate(currentVersion: currentVersion)
                }
            }
        } catch {
            guard !Task.isCancelled else { return }
            if userInitiated {
                state = .error(error.localizedDescription)
            }
        }
    }
}
