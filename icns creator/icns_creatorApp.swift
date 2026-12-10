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

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Auto"
        case .light: return "Light"
        case .dark: return "Dark"
        case .checkerboard: return "Grid"
        }
    }

    var systemImage: String {
        switch self {
        case .auto: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        case .checkerboard: return "checkerboard.rectangle"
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
    let isError: Bool
}

// MARK: - Application State

@MainActor
final class GlobalVariables: ObservableObject {
    @Published var isToggled_All = true
    @Published var isToggled_16 = true
    @Published var isToggled_32 = true
    @Published var isToggled_64 = true
    @Published var isToggled_128 = true
    @Published var isToggled_256 = true
    @Published var isToggled_512 = true
    @Published var isToggled_1024 = true

    @Published var imagePath: String?
    @Published var outputText = ""
    @Published var outputText2 = ""

    @Published var dragOver: Bool = false
    @Published var selectedImage: NSImage? = nil

    // Options
    @Published var enableRoundedCorners: Bool = true
    @Published var enableIconShadow: Bool = true
    @Published var enablePadding: Bool = true

    // Color Selection
    @Published var selectedBackgroundColor: NSColor = NSColor(white: 1.0, alpha: 1.0)
    @Published var colorOption: String = "custom"
    @Published var savedSwatches: [NSColor] = [
        NSColor(srgbRed: 0.99, green: 0.93, blue: 0.80, alpha: 1.0),
        NSColor(srgbRed: 0.67, green: 0.87, blue: 0.56, alpha: 1.0),
        NSColor(srgbRed: 0.92, green: 0.96, blue: 0.62, alpha: 1.0),
        NSColor(srgbRed: 0.97, green: 0.77, blue: 0.65, alpha: 1.0),
        NSColor(srgbRed: 0.80, green: 0.12, blue: 0.08, alpha: 1.0),
        NSColor(srgbRed: 0.51, green: 0.71, blue: 0.97, alpha: 1.0)
    ]

    // Destination Path
    @Published var destinationPath = ""
    @Published var selectedImageName = ""

    // Modern UI State
    @Published var exportMode: IconExportMode = .iconset
    @Published var canvasBackdrop: CanvasBackdrop = .auto
    @Published var showIconGrid: Bool = false
    @Published var showInspector: Bool = true
    @Published var isSamplingImageColor: Bool = false
    @Published var colorSampleCompletedCount: Int = 0
    @Published var isExporting: Bool = false
    @Published var exportToast: ExportToast? = nil
    @Published var imagePixelSize: CGSize? = nil

    private var imageBitmapRep: NSBitmapImageRep?
    private var toastDismissTask: Task<Void, Never>?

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
        self.imageBitmapRep = Self.makeBitmapRep(for: image)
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
        imageBitmapRep = nil
        isSamplingImageColor = false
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
        let scale = max(boxSize / imgW, boxSize / imgH)
        let originX = (boxSize - imgW * scale) / 2.0
        let originY = (boxSize - imgH * scale) / 2.0

        let px = min(max(Int(floor((localPoint.x - originX) / scale)), 0), bitmapRep.pixelsWide - 1)
        let py = min(max(Int(floor((localPoint.y - originY) / scale)), 0), bitmapRep.pixelsHigh - 1)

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

    func setResolution(_ res: IconResolution, enabled: Bool) {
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
    }

    func toggleAllResolutions(_ enabled: Bool) {
        isToggled_All = enabled
        isToggled_16 = enabled
        isToggled_32 = enabled
        isToggled_64 = enabled
        isToggled_128 = enabled
        isToggled_256 = enabled
        isToggled_512 = enabled
        isToggled_1024 = enabled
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

    func presentOpenImagePanel() {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.image]
        openPanel.canChooseFiles = true
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.title = "Open Source Image"
        openPanel.prompt = "Open"

        openPanel.begin { [weak self] result in
            guard result == .OK, let url = openPanel.url else { return }
            Task { @MainActor in
                self?.loadImage(from: url)
            }
        }
    }

    func presentExportPanel() {
        guard canExport, let imagePath = imagePath else { return }

        let openPanel = NSOpenPanel()
        openPanel.canChooseFiles = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.allowsMultipleSelection = false
        openPanel.title = "Choose Destination"
        openPanel.message = exportMode == .iconset
            ? "Select a folder to save the .iconset bundle and combined .icns file"
            : "Select a folder to save the generated .icns files"
        openPanel.prompt = "Export"
        if !destinationPath.isEmpty {
            openPanel.directoryURL = URL(fileURLWithPath: destinationPath)
        } else {
            openPanel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        }

        openPanel.begin { [weak self] response in
            guard response == .OK, let selectedDirectory = openPanel.url else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                await self.performExport(to: selectedDirectory, sourcePath: imagePath)
            }
        }
    }

    private func performExport(to destinationURL: URL, sourcePath: String) async {
        destinationPath = destinationURL.path
        isExporting = true
        dismissToast()

        let rgbColor = selectedBackgroundColor.usingColorSpace(.sRGB)
            ?? selectedBackgroundColor.usingColorSpace(.deviceRGB)
            ?? NSColor(white: 1.0, alpha: 1.0)

        let config = ExportConfiguration(
            imagePath: sourcePath,
            imageName: selectedImageName.isEmpty ? "Icon" : selectedImageName,
            destinationPath: destinationURL.path,
            mode: exportMode,
            resolutions: selectedResolutions,
            enableRoundedCorners: enableRoundedCorners,
            enableIconShadow: enableIconShadow,
            enablePadding: enablePadding,
            bgRed: rgbColor.redComponent,
            bgGreen: rgbColor.greenComponent,
            bgBlue: rgbColor.blueComponent,
            bgAlpha: rgbColor.alphaComponent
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
                let count = config.resolutions.count
                subtitle = count == 1
                    ? "\(config.imageName)_\(config.resolutions[0])x\(config.resolutions[0]).icns"
                    : "\(count) .icns files saved to \(destinationURL.lastPathComponent)"
            }

            showToast(
                ExportToast(
                    title: "Export Complete",
                    subtitle: subtitle,
                    outputURL: result.outputURL,
                    isError: false
                )
            )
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

@main
struct icns_creatorApp: App {
    @StateObject private var globalVariables = GlobalVariables()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 640, minHeight: 460)
                .environmentObject(globalVariables)
        }
        .windowToolbarStyle(.unified(showsTitle: true))
        .modernWindowDefaults()
        .commands {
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

                Button(globalVariables.showInspector ? "Hide Inspector" : "Show Inspector") {
                    withAnimation(.snappy(duration: 0.2)) {
                        globalVariables.showInspector.toggle()
                    }
                }
                .keyboardShortcut("i", modifiers: [.command, .option])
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
