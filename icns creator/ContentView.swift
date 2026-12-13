//
//  ContentView.swift
//  icns creator
//
//  Created by alp tugan on 10.08.2023.
//

import SwiftUI
import AppKit
import UniformTypeIdentifiers

// MARK: - Main Content View

struct ContentView: View {
    @EnvironmentObject var g: GlobalVariables
    @EnvironmentObject var updateManager: UpdateManager
    @State private var showUpdateSheet = false

    private var subtitleText: String {
        guard g.selectedImage != nil, let size = g.imagePixelSize else {
            return ""
        }
        return "\(Int(size.width)) × \(Int(size.height)) px"
    }

    var body: some View {
        IconCanvasView()
            .adaptiveInspector(isPresented: g.isInspectorVisible) {
                InspectorPanelView()
            }
            .navigationTitle(g.selectedImage != nil ? g.selectedImageName : "icns creator")
            .navigationSubtitle(subtitleText)
            .adaptiveToolbar(g: g, updateManager: updateManager)
            .adaptiveToolbarBackgroundVisible()
            .adaptiveFocusEffectDisabled()
            .background(WindowTitlebarSeparatorConfigurator())
            .onAppear {
                updateManager.scheduleLaunchCheckIfNeeded()
                DispatchQueue.main.async {
                    NSApp.keyWindow?.makeFirstResponder(nil)
                }
            }
            .onChange(of: updateManager.presentSheetCounter) { _ in
                DispatchQueue.main.async {
                    showUpdateSheet = true
                }
            }
            .onChange(of: updateManager.dismissSheetCounter) { _ in
                DispatchQueue.main.async {
                    showUpdateSheet = false
                }
            }
            .sheet(isPresented: $showUpdateSheet) {
                UpdateSheetView(isPresented: $showUpdateSheet)
                    .environmentObject(updateManager)
            }
            .onExitCommand {
                if g.isSamplingImageColor {
                    NSCursor.arrow.set()
                    withAnimation(.snappy(duration: 0.2)) {
                        g.isSamplingImageColor = false
                    }
                }
            }
    }
}

private struct AnimatableToolbarSpacerView: View, Animatable {
    var width: CGFloat

    var animatableData: CGFloat {
        get { width }
        set { width = newValue }
    }

    var body: some View {
        Color.clear
            .frame(width: max(0, width), height: 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private extension View {
    @MainActor
    @ViewBuilder
    func adaptiveToolbar(g: GlobalVariables, updateManager: UpdateManager) -> some View {
        let principalShiftWidth: CGFloat = g.isInspectorVisible ? 96 : 0
        if #available(macOS 26.0, *) {
            self.toolbar {
                if g.selectedImage != nil {
                    ToolbarItem(placement: .principal) {
                        HStack(spacing: 0) {
                            Picker("Export Mode", selection: Binding(
                                get: { g.exportMode },
                                set: { g.exportMode = $0 }
                            )) {
                                ForEach(IconExportMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 164)
                            .adaptiveFocusEffectDisabled()
                            .padding(.horizontal, 4)
                            .frame(height: 36)
                            .adaptiveGlassCapsule()
                            .help("Choose output format")

                            AnimatableToolbarSpacerView(width: principalShiftWidth)
                                .animation(.spring(response: 0.28, dampingFraction: 0.96), value: g.isInspectorVisible)
                        }
                    }
                    .sharedBackgroundVisibility(.hidden)
                }

                ToolbarItem(placement: .automatic) {
                    HStack(spacing: 4) {
                        Button {
                            g.presentOpenImagePanel()
                        } label: {
                            Label(g.selectedImage == nil ? "Open" : "Replace", systemImage: "photo.badge.plus")
                        }
                        .help("Open Image (⌘O)")

                        if g.selectedImage != nil {
                            Button {
                                g.clearImage()
                            } label: {
                                Label("Clear", systemImage: "xmark.circle")
                            }
                            .help("Remove Image")
                        }

                        if let update = updateManager.availableUpdate {
                            Button {
                                updateManager.presentAvailableUpdateSheet()
                            } label: {
                                Label("v\(update.version)", systemImage: "arrow.down.circle.fill")
                            }
                            .tint(.accentColor)
                            .help("Update v\(update.version) Available")
                        }
                    }
                }

                if g.selectedImage != nil {
                    ToolbarSpacer(.fixed)

                    ToolbarItem(placement: .automatic) {
                        Button {
                            g.showInspector.toggle()
                        } label: {
                            Label("Inspector", systemImage: "sidebar.trailing")
                        }
                        .disabled(g.selectedImage == nil)
                        .help("Toggle Inspector (⌥⌘I)")
                    }
                }
            }
        } else {
            self.toolbar {
                ToolbarItem(placement: .principal) {
                    if g.selectedImage != nil {
                        HStack(spacing: 0) {
                            Picker("Export Mode", selection: Binding(
                                get: { g.exportMode },
                                set: { g.exportMode = $0 }
                            )) {
                                ForEach(IconExportMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 164)
                            .adaptiveFocusEffectDisabled()
                            .help("Choose output format")

                            AnimatableToolbarSpacerView(width: principalShiftWidth)
                                .animation(.spring(response: 0.28, dampingFraction: 0.96), value: g.isInspectorVisible)
                        }
                    }
                }

                ToolbarItem(placement: .automatic) {
                    Button {
                        g.presentOpenImagePanel()
                    } label: {
                        Label(g.selectedImage == nil ? "Open" : "Replace", systemImage: "photo.badge.plus")
                    }
                    .help("Open Image (⌘O)")
                }

                ToolbarItem(placement: .automatic) {
                    HStack(spacing: 4) {
                        if g.selectedImage != nil {
                            Button {
                                g.clearImage()
                            } label: {
                                Label("Clear", systemImage: "xmark.circle")
                            }
                            .help("Remove Image")

                            Button {
                                g.showInspector.toggle()
                            } label: {
                                Label("Inspector", systemImage: "sidebar.trailing")
                            }
                            .disabled(g.selectedImage == nil)
                            .help("Toggle Inspector (⌥⌘I)")
                        }

                        if let update = updateManager.availableUpdate {
                            Button {
                                updateManager.presentAvailableUpdateSheet()
                            } label: {
                                Label("v\(update.version)", systemImage: "arrow.down.circle.fill")
                            }
                            .tint(.accentColor)
                            .help("Update v\(update.version) Available")
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Icon Canvas View

struct IconCanvasView: View {
    @EnvironmentObject var g: GlobalVariables
    @State private var hoveredSampleColor: NSColor? = nil
    @State private var hoverSamplePoint: CGPoint? = nil

    var body: some View {
        ZStack {
            CanvasBackdropView(backdrop: g.canvasBackdrop, wallpaperImage: g.desktopWallpaperImage)
                .ignoresSafeArea()

            if let image = g.selectedImage {
                GeometryReader { geo in
                    let baseReferenceSize = max(16.0, g.activeReferenceIconSize)
                    let fitCanvasSize: CGFloat = {
                        if g.showDockPreview {
                            let maxDockTile = floor(max(36, min((geo.size.width - 64) / 3.6, geo.size.height - 170, 128)) / 2.0) * 2.0
                            return floor(min(max(g.systemAppIconSize, 58), maxDockTile) / 2.0) * 2.0
                        }
                        return floor(max(140, min(geo.size.width - 72, geo.size.height - 128, 280)) / 2.0) * 2.0
                    }()
                    let maxCanvasSize: CGFloat = {
                        if g.showDockPreview {
                            return floor(max(36, min((geo.size.width - 64) / 3.6, geo.size.height - 170, 128)) / 2.0) * 2.0
                        }
                        return floor(max(fitCanvasSize, min(geo.size.width - 48, geo.size.height - 108)) / 2.0) * 2.0
                    }()
                    let fitScale = Double(fitCanvasSize / baseReferenceSize)
                    let sliderMaxScale = max(GlobalVariables.maxPreviewScale, ceil(Double(maxCanvasSize / baseReferenceSize)))

                    let canvasSize: CGFloat = {
                        if let explicitScale = g.previewScale {
                            let desired = round((baseReferenceSize * CGFloat(explicitScale)) / 2.0) * 2.0
                            return max(24.0, min(desired, maxCanvasSize))
                        }
                        return fitCanvasSize
                    }()

                    ZStack {
                        if g.showDockPreview {
                            VStack {
                                Spacer(minLength: 20)
                                DockPreviewStageView(
                                    image: image,
                                    tileSize: canvasSize,
                                    availableWidth: geo.size.width - 32,
                                    hoveredSampleColor: $hoveredSampleColor,
                                    hoverSamplePoint: $hoverSamplePoint
                                )
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(.bottom, 74)
                        } else {
                            IconArtworkTile(
                                image: image,
                                canvasSize: canvasSize,
                                hoveredSampleColor: $hoveredSampleColor,
                                hoverSamplePoint: $hoverSamplePoint,
                                showGrid: g.showIconGrid
                            )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(.bottom, 44)
                        }

                        VStack {
                            Spacer()
                            CanvasBottomControlBar(
                                fitScale: fitScale,
                                maxPreviewScale: sliderMaxScale,
                                currentPreviewPoints: Int(round(canvasSize))
                            )
                        }
                        .padding(.bottom, 16)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }

                if g.dragOver {
                    DragReplaceOverlay()
                        .transition(.opacity)
                }
            } else {
                EmptyDropStageView()
            }

            if g.isSamplingImageColor {
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: "eyedropper")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.accentColor)

                        Text("Click on icon to sample color")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)

                        if let preview = hoveredSampleColor {
                            ZStack {
                                CheckerboardView(squareSize: 4)
                                    .clipShape(Circle())
                                Circle()
                                    .fill(Color(nsColor: preview))
                            }
                            .frame(width: 16, height: 16)
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.primary.opacity(0.2), lineWidth: 0.75)
                            )
                        }

                        Button("Cancel") {
                            NSCursor.arrow.set()
                            hoveredSampleColor = nil
                            hoverSamplePoint = nil
                            withAnimation(.snappy(duration: 0.2)) {
                                g.isSamplingImageColor = false
                            }
                        }
                        .adaptiveGlassButton()
                        .controlSize(.small)
                        .keyboardShortcut(.cancelAction)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .adaptiveGlassCapsule()
                    .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)

                    Spacer()
                }
                .padding(.top, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            } else if let toast = g.exportToast {
                VStack {
                    ExportToastView(toast: toast) {
                        g.dismissToast()
                    }
                    Spacer()
                }
                .padding(.top, 12)
                .padding(.horizontal, 16)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDrop(of: [.fileURL], isTargeted: $g.dragOver.animation(.snappy(duration: 0.2))) { providers in
            handleDroppedProviders(providers)
        }
        .onExitCommand {
            if g.isSamplingImageColor {
                NSCursor.arrow.set()
                hoveredSampleColor = nil
                hoverSamplePoint = nil
                withAnimation(.snappy(duration: 0.2)) {
                    g.isSamplingImageColor = false
                }
            }
        }
    }

    private func handleDroppedProviders(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            let resolvedURL: URL?
            if let url = item as? URL {
                resolvedURL = url
            } else if let data = item as? Data,
                      let path = String(data: data, encoding: .utf8) {
                resolvedURL = URL(string: path.trimmingCharacters(in: .whitespacesAndNewlines))
            } else if let nsString = item as? NSString {
                resolvedURL = URL(string: (nsString as String).trimmingCharacters(in: .whitespacesAndNewlines))
            } else {
                resolvedURL = nil
            }

            guard let fileURL = resolvedURL else { return }
            Task { @MainActor in
                g.loadImage(from: fileURL)
            }
        }
        return true
    }
}

// MARK: - Empty Drop State

private struct EmptyDropStageView: View {
    @EnvironmentObject var g: GlobalVariables
    @State private var isHovering = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(g.dragOver ? 0.18 : 0.11))
                    .frame(width: 72, height: 72)

                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 34, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.accentColor)
            }

            VStack(spacing: 5) {
                Text("Drop an Image Here")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)

                Text("PNG, JPG, GIF, TIFF, or PSD · 1024 × 1024 recommended")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                g.presentOpenImagePanel()
            } label: {
                Label("Browse Files…", systemImage: "folder")
                    .font(.body.weight(.medium))
            }
            .adaptiveGlassProminentButton()
            .controlSize(.large)
            .padding(.top, 2)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 30)
        .frame(maxWidth: 360, minHeight: 270)
        .background {
            dropCardBackground
        }
        .overlay {
            dropCardBorder
        }
        .scaleEffect(g.dragOver ? 1.02 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.78), value: g.dragOver)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            g.presentOpenImagePanel()
        }
        .padding(24)
    }

    @ViewBuilder
    private var dropCardBackground: some View {
        let fillColor = Color(nsColor: .controlBackgroundColor).opacity(g.dragOver ? 0.85 : 0.65)
        if #available(macOS 26.0, *) {
            ConcentricRectangle(corners: .concentric(minimum: .fixed(24)), isUniform: true)
                .fill(fillColor)
        } else {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(fillColor)
        }
    }

    @ViewBuilder
    private var dropCardBorder: some View {
        let strokeColor = g.dragOver ? Color.accentColor : Color.primary.opacity(isHovering ? 0.22 : 0.14)
        let strokeStyle = StrokeStyle(lineWidth: g.dragOver ? 2 : 1.25, dash: [6, 5])
        if #available(macOS 26.0, *) {
            ConcentricRectangle(corners: .concentric(minimum: .fixed(24)), isUniform: true)
                .stroke(strokeColor, style: strokeStyle)
                .padding(1)
        } else {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(strokeColor, style: strokeStyle)
        }
    }
}

// MARK: - Drag Replace Overlay

private struct DragReplaceOverlay: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    Color.accentColor,
                    style: StrokeStyle(lineWidth: 2, dash: [7, 5])
                )
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.accentColor.opacity(0.08))
                )
                .padding(16)

            Label("Drop to Replace Image", systemImage: "arrow.down.doc")
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .adaptiveGlassCapsule()
        }
    }
}

// MARK: - Icon Artwork Tile & Dock Preview Stage

private struct IconArtworkTile: View {
    @EnvironmentObject var g: GlobalVariables
    let image: NSImage
    let canvasSize: CGFloat
    @Binding var hoveredSampleColor: NSColor?
    @Binding var hoverSamplePoint: CGPoint?
    let showGrid: Bool

    var body: some View {
        let artworkSize = g.enablePadding
            ? GlobalVariables.applePaddedArtworkSize(for: canvasSize)
            : floor(canvasSize / 2.0) * 2.0
        let cornerRadius = g.enableRoundedCorners ? artworkSize * 0.225 : 0
        let iconShape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let scaledBox = artworkSize * CGFloat(g.imageScale)

        ZStack {
            ZStack {
                if g.selectedImageHasTransparency || g.imageScale < 0.999 {
                    Color(nsColor: g.selectedBackgroundColor)
                }

                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: scaledBox, height: scaledBox)
            }
            .frame(width: artworkSize, height: artworkSize)
            .clipped()
            .compositingGroup()
            .clipShape(iconShape)
            .overlay {
                if g.isSamplingImageColor {
                    ImageColorSamplingOverlay(
                        artworkSize: artworkSize,
                        hoveredSampleColor: $hoveredSampleColor,
                        hoverSamplePoint: $hoverSamplePoint,
                        onSample: { sampled in
                            g.colorOption = "custom"
                            g.selectedBackgroundColor = sampled
                            NSCursor.arrow.set()
                            hoveredSampleColor = nil
                            hoverSamplePoint = nil
                            withAnimation(.snappy(duration: 0.2)) {
                                g.isSamplingImageColor = false
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                g.colorSampleCompletedCount += 1
                            }
                        }
                    )
                    .clipShape(iconShape)
                }
            }
            .shadow(
                color: g.enableIconShadow ? .black.opacity(0.28) : .clear,
                radius: g.enableIconShadow ? artworkSize * 0.034 : 0,
                x: 0,
                y: g.enableIconShadow ? max(1, artworkSize * 0.015) : 0
            )
            .shadow(
                color: g.enableIconShadow ? .black.opacity(0.12) : .clear,
                radius: g.enableIconShadow ? 2 : 0,
                x: 0,
                y: g.enableIconShadow ? 1 : 0
            )

            if showGrid {
                AppleIconGridOverlay(size: canvasSize)
                    .transition(.opacity)
            }
        }
        .frame(width: canvasSize, height: canvasSize)
        .animation(.snappy(duration: 0.22), value: g.enableRoundedCorners)
        .animation(.snappy(duration: 0.22), value: g.enableIconShadow)
        .animation(.snappy(duration: 0.22), value: g.enablePadding)
    }
}

@MainActor
enum SystemDockIconCache {
    static let leftIcons: [NSImage] = loadIcons(from: [
        ["/System/Library/CoreServices/Finder.app"],
        ["/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app", "/Applications/Safari.app"],
        ["/System/Applications/Messages.app"]
    ])

    static let rightIcons: [NSImage] = loadIcons(from: [
        ["/System/Applications/Notes.app"],
        ["/System/Applications/Photos.app"],
        ["/System/Applications/System Settings.app", "/System/Applications/System Preferences.app"]
    ])

    private static func loadIcons(from candidateGroups: [[String]]) -> [NSImage] {
        candidateGroups.compactMap { paths in
            for path in paths where FileManager.default.fileExists(atPath: path) {
                let resolvedPath = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
                let icon = NSWorkspace.shared.icon(forFile: resolvedPath)
                let copy = (icon.copy() as? NSImage) ?? icon
                copy.size = NSSize(width: 256, height: 256)
                return copy
            }
            return nil
        }
    }
}

private struct DockPreviewStageView: View {
    @EnvironmentObject var g: GlobalVariables
    let image: NSImage
    let tileSize: CGFloat
    let availableWidth: CGFloat
    @Binding var hoveredSampleColor: NSColor?
    @Binding var hoverSamplePoint: CGPoint?

    private var iconSpacing: CGFloat {
        max(5, tileSize * 0.11)
    }

    private var iconsPerSide: Int {
        let paddingAndMargin: CGFloat = 48
        if availableWidth >= tileSize * 7 + iconSpacing * 6 + paddingAndMargin {
            return 3
        }
        if availableWidth >= tileSize * 5 + iconSpacing * 4 + paddingAndMargin {
            return 2
        }
        return 1
    }

    private var displayName: String {
        g.selectedImageName.isEmpty ? "icns creator" : g.selectedImageName
    }

    var body: some View {
        let sideCount = iconsPerSide
        let leftNeighbors = Array(SystemDockIconCache.leftIcons.prefix(sideCount))
        let rightNeighbors = Array(SystemDockIconCache.rightIcons.prefix(sideCount))
        let trayCornerRadius = max(14, tileSize * 0.30)
        let dotSize = max(3, min(4.5, tileSize * 0.065))

        VStack(spacing: max(6, tileSize * 0.12)) {
            Text(displayName)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .adaptiveGlassCapsule()
                .shadow(color: .black.opacity(0.14), radius: 6, x: 0, y: 2)

            HStack(alignment: .center, spacing: iconSpacing) {
                ForEach(Array(leftNeighbors.enumerated()), id: \.offset) { idx, neighbor in
                    VStack(spacing: max(2, tileSize * 0.05)) {
                        Image(nsImage: neighbor)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: tileSize, height: tileSize)

                        Circle()
                            .fill(idx == 0 ? Color.primary.opacity(0.55) : Color.clear)
                            .frame(width: dotSize, height: dotSize)
                    }
                }

                VStack(spacing: max(2, tileSize * 0.05)) {
                    IconArtworkTile(
                        image: image,
                        canvasSize: tileSize,
                        hoveredSampleColor: $hoveredSampleColor,
                        hoverSamplePoint: $hoverSamplePoint,
                        showGrid: false
                    )

                    Circle()
                        .fill(Color.primary.opacity(0.75))
                        .frame(width: dotSize, height: dotSize)
                }

                ForEach(Array(rightNeighbors.enumerated()), id: \.offset) { _, neighbor in
                    VStack(spacing: max(2, tileSize * 0.05)) {
                        Image(nsImage: neighbor)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: tileSize, height: tileSize)

                        Circle()
                            .fill(Color.clear)
                            .frame(width: dotSize, height: dotSize)
                    }
                }
            }
            .padding(.horizontal, max(10, tileSize * 0.18))
            .padding(.top, max(7, tileSize * 0.12))
            .padding(.bottom, max(4, tileSize * 0.07))
            .adaptiveGlassRoundedRect(cornerRadius: trayCornerRadius)
            .shadow(color: .black.opacity(0.24), radius: 16, x: 0, y: 8)
        }
    }
}

// MARK: - Floating Bottom Canvas Control Bar

private struct CanvasBottomControlBar: View {
    @EnvironmentObject var g: GlobalVariables
    let fitScale: Double
    let maxPreviewScale: Double
    let currentPreviewPoints: Int
    @State private var showPreviewScalePopover = false

    private var previewPillTitle: String {
        guard let scale = g.previewScale else {
            return "Fit"
        }
        return "\(GlobalVariables.formattedPreviewScale(scale))×"
    }

    private var isActual1xActive: Bool {
        g.previewScale.map { abs($0 - 1.0) < 0.005 } ?? false
    }

    private var actual1xTooltip: String {
        if g.showDockPreview {
            return "Actual Dock Icon Size (\(Int(round(g.systemAppIconSize))) pt)"
        }
        return "Actual Desktop Icon Size (\(Int(round(g.systemDesktopIconSize))) pt)"
    }

    var body: some View {
        AdaptiveGlassContainer(spacing: 6) {
            HStack(spacing: 1) {
                ForEach(CanvasBackdrop.allCases) { backdrop in
                    let isSelected = g.canvasBackdrop == backdrop
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            g.canvasBackdrop = backdrop
                        }
                    } label: {
                        Image(systemName: backdrop.systemImage)
                            .font(.system(size: 12.5, weight: .medium))
                            .frame(width: 28, height: 26)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(Color.primary.opacity(0.14))
                                }
                            }
                            .foregroundStyle(isSelected ? .primary : .secondary)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("\(backdrop.label) Backdrop")
                }
            }
            .padding(4)
            .adaptiveGlassCapsule()

            HStack(spacing: 2) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        g.showIconGrid.toggle()
                    }
                } label: {
                    Image(systemName: "grid")
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 30, height: 26)
                        .background {
                            if g.showIconGrid {
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.18))
                            }
                        }
                        .foregroundStyle(g.showIconGrid ? Color.accentColor : .secondary)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Toggle Apple Icon Grid (⌘G)")

                Button {
                    g.refreshSystemAppIconSize()
                    withAnimation(.snappy(duration: 0.22)) {
                        g.showDockPreview.toggle()
                    }
                } label: {
                    Image(systemName: "dock.rectangle")
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 30, height: 26)
                        .background {
                            if g.showDockPreview {
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.18))
                            }
                        }
                        .foregroundStyle(g.showDockPreview ? Color.accentColor : .secondary)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Toggle Dock Preview (⌥⌘D)")
            }
            .padding(4)
            .adaptiveGlassCapsule()

            HStack(spacing: 3) {
                Button {
                    g.refreshSystemAppIconSize()
                    withAnimation(.snappy(duration: 0.18)) {
                        if isActual1xActive {
                            g.resetPreviewScale()
                        } else {
                            g.previewScale = 1.0
                        }
                    }
                } label: {
                    Text("1×")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .frame(height: 26)
                        .padding(.horizontal, 7)
                        .background {
                            if isActual1xActive {
                                Capsule()
                                    .fill(Color.accentColor.opacity(0.18))
                            }
                        }
                        .foregroundStyle(isActual1xActive ? Color.accentColor : .secondary)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help(actual1xTooltip)

                Rectangle()
                    .fill(Color.primary.opacity(0.14))
                    .frame(width: 1, height: 14)

                Button {
                    g.refreshSystemAppIconSize()
                    showPreviewScalePopover.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Text(previewPillTitle)
                            .font(.caption.monospacedDigit().weight(.medium))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(g.previewScale != nil ? Color.accentColor : .primary)
                    .frame(height: 26)
                    .padding(.horizontal, 7)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .help("Preview Icon Size")
                .popover(isPresented: $showPreviewScalePopover, arrowEdge: .top) {
                    PreviewScalePopover(
                        fitScale: fitScale,
                        maxScale: maxPreviewScale,
                        currentPreviewPoints: currentPreviewPoints,
                        isPresented: $showPreviewScalePopover
                    )
                    .environmentObject(g)
                }
            }
            .padding(4)
            .adaptiveGlassCapsule()
        }
        .onChange(of: g.selectedImage == nil) { isEmpty in
            if isEmpty {
                showPreviewScalePopover = false
            }
        }
    }
}

private struct PreviewScalePopover: View {
    @EnvironmentObject var g: GlobalVariables
    let fitScale: Double
    let maxScale: Double
    let currentPreviewPoints: Int
    @Binding var isPresented: Bool

    @State private var scaleInput: String = ""
    @FocusState private var isInputFocused: Bool

    private var effectiveSliderValue: Double {
        min(max(g.previewScale ?? fitScale, GlobalVariables.minPreviewScale), maxScale)
    }

    private func commitScaleInput() {
        if let parsed = GlobalVariables.parsePreviewScale(scaleInput, maxScale: maxScale) {
            g.previewScale = parsed
        }
        scaleInput = GlobalVariables.formattedPreviewScale(g.previewScale ?? fitScale)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text("Preview Size")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)

                Spacer(minLength: 4)

                if g.previewScale != nil {
                    Button {
                        isInputFocused = false
                        withAnimation(.snappy(duration: 0.16)) {
                            g.resetPreviewScale()
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 20, height: 20)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Reset to Fit")
                }

                HStack(spacing: 2) {
                    TextField("1.00", text: $scaleInput)
                        .textFieldStyle(.plain)
                        .adaptiveFocusEffectDisabled(false)
                        .focused($isInputFocused)
                        .font(.caption.monospacedDigit().weight(.medium))
                        .multilineTextAlignment(.trailing)
                        .frame(width: 38)
                        .onSubmit {
                            commitScaleInput()
                            isInputFocused = false
                        }

                    Text("×")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 6)
                .frame(height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.5)
                )

                Stepper(
                    "",
                    onIncrement: {
                        isInputFocused = false
                        withAnimation(.snappy(duration: 0.16)) {
                            g.stepPreviewScale(by: GlobalVariables.previewScaleStep, fitScale: fitScale, maxScale: maxScale)
                        }
                    },
                    onDecrement: {
                        isInputFocused = false
                        withAnimation(.snappy(duration: 0.16)) {
                            g.stepPreviewScale(by: -GlobalVariables.previewScaleStep, fitScale: fitScale, maxScale: maxScale)
                        }
                    }
                )
                .labelsHidden()
                .controlSize(.small)
            }

            Slider(
                value: Binding(
                    get: { effectiveSliderValue },
                    set: { newValue in
                        if isInputFocused {
                            isInputFocused = false
                        }
                        g.previewScale = GlobalVariables.clampedPreviewScale(newValue, maxScale: maxScale)
                    }
                ),
                in: GlobalVariables.minPreviewScale...maxScale
            )
            .controlSize(.small)

            HStack(spacing: 6) {
                let is1xSelected = g.previewScale.map { abs($0 - 1.0) < 0.005 } ?? false
                let is2xSelected = g.previewScale.map { abs($0 - 2.0) < 0.005 } ?? false
                let isFitSelected = g.previewScale == nil

                PreviewScalePresetChip(title: g.showDockPreview ? "1× Dock" : "1× Desktop", isSelected: is1xSelected) {
                    isInputFocused = false
                    withAnimation(.snappy(duration: 0.16)) {
                        g.previewScale = 1.0
                    }
                }

                PreviewScalePresetChip(title: "2×", isSelected: is2xSelected) {
                    isInputFocused = false
                    withAnimation(.snappy(duration: 0.16)) {
                        g.previewScale = 2.0
                    }
                }

                PreviewScalePresetChip(title: "Fit", isSelected: isFitSelected) {
                    isInputFocused = false
                    withAnimation(.snappy(duration: 0.16)) {
                        g.resetPreviewScale()
                    }
                }
            }

            Text("\(g.activeReferenceLabel): \(Int(round(g.activeReferenceIconSize))) pt · Preview: \(currentPreviewPoints) pt")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: 260)
        .adaptiveFocusEffectDisabled()
        .onAppear {
            g.refreshSystemAppIconSize()
            scaleInput = GlobalVariables.formattedPreviewScale(g.previewScale ?? fitScale)
        }
        .onChange(of: g.previewScale) { newVal in
            if !isInputFocused {
                scaleInput = GlobalVariables.formattedPreviewScale(newVal ?? fitScale)
            }
        }
        .onChange(of: isInputFocused) { focused in
            if !focused {
                commitScaleInput()
            }
        }
    }
}

private struct PreviewScalePresetChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(isSelected ? Color.accentColor : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? Color.accentColor.opacity(0.15) : Color.primary.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(
                            isSelected ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.08),
                            lineWidth: 0.75
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Canvas Backdrops & Apple Icon Grid

private struct CanvasBackdropView: View {
    let backdrop: CanvasBackdrop
    let wallpaperImage: NSImage?

    var body: some View {
        switch backdrop {
        case .auto:
            Color(nsColor: .underPageBackgroundColor)
        case .light:
            Color(white: 0.96)
        case .dark:
            Color(white: 0.11)
        case .checkerboard:
            CheckerboardView(squareSize: 14)
        case .wallpaper:
            if let wallpaperImage {
                GeometryReader { proxy in
                    Image(nsImage: wallpaperImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                }
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.12, green: 0.19, blue: 0.34),
                        Color(red: 0.25, green: 0.24, blue: 0.45),
                        Color(red: 0.68, green: 0.41, blue: 0.44)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }
}

private struct CheckerboardView: View {
    let squareSize: CGFloat

    var body: some View {
        Canvas { context, size in
            let light = Color(white: 0.90)
            let dark = Color(white: 0.80)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(light))

            let cols = Int(ceil(size.width / squareSize))
            let rows = Int(ceil(size.height / squareSize))
            for row in 0..<rows {
                for col in 0..<cols where (row + col).isMultiple(of: 2) {
                    let rect = CGRect(
                        x: CGFloat(col) * squareSize,
                        y: CGFloat(row) * squareSize,
                        width: squareSize,
                        height: squareSize
                    )
                    context.fill(Path(rect), with: .color(dark))
                }
            }
        }
    }
}

private struct AppleIconGridOverlay: View {
    let size: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            let rect = CGRect(origin: .zero, size: canvasSize)
            let guideColor = Color.accentColor.opacity(0.45)
            let subtleColor = Color.primary.opacity(0.20)

            // Outer 1024px frame
            context.stroke(
                Path(rect),
                with: .color(subtleColor),
                lineWidth: 1
            )

            // Calibrated Apple squircle safe zone
            let safeSide = GlobalVariables.applePaddedArtworkSize(for: canvasSize.width)
            let inset = (canvasSize.width - safeSide) / 2.0
            let safeRect = rect.insetBy(dx: inset, dy: inset)
            let safeRadius = safeRect.width * 0.225
            context.stroke(
                Path(roundedRect: safeRect, cornerRadius: safeRadius, style: .continuous),
                with: .color(guideColor),
                style: StrokeStyle(lineWidth: 1.25, dash: [4, 3])
            )

            // Horizontal & vertical centerlines
            var axes = Path()
            axes.move(to: CGPoint(x: rect.midX, y: 0))
            axes.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            axes.move(to: CGPoint(x: 0, y: rect.midY))
            axes.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            context.stroke(axes, with: .color(subtleColor), lineWidth: 0.75)

            // 45° diagonals
            var diagonals = Path()
            diagonals.move(to: CGPoint(x: 0, y: 0))
            diagonals.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            diagonals.move(to: CGPoint(x: rect.maxX, y: 0))
            diagonals.addLine(to: CGPoint(x: 0, y: rect.maxY))
            context.stroke(diagonals, with: .color(subtleColor.opacity(0.75)), lineWidth: 0.75)

            // Optical balance keyline circles
            let outerCircleDiameter = safeRect.width * 0.88
            let innerCircleDiameter = safeRect.width * 0.62
            for diameter in [outerCircleDiameter, innerCircleDiameter] {
                let circleRect = CGRect(
                    x: rect.midX - diameter / 2,
                    y: rect.midY - diameter / 2,
                    width: diameter,
                    height: diameter
                )
                context.stroke(Path(ellipseIn: circleRect), with: .color(guideColor.opacity(0.65)), lineWidth: 0.75)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

// MARK: - Top Floating Export Toast

private struct ExportToastView: View {
    let toast: ExportToast
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(toast.isError ? Color.orange : Color.green)

            VStack(alignment: .leading, spacing: 1) {
                Text(toast.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(toast.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if !toast.revealURLs.isEmpty, !toast.isError {
                Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting(toast.revealURLs)
                }
                .adaptiveGlassButton()
                .controlSize(.small)
            }

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 20, height: 20)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Dismiss")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .adaptiveGlassCapsule()
        .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)
    }
}

// MARK: - Trailing Inspector Panel

struct InspectorPanelView: View {
    @EnvironmentObject var g: GlobalVariables
    @State private var showColorPopover = false

    private let colorPresets: [(name: String, color: NSColor, isClear: Bool)] = [
        ("Transparent", .clear, true),
        ("White", .white, false),
        ("Graphite", NSColor(white: 0.14, alpha: 1.0), false),
        ("Slate", NSColor(red: 0.24, green: 0.28, blue: 0.34, alpha: 1.0), false),
        ("Blue", .systemBlue, false)
    ]

    private var resolutionWarning: String? {
        guard let size = g.imagePixelSize else { return nil }
        let width = Int(size.width)
        let height = Int(size.height)
        if width < 1024 || height < 1024 || width != height {
            return "Best results with 1024×1024 square"
        }
        return nil
    }

    private var isCustomColorSelected: Bool {
        !colorPresets.contains { nsColorsMatch(g.selectedBackgroundColor, $0.color) }
    }

    private var exportButtonTitle: String {
        switch g.exportMode {
        case .iconset:
            return "Export .iconset & .icns…"
        case .icns:
            let count = g.selectedResolutions.count
            return count == 1 ? "Export 1 .icns…" : "Export \(count) .icns…"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // SOURCE SECTION
                    InspectorSection("Source") {
                        if let image = g.selectedImage {
                            HStack(spacing: 10) {
                                Image(nsImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 40, height: 40)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(g.selectedImageName.isEmpty ? "Untitled" : g.selectedImageName)
                                        .font(.callout.weight(.medium))
                                        .lineLimit(1)
                                        .truncationMode(.middle)

                                    if let size = g.imagePixelSize {
                                        Text("\(Int(size.width)) × \(Int(size.height)) px")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Spacer(minLength: 0)
                            }

                            if let warning = resolutionWarning {
                                HStack(spacing: 6) {
                                    Image(systemName: "info.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                    Text(warning)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.top, 4)
                            }
                        } else {
                            HStack {
                                Text("No image selected")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button("Open…") {
                                    g.presentOpenImagePanel()
                                }
                                .controlSize(.small)
                            }
                        }
                    }

                    // APPEARANCE SECTION
                    InspectorSection("Appearance") {
                        VStack(alignment: .leading, spacing: 8) {
                            InspectorToggleRow("Rounded Corners", isOn: $g.enableRoundedCorners)
                            InspectorToggleRow("Subtle Shadow", isOn: $g.enableIconShadow)
                            InspectorToggleRow("Apple Icon Padding", isOn: $g.enablePadding)
                        }

                        Divider()
                            .padding(.vertical, 4)

                        InspectorScaleControl()

                        Divider()
                            .padding(.vertical, 4)

                        Text("Background Fill")
                            .font(.callout)
                            .foregroundStyle(.primary)

                        HStack(spacing: 10) {
                            ForEach(colorPresets, id: \.name) { preset in
                                let isSelected = nsColorsMatch(g.selectedBackgroundColor, preset.color)
                                Button {
                                    g.colorOption = preset.name.lowercased()
                                    g.selectedBackgroundColor = preset.color
                                    g.isSamplingImageColor = false
                                } label: {
                                    ZStack {
                                        if preset.isClear {
                                            CheckerboardView(squareSize: 5)
                                                .frame(width: 20, height: 20)
                                                .clipShape(Circle())
                                                .overlay {
                                                    Rectangle()
                                                        .fill(Color.red.opacity(0.85))
                                                        .frame(width: 1.5, height: 18)
                                                        .rotationEffect(.degrees(45))
                                                }
                                        } else {
                                            Circle()
                                                .fill(Color(nsColor: preset.color))
                                                .frame(width: 20, height: 20)
                                        }
                                    }
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.primary.opacity(0.18), lineWidth: 0.75)
                                    )
                                    .padding(2)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.75)
                                    )
                                }
                                .buttonStyle(.plain)
                                .help(preset.name)
                            }

                            Button {
                                g.colorOption = "custom"
                                if g.isSamplingImageColor {
                                    g.isSamplingImageColor = false
                                }
                                showColorPopover.toggle()
                            } label: {
                                RainbowWheelSwatch(size: 20)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.primary.opacity(0.18), lineWidth: 0.75)
                                    )
                                    .padding(2)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(isCustomColorSelected ? Color.accentColor : Color.clear, lineWidth: 1.75)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help("Custom Color…")
                            .popover(isPresented: $showColorPopover, arrowEdge: .leading) {
                                ModernColorPickerPopover(
                                    selectedColor: Binding(
                                        get: { g.selectedBackgroundColor },
                                        set: { newColor in
                                            g.colorOption = "custom"
                                            g.selectedBackgroundColor = newColor
                                        }
                                    ),
                                    isPresented: $showColorPopover
                                )
                                .environmentObject(g)
                            }

                            Spacer(minLength: 0)
                        }
                        .padding(.top, 2)
                    }

                    // OUTPUT SECTION
                    InspectorSection("Output") {
                        if g.exportMode == .iconset {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Bundle")
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(g.defaultExportFileName).iconset")
                                        .font(.caption.monospaced())
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }

                                HStack {
                                    Text("Assets")
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("10 PNGs (16–512 pt @1x/@2x)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Divider()

                                HStack {
                                    Text("Combined Icon")
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(g.defaultExportFileName).icns")
                                        .font(.caption.monospaced())
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Resolutions")
                                        .font(.callout.weight(.medium))
                                    Spacer()
                                    Button(g.isToggled_All ? "None" : "All") {
                                        g.toggleAllResolutions(!g.isToggled_All)
                                    }
                                    .buttonStyle(.borderless)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Color.accentColor)
                                }

                                let columns = [
                                    GridItem(.flexible(), spacing: 6),
                                    GridItem(.flexible(), spacing: 6)
                                ]

                                LazyVGrid(columns: columns, spacing: 6) {
                                    ForEach(IconResolution.allCases) { res in
                                        let enabled = g.isResolutionEnabled(res)
                                        Button {
                                            g.setResolution(res, enabled: !enabled)
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundStyle(enabled ? Color.accentColor : .secondary)

                                                VStack(alignment: .leading, spacing: 0) {
                                                    Text(res.label)
                                                        .font(.caption.weight(.medium))
                                                        .foregroundStyle(.primary)
                                                    Text(res.dpiLabel)
                                                        .font(.caption2)
                                                        .foregroundStyle(.secondary)
                                                }
                                                Spacer(minLength: 0)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 6)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .fill(enabled ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .strokeBorder(
                                                        enabled ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.08),
                                                        lineWidth: 0.75
                                                    )
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(14)
            }
            .adaptiveTopScrollEdgeHidden()

            Divider()

            // PINNED EXPORT FOOTER
            VStack(spacing: 0) {
                Button {
                    g.presentExportPanel()
                } label: {
                    HStack(spacing: 6) {
                        if g.isExporting {
                            ProgressView()
                                .controlSize(.small)
                            Text("Exporting…")
                        } else {
                            Label(exportButtonTitle, systemImage: "square.and.arrow.up")
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .adaptiveGlassProminentButton()
                .controlSize(.large)
                .disabled(!g.canExport)
            }
            .padding(14)
        }
        .onChange(of: g.colorSampleCompletedCount) { _ in
            DispatchQueue.main.async {
                if g.isInspectorVisible {
                    showColorPopover = true
                }
            }
        }
        .onChange(of: g.isInspectorVisible) { visible in
            if !visible {
                showColorPopover = false
            }
        }
    }
}

private func nsColorsMatch(_ lhs: NSColor, _ rhs: NSColor, tolerance: CGFloat = 0.02) -> Bool {
    guard let a = lhs.usingColorSpace(.sRGB),
          let b = rhs.usingColorSpace(.sRGB) else {
        return false
    }
    return abs(a.redComponent - b.redComponent) < tolerance
        && abs(a.greenComponent - b.greenComponent) < tolerance
        && abs(a.blueComponent - b.blueComponent) < tolerance
        && abs(a.alphaComponent - b.alphaComponent) < tolerance
}

// MARK: - Rainbow Swatch & Modern Color Picker Popover

private struct RainbowWheelSwatch: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    AngularGradient(
                        colors: [.red, .orange, .yellow, .green, .cyan, .blue, .indigo, .purple, .pink, .red],
                        center: .center
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.65), .white.opacity(0.15), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.5
                    )
                )
        }
        .frame(width: size, height: size)
    }
}

private struct ImageColorSamplingOverlay: View {
    @EnvironmentObject var g: GlobalVariables
    let artworkSize: CGFloat
    @Binding var hoveredSampleColor: NSColor?
    @Binding var hoverSamplePoint: CGPoint?
    let onSample: (NSColor) -> Void

    var body: some View {
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .applyContinuousHover { phase in
                    switch phase {
                    case .active(let location):
                        NSCursor.crosshair.set()
                        hoverSamplePoint = location
                        hoveredSampleColor = g.sampleImageColor(at: location, in: artworkSize)
                    case .ended:
                        NSCursor.arrow.set()
                        hoverSamplePoint = nil
                        hoveredSampleColor = nil
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            hoverSamplePoint = value.location
                            hoveredSampleColor = g.sampleImageColor(at: value.location, in: artworkSize)
                        }
                        .onEnded { value in
                            if let sampled = g.sampleImageColor(at: value.location, in: artworkSize) {
                                onSample(sampled)
                            }
                        }
                )

            if let point = hoverSamplePoint, let color = hoveredSampleColor {
                ZStack {
                    CheckerboardView(squareSize: 5)
                        .clipShape(Circle())
                    Circle()
                        .fill(Color(nsColor: color))
                }
                .frame(width: 28, height: 28)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 2.5)
                )
                .shadow(color: .black.opacity(0.35), radius: 4, x: 0, y: 2)
                .position(
                    x: min(max(point.x, 18), artworkSize - 18),
                    y: max(point.y - 26, 18)
                )
                .allowsHitTesting(false)
            }
        }
        .onDisappear {
            NSCursor.arrow.set()
            hoverSamplePoint = nil
            hoveredSampleColor = nil
        }
    }
}

private enum ColorPickerTab: String, CaseIterable, Identifiable {
    case grid = "Grid"
    case spectrum = "Spectrum"
    case sliders = "Sliders"

    var id: String { rawValue }
}

private struct ModernColorPickerPopover: View {
    @EnvironmentObject var g: GlobalVariables
    @Binding var selectedColor: NSColor
    @Binding var isPresented: Bool
    @State private var activeTab: ColorPickerTab = .grid

    private var srgbColor: NSColor {
        selectedColor.usingColorSpace(.sRGB) ?? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
    }

    private var opaqueNSColor: NSColor {
        let c = srgbColor
        return NSColor(srgbRed: c.redComponent, green: c.greenComponent, blue: c.blueComponent, alpha: 1.0)
    }

    private var currentAlpha: CGFloat {
        srgbColor.alphaComponent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Button {
                    isPresented = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        if g.selectedImage != nil {
                            withAnimation(.snappy(duration: 0.2)) {
                                g.isSamplingImageColor = true
                            }
                        } else {
                            g.showToast(
                                ExportToast(
                                    title: "No Image Loaded",
                                    subtitle: "Drop or open an image to sample colors from it.",
                                    outputURL: nil,
                                    isError: false
                                )
                            )
                        }
                    }
                } label: {
                    Image(systemName: "eyedropper")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help("Sample Color from Image")

                Spacer()

                Text("Colors")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Button {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help("Close")
            }

            // Segmented Tabs
            Picker("", selection: $activeTab) {
                ForEach(ColorPickerTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            // Picker Body
            Group {
                switch activeTab {
                case .grid:
                    ColorGridPickerView(selectedColor: $selectedColor)
                case .spectrum:
                    ColorSpectrumPickerView(selectedColor: $selectedColor)
                case .sliders:
                    ColorSlidersPickerView(selectedColor: $selectedColor)
                }
            }
            .frame(height: 186)

            // Opacity Section
            VStack(alignment: .leading, spacing: 6) {
                Text("OPACITY")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    OpacitySliderView(
                        alpha: Binding(
                            get: { currentAlpha },
                            set: { newAlpha in
                                let c = srgbColor
                                selectedColor = NSColor(
                                    srgbRed: c.redComponent,
                                    green: c.greenComponent,
                                    blue: c.blueComponent,
                                    alpha: min(max(newAlpha, 0), 1)
                                )
                            }
                        ),
                        opaqueColor: Color(nsColor: opaqueNSColor),
                        currentColor: Color(nsColor: srgbColor)
                    )

                    Text("\(Int(round(currentAlpha * 100)))%")
                        .font(.caption.monospacedDigit().weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.08))
                        )
                }
            }

            Divider()

            // Bottom Swatch Dock
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    CheckerboardView(squareSize: 6)
                    Color(nsColor: selectedColor)
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.75)
                )

                let columns = Array(repeating: GridItem(.fixed(24), spacing: 7), count: 5)
                LazyVGrid(columns: columns, alignment: .leading, spacing: 7) {
                    ForEach(Array(g.savedSwatches.enumerated()), id: \.offset) { index, swatch in
                        let isSelected = nsColorsMatch(selectedColor, swatch)
                        Button {
                            selectedColor = swatch
                        } label: {
                            ZStack {
                                CheckerboardView(squareSize: 5)
                                    .frame(width: 20, height: 20)
                                    .clipShape(Circle())
                                Circle()
                                    .fill(Color(nsColor: swatch))
                                    .frame(width: 20, height: 20)
                            }
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.primary.opacity(0.18), lineWidth: 0.75)
                            )
                            .padding(2)
                            .overlay(
                                Circle()
                                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.75)
                            )
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Remove Swatch", role: .destructive) {
                                g.removeSavedSwatch(at: index)
                            }
                        }
                    }

                    Button {
                        g.addSavedSwatch(selectedColor)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.primary)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Color.primary.opacity(0.10)))
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
                            )
                            .padding(2)
                    }
                    .buttonStyle(.plain)
                    .help("Save Current Color")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .frame(width: 268)
    }
}

private struct ColorGridPickerView: View {
    @Binding var selectedColor: NSColor

    private static let hueColumns: [CGFloat] = [
        0.55, 0.61, 0.72, 0.78, 0.88, 0.98, 0.03, 0.08, 0.12, 0.16, 0.23, 0.34
    ]

    private static let palette: [[NSColor]] = {
        var rows: [[NSColor]] = []

        // Row 0: 12-step grayscale from white to black
        let grayRow = (0..<12).map { col -> NSColor in
            let white = 1.0 - (CGFloat(col) / 11.0)
            return NSColor(srgbRed: white, green: white, blue: white, alpha: 1.0)
        }
        rows.append(grayRow)

        // Rows 1..9: 12 hues transitioning from deep dark tones to light pastel tints
        for row in 1..<10 {
            let t = CGFloat(row - 1) / 8.0 // 0 (darkest) ... 1 (lightest)
            let brightness: CGFloat
            let saturation: CGFloat
            if t <= 0.45 {
                let k = t / 0.45
                brightness = 0.26 + k * 0.74
                saturation = 0.92 + k * 0.08
            } else {
                let k = (t - 0.45) / 0.55
                brightness = 1.0
                saturation = 1.0 - k * 0.80
            }

            let hueRow = hueColumns.map { hue in
                NSColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1.0)
                    .usingColorSpace(.sRGB) ?? .white
            }
            rows.append(hueRow)
        }
        return rows
    }()

    var body: some View {
        GeometryReader { geo in
            let cellWidth = geo.size.width / 12.0
            let cellHeight = geo.size.height / 10.0

            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    ForEach(0..<10, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<12, id: \.self) { col in
                                let cellColor = Self.palette[row][col]
                                let isMatched = nsColorsMatchOpaque(selectedColor, cellColor)

                                Rectangle()
                                    .fill(Color(nsColor: cellColor))
                                    .frame(width: cellWidth, height: cellHeight)
                                    .overlay {
                                        if isMatched {
                                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                                .stroke(Color.white, lineWidth: 2)
                                                .shadow(color: .black.opacity(0.45), radius: 1)
                                        }
                                    }
                            }
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let col = min(max(Int(value.location.x / cellWidth), 0), 11)
                        let row = min(max(Int(value.location.y / cellHeight), 0), 9)
                        let picked = Self.palette[row][col]
                        let existingAlpha = selectedColor.usingColorSpace(.sRGB)?.alphaComponent ?? 1.0
                        let nextAlpha = existingAlpha > 0.05 ? existingAlpha : 1.0
                        selectedColor = NSColor(
                            srgbRed: picked.redComponent,
                            green: picked.greenComponent,
                            blue: picked.blueComponent,
                            alpha: nextAlpha
                        )
                    }
            )
        }
    }

    private func nsColorsMatchOpaque(_ lhs: NSColor, _ rhs: NSColor) -> Bool {
        guard let a = lhs.usingColorSpace(.sRGB),
              let b = rhs.usingColorSpace(.sRGB) else {
            return false
        }
        let tolerance: CGFloat = 0.025
        return abs(a.redComponent - b.redComponent) < tolerance
            && abs(a.greenComponent - b.greenComponent) < tolerance
            && abs(a.blueComponent - b.blueComponent) < tolerance
    }
}

private struct ColorSpectrumPickerView: View {
    @Binding var selectedColor: NSColor

    private var hsbPosition: (x: CGFloat, y: CGFloat, opaque: NSColor) {
        let srgb = selectedColor.usingColorSpace(.sRGB) ?? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
        var h: CGFloat = 0
        var s: CGFloat = 0
        var b: CGFloat = 1
        var a: CGFloat = 1
        srgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)

        let y: CGFloat
        if b < 0.999 {
            y = 0.5 + (1.0 - b) * 0.5
        } else {
            y = s * 0.5
        }
        let opaque = NSColor(srgbRed: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent, alpha: 1.0)
        return (min(max(h, 0), 1), min(max(y, 0), 1), opaque)
    }

    var body: some View {
        GeometryReader { geo in
            let pos = hsbPosition
            let reticleX = pos.x * geo.size.width
            let reticleY = pos.y * geo.size.height

            ZStack {
                LinearGradient(
                    colors: (0...12).map { step in
                        Color(hue: Double(step) / 12.0, saturation: 1, brightness: 1)
                    },
                    startPoint: .leading,
                    endPoint: .trailing
                )

                LinearGradient(
                    stops: [
                        .init(color: .white, location: 0.0),
                        .init(color: .clear, location: 0.5),
                        .init(color: .black, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Circle()
                    .fill(Color(nsColor: pos.opaque))
                    .frame(width: 16, height: 16)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 2.5)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 2, x: 0, y: 1)
                    .position(x: reticleX, y: reticleY)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let nx = min(max(value.location.x / max(geo.size.width, 1), 0), 1)
                        let ny = min(max(value.location.y / max(geo.size.height, 1), 0), 1)

                        let saturation: CGFloat
                        let brightness: CGFloat
                        if ny <= 0.5 {
                            saturation = ny * 2.0
                            brightness = 1.0
                        } else {
                            saturation = 1.0
                            brightness = max(0, 1.0 - (ny - 0.5) * 2.0)
                        }

                        let existingAlpha = selectedColor.usingColorSpace(.sRGB)?.alphaComponent ?? 1.0
                        let nextAlpha = existingAlpha > 0.05 ? existingAlpha : 1.0
                        let hsbColor = NSColor(hue: nx, saturation: saturation, brightness: brightness, alpha: nextAlpha)
                        selectedColor = hsbColor.usingColorSpace(.sRGB) ?? hsbColor
                    }
            )
        }
    }
}

private struct ColorSlidersPickerView: View {
    @Binding var selectedColor: NSColor
    @State private var hexInput: String = ""

    private var srgb: NSColor {
        selectedColor.usingColorSpace(.sRGB) ?? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
    }

    private func updateRGB(r: CGFloat? = nil, g: CGFloat? = nil, b: CGFloat? = nil) {
        let current = srgb
        let existingAlpha = current.alphaComponent > 0.05 ? current.alphaComponent : 1.0
        selectedColor = NSColor(
            srgbRed: r ?? current.redComponent,
            green: g ?? current.greenComponent,
            blue: b ?? current.blueComponent,
            alpha: existingAlpha
        )
    }

    private func formattedHex(from color: NSColor) -> String {
        let c = color.usingColorSpace(.sRGB) ?? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
        let r = Int(round(min(max(c.redComponent, 0), 1) * 255))
        let g = Int(round(min(max(c.greenComponent, 0), 1) * 255))
        let b = Int(round(min(max(c.blueComponent, 0), 1) * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    private func applyHex(_ raw: String) {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cleaned.hasPrefix("#") {
            cleaned.removeFirst()
        }
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            hexInput = formattedHex(from: selectedColor)
            return
        }
        let r = CGFloat((value >> 16) & 0xFF) / 255.0
        let g = CGFloat((value >> 8) & 0xFF) / 255.0
        let b = CGFloat(value & 0xFF) / 255.0
        updateRGB(r: r, g: g, b: b)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ChannelGradientSlider(
                label: "Red",
                value: Binding(get: { srgb.redComponent }, set: { updateRGB(r: $0) }),
                gradientColors: [
                    Color(red: 0, green: srgb.greenComponent, blue: srgb.blueComponent),
                    Color(red: 1, green: srgb.greenComponent, blue: srgb.blueComponent)
                ],
                thumbColor: Color(red: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent)
            )

            ChannelGradientSlider(
                label: "Green",
                value: Binding(get: { srgb.greenComponent }, set: { updateRGB(g: $0) }),
                gradientColors: [
                    Color(red: srgb.redComponent, green: 0, blue: srgb.blueComponent),
                    Color(red: srgb.redComponent, green: 1, blue: srgb.blueComponent)
                ],
                thumbColor: Color(red: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent)
            )

            ChannelGradientSlider(
                label: "Blue",
                value: Binding(get: { srgb.blueComponent }, set: { updateRGB(b: $0) }),
                gradientColors: [
                    Color(red: srgb.redComponent, green: srgb.greenComponent, blue: 0),
                    Color(red: srgb.redComponent, green: srgb.greenComponent, blue: 1)
                ],
                thumbColor: Color(red: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent)
            )

            Spacer(minLength: 0)

            HStack {
                Text("Display P3 / sRGB Hex")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                TextField("#FFFFFF", text: $hexInput)
                    .textFieldStyle(.plain)
                    .adaptiveFocusEffectDisabled(false)
                    .font(.caption.monospaced().weight(.medium))
                    .multilineTextAlignment(.trailing)
                    .frame(width: 76)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(0.08))
                    )
                    .onSubmit {
                        applyHex(hexInput)
                    }
            }
        }
        .padding(.vertical, 4)
        .onAppear {
            hexInput = formattedHex(from: selectedColor)
        }
        .onChange(of: selectedColor) { newColor in
            let nextHex = formattedHex(from: newColor)
            if hexInput.uppercased() != nextHex {
                hexInput = nextHex
            }
        }
    }
}

private struct ChannelGradientSlider: View {
    let label: String
    @Binding var value: CGFloat
    let gradientColors: [Color]
    let thumbColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(round(min(max(value, 0), 1) * 255)))")
                    .font(.caption.monospacedDigit().weight(.medium))
                    .foregroundStyle(.primary)
            }

            GeometryReader { geo in
                let clamped = min(max(value, 0), 1)
                let thumbDiameter: CGFloat = 16
                let travel = max(geo.size.width - thumbDiameter, 1)
                let offsetX = clamped * travel

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: gradientColors,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
                        )

                    Circle()
                        .fill(thumbColor)
                        .frame(width: thumbDiameter, height: thumbDiameter)
                        .overlay(
                            Circle()
                                .strokeBorder(Color.white, lineWidth: 2)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                        .offset(x: offsetX)
                }
                .contentShape(Capsule())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            let pos = min(max(drag.location.x - thumbDiameter / 2, 0), travel)
                            value = pos / travel
                        }
                )
            }
            .frame(height: 16)
        }
    }
}

private struct OpacitySliderView: View {
    @Binding var alpha: CGFloat
    let opaqueColor: Color
    let currentColor: Color

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(alpha, 0), 1)
            let thumbDiameter: CGFloat = 20
            let travel = max(geo.size.width - thumbDiameter, 1)
            let offsetX = clamped * travel

            ZStack(alignment: .leading) {
                ZStack {
                    CheckerboardView(squareSize: 5)
                    LinearGradient(
                        colors: [opaqueColor.opacity(0), opaqueColor],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
                )

                ZStack {
                    CheckerboardView(squareSize: 4)
                        .clipShape(Circle())
                    Circle()
                        .fill(currentColor)
                }
                .frame(width: thumbDiameter, height: thumbDiameter)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 2.5)
                )
                .shadow(color: .black.opacity(0.32), radius: 2, x: 0, y: 1)
                .offset(x: offsetX)
            }
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let pos = min(max(drag.location.x - thumbDiameter / 2, 0), travel)
                        alpha = pos / travel
                    }
            )
        }
        .frame(height: 22)
    }
}

private struct InspectorToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        self._isOn = isOn
    }

    var body: some View {
        HStack {
            Text(title)
                .font(.callout)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct InspectorScaleControl: View {
    @EnvironmentObject var g: GlobalVariables
    @State private var scaleInput: String = GlobalVariables.formattedImageScale(GlobalVariables.defaultImageScale)
    @FocusState private var isInputFocused: Bool

    private var isCustomScale: Bool {
        abs(g.imageScale - GlobalVariables.defaultImageScale) > 0.005
    }

    private func commitScaleInput() {
        if let parsed = GlobalVariables.parseImageScale(scaleInput) {
            g.imageScale = parsed
        }
        scaleInput = GlobalVariables.formattedImageScale(g.imageScale)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("Image Scale")
                    .font(.callout)
                    .foregroundStyle(.primary)

                Spacer(minLength: 4)

                if isCustomScale {
                    Button {
                        isInputFocused = false
                        withAnimation(.snappy(duration: 0.16)) {
                            g.resetImageScale()
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 20, height: 20)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Reset Scale to 1.00×")
                }

                HStack(spacing: 2) {
                    TextField("1.00", text: $scaleInput)
                        .textFieldStyle(.plain)
                        .adaptiveFocusEffectDisabled(false)
                        .focused($isInputFocused)
                        .font(.caption.monospacedDigit().weight(.medium))
                        .multilineTextAlignment(.trailing)
                        .frame(width: 36)
                        .onSubmit {
                            commitScaleInput()
                            isInputFocused = false
                        }

                    Text("×")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 6)
                .frame(height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.5)
                )

                Stepper(
                    "",
                    onIncrement: {
                        isInputFocused = false
                        withAnimation(.snappy(duration: 0.16)) {
                            g.stepImageScale(by: GlobalVariables.imageScaleStep)
                        }
                    },
                    onDecrement: {
                        isInputFocused = false
                        withAnimation(.snappy(duration: 0.16)) {
                            g.stepImageScale(by: -GlobalVariables.imageScaleStep)
                        }
                    }
                )
                .labelsHidden()
                .controlSize(.small)
            }

            Slider(
                value: Binding(
                    get: { g.imageScale },
                    set: { newValue in
                        if isInputFocused {
                            isInputFocused = false
                        }
                        g.imageScale = GlobalVariables.clampedImageScale(newValue)
                    }
                ),
                in: GlobalVariables.minImageScale...GlobalVariables.maxImageScale
            )
            .controlSize(.small)
        }
        .onAppear {
            scaleInput = GlobalVariables.formattedImageScale(g.imageScale)
        }
        .onChange(of: g.imageScale) { newVal in
            if !isInputFocused {
                scaleInput = GlobalVariables.formattedImageScale(newVal)
            }
        }
        .onChange(of: isInputFocused) { focused in
            if !focused {
                commitScaleInput()
            }
        }
        .onChange(of: g.isInspectorVisible) { visible in
            if !visible {
                isInputFocused = false
            }
        }
    }
}

private struct InspectorSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 6) {
                content
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            )
        }
    }
}

// MARK: - Liquid Glass Compatibility Modifiers

struct AdaptiveGlassContainer<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: Content

    init(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                HStack(spacing: spacing) {
                    content
                }
            }
        } else {
            HStack(spacing: spacing) {
                content
            }
        }
    }
}

private enum HoverPhaseCompat {
    case active(CGPoint)
    case ended
}

private struct AnimatableInspectorPaneModifier: ViewModifier, Animatable {
    var width: CGFloat
    let fullWidth: CGFloat
    let isPresented: Bool

    var animatableData: CGFloat {
        get { width }
        set { width = newValue }
    }

    func body(content: Content) -> some View {
        let clampedWidth = max(0, width)
        let separatorOpacity = min(1, clampedWidth / 12)

        Color.clear
            .frame(width: clampedWidth)
            .overlay(alignment: .leading) {
                content
                    .frame(width: fullWidth)
                    .frame(maxHeight: .infinity)
            }
            .clipped()
            .background(alignment: .leading) {
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(.regularMaterial)
                        .opacity(clampedWidth > 0.5 ? 1 : 0)

                    Rectangle()
                        .fill(Color(nsColor: .separatorColor))
                        .frame(width: 1)
                        .opacity(separatorOpacity)
                }
                .frame(width: clampedWidth)
            }
            .allowsHitTesting(isPresented)
            .accessibilityHidden(!isPresented)
    }
}

extension View {
    @ViewBuilder
    func adaptiveGlassRoundedRect(cornerRadius: CGFloat) -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.75)
                )
        }
    }

    @ViewBuilder
    func adaptiveGlassCapsule() -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular, in: .capsule)
        } else {
            self
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                )
        }
    }

    @ViewBuilder
    func adaptiveInteractiveGlassCapsule(tint: Color? = nil) -> some View {
        if #available(macOS 26.0, *) {
            if let tint {
                self.glassEffect(.regular.tint(tint).interactive(), in: .capsule)
            } else {
                self.glassEffect(.regular.interactive(), in: .capsule)
            }
        } else {
            self
                .background {
                    if let tint {
                        Capsule().fill(tint)
                    } else {
                        Capsule().fill(.regularMaterial)
                    }
                }
                .overlay(
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                )
        }
    }

    @ViewBuilder
    fileprivate func applyContinuousHover(perform action: @escaping (HoverPhaseCompat) -> Void) -> some View {
        if #available(macOS 13.0, *) {
            self.onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    action(.active(location))
                case .ended:
                    action(.ended)
                }
            }
        } else {
            self
        }
    }

    @ViewBuilder
    func adaptiveGlassProminentButton() -> some View {
        if #available(macOS 26.0, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    func adaptiveGlassButton() -> some View {
        if #available(macOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    func adaptiveFocusEffectDisabled(_ disabled: Bool = true) -> some View {
        if #available(macOS 14.0, *) {
            self.focusEffectDisabled(disabled)
        } else {
            self
        }
    }

    @ViewBuilder
    func adaptiveToolbarBackgroundVisible() -> some View {
        if #available(macOS 15.0, *) {
            self.toolbarBackgroundVisibility(.visible, for: .windowToolbar)
        } else if #available(macOS 13.0, *) {
            self.toolbarBackground(.visible, for: .windowToolbar)
        } else {
            self
        }
    }

    @ViewBuilder
    func adaptiveTopScrollEdgeHidden() -> some View {
        if #available(macOS 26.0, *) {
            self.scrollEdgeEffectHidden(true, for: .top)
        } else {
            self
        }
    }

    @ViewBuilder
    func adaptiveInspector<Content: View>(
        isPresented: Bool,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        let inspectorWidth: CGFloat = 280
        HStack(spacing: 0) {
            self
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            content()
                .modifier(
                    AnimatableInspectorPaneModifier(
                        width: isPresented ? inspectorWidth : 0,
                        fullWidth: inspectorWidth,
                        isPresented: isPresented
                    )
                )
                .animation(.spring(response: 0.28, dampingFraction: 0.96), value: isPresented)
        }
    }
}

// MARK: - Thread-Safe Export Engine

struct ExportConfiguration: Sendable {
    let imagePath: String
    let imageName: String
    let destinationPath: String
    let mode: IconExportMode
    let resolutions: [Int]
    let enableRoundedCorners: Bool
    let enableIconShadow: Bool
    let enablePadding: Bool
    let bgRed: CGFloat
    let bgGreen: CGFloat
    let bgBlue: CGFloat
    let bgAlpha: CGFloat
    let sourceHasTransparency: Bool
    let imageScale: CGFloat
    let explicitOutputFileURL: URL?

    init(
        imagePath: String,
        imageName: String,
        destinationPath: String,
        mode: IconExportMode,
        resolutions: [Int],
        enableRoundedCorners: Bool,
        enableIconShadow: Bool,
        enablePadding: Bool,
        bgRed: CGFloat,
        bgGreen: CGFloat,
        bgBlue: CGFloat,
        bgAlpha: CGFloat,
        sourceHasTransparency: Bool,
        imageScale: CGFloat = 1.0,
        explicitOutputFileURL: URL? = nil
    ) {
        self.imagePath = imagePath
        self.imageName = imageName
        self.destinationPath = destinationPath
        self.mode = mode
        self.resolutions = resolutions
        self.enableRoundedCorners = enableRoundedCorners
        self.enableIconShadow = enableIconShadow
        self.enablePadding = enablePadding
        self.bgRed = bgRed
        self.bgGreen = bgGreen
        self.bgBlue = bgBlue
        self.bgAlpha = bgAlpha
        self.sourceHasTransparency = sourceHasTransparency
        self.imageScale = imageScale
        self.explicitOutputFileURL = explicitOutputFileURL
    }
}

struct ExportResult: Sendable {
    let outputURL: URL
    let generatedURLs: [URL]
    let sipsLog: String
    let iconutilLog: String
}

enum IconGeneratorError: LocalizedError {
    case unreadableSourceImage(String)
    case renderingFailed(Int)
    case processFailed(tool: String, status: Int32, details: String)

    var errorDescription: String? {
        switch self {
        case .unreadableSourceImage(let path):
            return "Could not decode image at \(URL(fileURLWithPath: path).lastPathComponent)."
        case .renderingFailed(let size):
            return "Failed to render \(size)×\(size) icon artwork."
        case .processFailed(let tool, let status, let details):
            let trimmed = details.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty
                ? "\(tool) exited with status \(status)."
                : "\(tool) error: \(trimmed)"
        }
    }
}

enum IconGenerator {
    static func export(config: ExportConfiguration) async throws -> ExportResult {
        try await Task.detached(priority: .userInitiated) {
            guard let sourceImage = NSImage(contentsOfFile: config.imagePath),
                  let sourceCGImage = extractCGImage(from: sourceImage) else {
                throw IconGeneratorError.unreadableSourceImage(config.imagePath)
            }

            switch config.mode {
            case .iconset:
                return try exportIconset(sourceCGImage: sourceCGImage, config: config)
            case .icns:
                return try exportIndividualIcns(sourceCGImage: sourceCGImage, config: config)
            }
        }.value
    }

    private static func prepareOutputDirectory(at url: URL) throws {
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), !isDir.boolValue {
            try FileManager.default.removeItem(at: url)
        }
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    private static func exportIconset(sourceCGImage: CGImage, config: ExportConfiguration) throws -> ExportResult {
        let destinationURL = URL(fileURLWithPath: config.destinationPath)
        try prepareOutputDirectory(at: destinationURL)

        let iconSetURL = destinationURL.appendingPathComponent("\(config.imageName).iconset")
        let outputIcnsURL = destinationURL.appendingPathComponent("\(config.imageName).icns")

        if FileManager.default.fileExists(atPath: iconSetURL.path) {
            try FileManager.default.removeItem(at: iconSetURL)
        }
        try FileManager.default.createDirectory(at: iconSetURL, withIntermediateDirectories: true)

        let baseSizes = [16, 32, 128, 256, 512]
        var sipsLogs: [String] = []

        for base in baseSizes {
            for scale in [1, 2] {
                let pixelSize = base * scale
                guard let pngData = renderIconPNGData(from: sourceCGImage, size: pixelSize, config: config) else {
                    throw IconGeneratorError.renderingFailed(pixelSize)
                }

                let fileName = "icon_\(base)x\(base)\(scale == 2 ? "@2x" : "").png"
                let fileURL = iconSetURL.appendingPathComponent(fileName)
                try pngData.write(to: fileURL)

                let sipsOutput = try runTool(
                    executablePath: "/usr/bin/sips",
                    arguments: [
                        "-s", "format", "png",
                        "-z", "\(pixelSize)", "\(pixelSize)",
                        fileURL.path,
                        "--out", fileURL.path
                    ]
                )
                if !sipsOutput.isEmpty {
                    sipsLogs.append(sipsOutput)
                }
            }
        }

        let iconutilOutput = try runTool(
            executablePath: "/usr/bin/iconutil",
            arguments: ["-c", "icns", iconSetURL.path, "-o", outputIcnsURL.path]
        )

        return ExportResult(
            outputURL: outputIcnsURL,
            generatedURLs: [outputIcnsURL],
            sipsLog: sipsLogs.joined(separator: "\n"),
            iconutilLog: iconutilOutput
        )
    }

    private static func exportIndividualIcns(sourceCGImage: CGImage, config: ExportConfiguration) throws -> ExportResult {
        let destinationURL = URL(fileURLWithPath: config.destinationPath)
        var sipsLogs: [String] = []
        var generatedURLs: [URL] = []

        if let explicitURL = config.explicitOutputFileURL, config.resolutions.count == 1 {
            try prepareOutputDirectory(at: explicitURL.deletingLastPathComponent())
        } else {
            try prepareOutputDirectory(at: destinationURL)
        }

        for res in config.resolutions {
            guard let pngData = renderIconPNGData(from: sourceCGImage, size: res, config: config) else {
                throw IconGeneratorError.renderingFailed(res)
            }

            let tempPNGURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("icns_creator_\(UUID().uuidString)_\(res).png")
            let outputICNSURL: URL
            if let explicitURL = config.explicitOutputFileURL, config.resolutions.count == 1 {
                outputICNSURL = explicitURL
            } else {
                outputICNSURL = destinationURL.appendingPathComponent("\(config.imageName)_\(res)x\(res).icns")
            }

            if FileManager.default.fileExists(atPath: outputICNSURL.path) {
                try FileManager.default.removeItem(at: outputICNSURL)
            }

            try pngData.write(to: tempPNGURL)
            defer {
                try? FileManager.default.removeItem(at: tempPNGURL)
            }

            let dpi = [32, 64, 256, 512, 1024].contains(res) ? "144" : "72"
            let convertLog = try runTool(
                executablePath: "/usr/bin/sips",
                arguments: [
                    "--setProperty", "dpiWidth", dpi,
                    "--setProperty", "dpiHeight", dpi,
                    "-s", "format", "icns",
                    "-z", "\(res)", "\(res)",
                    tempPNGURL.path,
                    "--out", outputICNSURL.path
                ]
            )
            if !convertLog.isEmpty {
                sipsLogs.append(convertLog)
            }

            let previewLog = try runTool(
                executablePath: "/usr/bin/sips",
                arguments: ["-i", outputICNSURL.path]
            )
            if !previewLog.isEmpty {
                sipsLogs.append(previewLog)
            }

            generatedURLs.append(outputICNSURL)
        }

        let finalURL = generatedURLs.count == 1 ? generatedURLs[0] : destinationURL
        return ExportResult(
            outputURL: finalURL,
            generatedURLs: generatedURLs.isEmpty ? [destinationURL] : generatedURLs,
            sipsLog: sipsLogs.joined(separator: "\n"),
            iconutilLog: ""
        )
    }

    private static func renderIconPNGData(from sourceCGImage: CGImage, size: Int, config: ExportConfiguration) -> Data? {
        guard size > 0,
              let bitmapRep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: size,
                pixelsHigh: size,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
              ),
              let graphicsContext = NSGraphicsContext(bitmapImageRep: bitmapRep) else {
            return nil
        }

        let cgContext = graphicsContext.cgContext
        cgContext.interpolationQuality = .high
        cgContext.clear(CGRect(x: 0, y: 0, width: size, height: size))

        let scaledSize = config.enablePadding
            ? GlobalVariables.applePaddedArtworkSize(for: size)
            : size

        let xOffset = CGFloat(size - scaledSize) / 2.0
        let yOffset = CGFloat(size - scaledSize) / 2.0
        let targetRect = CGRect(x: xOffset, y: yOffset, width: CGFloat(scaledSize), height: CGFloat(scaledSize))
        let radius = config.enableRoundedCorners ? 0.225 * CGFloat(scaledSize) : 0
        let roundedPath = CGPath(roundedRect: targetRect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        let fullCanvasRect = CGRect(x: 0, y: 0, width: size, height: size)

        let clampedScale = max(CGFloat(GlobalVariables.minImageScale), min(CGFloat(GlobalVariables.maxImageScale), config.imageScale))
        let imgW = CGFloat(sourceCGImage.width)
        let imgH = CGFloat(sourceCGImage.height)
        let baseFillScale = (imgW > 0 && imgH > 0)
            ? max(targetRect.width / imgW, targetRect.height / imgH)
            : 1.0
        let drawW = (imgW > 0 && imgH > 0) ? imgW * baseFillScale * clampedScale : targetRect.width * clampedScale
        let drawH = (imgW > 0 && imgH > 0) ? imgH * baseFillScale * clampedScale : targetRect.height * clampedScale
        let drawRect = CGRect(
            x: targetRect.midX - drawW / 2.0,
            y: targetRect.midY - drawH / 2.0,
            width: drawW,
            height: drawH
        )
        let imageCoversTarget = drawRect.minX <= targetRect.minX + 0.001
            && drawRect.maxX >= targetRect.maxX - 0.001
            && drawRect.minY <= targetRect.minY + 0.001
            && drawRect.maxY >= targetRect.maxY - 0.001

        cgContext.saveGState()
        if config.enableIconShadow {
            let shadowBlur = floor(Double(scaledSize) * 0.034)
            let shadowOffset = CGSize(width: 0, height: -max(1.0, Double(scaledSize) * 0.004))
            cgContext.setShadow(
                offset: shadowOffset,
                blur: CGFloat(shadowBlur),
                color: NSColor.black.withAlphaComponent(0.3).cgColor
            )
        }

        cgContext.beginTransparencyLayer(in: fullCanvasRect, auxiliaryInfo: nil)
        cgContext.saveGState()
        cgContext.addPath(roundedPath)
        cgContext.clip()

        if config.bgAlpha > 0 && (config.sourceHasTransparency || !imageCoversTarget) {
            let bgColor = NSColor(
                srgbRed: config.bgRed,
                green: config.bgGreen,
                blue: config.bgBlue,
                alpha: config.bgAlpha
            )
            cgContext.setFillColor(bgColor.cgColor)
            cgContext.fill(targetRect)
        }

        cgContext.draw(sourceCGImage, in: drawRect)
        cgContext.restoreGState()
        cgContext.endTransparencyLayer()
        cgContext.restoreGState()

        return bitmapRep.representation(using: .png, properties: [:])
    }

    private static func extractCGImage(from image: NSImage) -> CGImage? {
        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return cgImage
        }
        guard let tiffData = image.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData) else {
            return nil
        }
        return bitmapRep.cgImage
    }

    private static func runTool(executablePath: String, arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()
        process.waitUntilExit()

        let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
        let outText = String(data: outData, encoding: .utf8) ?? ""
        let errText = String(data: errData, encoding: .utf8) ?? ""

        if process.terminationStatus != 0 {
            let details = errText.isEmpty ? outText : errText
            throw IconGeneratorError.processFailed(
                tool: URL(fileURLWithPath: executablePath).lastPathComponent,
                status: process.terminationStatus,
                details: details
            )
        }

        return outText
    }
}

// MARK: - Software Update Sheet

struct UpdateSheetView: View {
    @EnvironmentObject var updateManager: UpdateManager
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch updateManager.state {
            case .checking:
                HStack(spacing: 14) {
                    appIconView
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Checking for Updates…")
                            .font(.headline)
                        Text("Contacting GitHub Releases for alptugan/icns-creator")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    ProgressView()
                        .controlSize(.small)
                }

                HStack {
                    Spacer()
                    Button("Cancel") {
                        isPresented = false
                    }
                    .keyboardShortcut(.cancelAction)
                }

            case .available(let release):
                HStack(alignment: .top, spacing: 14) {
                    appIconView
                    VStack(alignment: .leading, spacing: 4) {
                        Text("A New Version is Available")
                            .font(.headline)

                        Text("icns creator \(release.version) is available — you have \(updateManager.currentVersion).")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if let meta = releaseMetadataLine(for: release) {
                            Text(meta)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 1)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("RELEASE NOTES")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    ScrollView {
                        releaseNotesText(for: release)
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .padding(12)
                    }
                    .frame(maxHeight: 150)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5)
                    )
                }

                Toggle("Automatically check for updates", isOn: $updateManager.automaticallyChecksForUpdates)
                    .toggleStyle(.checkbox)
                    .controlSize(.small)

                HStack(spacing: 8) {
                    Button("Skip This Version") {
                        updateManager.skipVersion(release.version)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)

                    Spacer()

                    Button("Release Notes") {
                        updateManager.openReleasePage(for: release)
                    }
                    .adaptiveGlassButton()

                    Button("Later") {
                        isPresented = false
                    }
                    .keyboardShortcut(.cancelAction)

                    Button("Download Update") {
                        updateManager.openDownload(for: release)
                    }
                    .adaptiveGlassProminentButton()
                    .keyboardShortcut(.defaultAction)
                }

            case .upToDate(let current):
                HStack(spacing: 14) {
                    ZStack(alignment: .bottomTrailing) {
                        appIconView
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(.green)
                            .background(Circle().fill(Color(nsColor: .windowBackgroundColor)).padding(2))
                            .offset(x: 3, y: 3)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("You’re Up to Date!")
                            .font(.headline)
                        Text("icns creator \(current) is the latest version available.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Toggle("Automatically check for updates", isOn: $updateManager.automaticallyChecksForUpdates)
                    .toggleStyle(.checkbox)
                    .controlSize(.small)

                HStack {
                    Spacer()
                    Button("OK") {
                        isPresented = false
                    }
                    .adaptiveGlassProminentButton()
                    .keyboardShortcut(.defaultAction)
                }

            case .error(let message):
                HStack(alignment: .top, spacing: 14) {
                    ZStack(alignment: .bottomTrailing) {
                        appIconView
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(.orange)
                            .background(Circle().fill(Color(nsColor: .windowBackgroundColor)).padding(2))
                            .offset(x: 3, y: 3)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Unable to Check for Updates")
                            .font(.headline)
                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    Button("Open GitHub Releases") {
                        updateManager.openReleasesFallbackPage()
                    }
                    .adaptiveGlassButton()

                    Spacer()

                    Button("Close") {
                        isPresented = false
                    }
                    .keyboardShortcut(.cancelAction)

                    Button("Try Again") {
                        updateManager.checkForUpdatesManually()
                    }
                    .adaptiveGlassProminentButton()
                    .keyboardShortcut(.defaultAction)
                }

            case .idle:
                HStack(spacing: 14) {
                    appIconView
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Software Update")
                            .font(.headline)
                        Text("Current version: \(updateManager.currentVersion)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Check Now") {
                        updateManager.checkForUpdatesManually()
                    }
                    .adaptiveGlassProminentButton()
                }
            }
        }
        .padding(20)
        .frame(width: 440)
        .adaptiveFocusEffectDisabled()
    }

    @ViewBuilder
    private var appIconView: some View {
        if let icon = NSApp.applicationIconImage {
            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 52, height: 52)
        } else {
            Image(systemName: "app.dashed")
                .font(.system(size: 40))
                .frame(width: 52, height: 52)
        }
    }

    private func releaseMetadataLine(for release: AppReleaseInfo) -> String? {
        var parts: [String] = []
        if let date = release.publishedDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            parts.append("Released \(formatter.string(from: date))")
        }
        if let size = release.formattedFileSize {
            parts.append(size)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func releaseNotesText(for release: AppReleaseInfo) -> Text {
        let raw = release.releaseNotes.isEmpty ? "No release notes provided." : release.releaseNotes
        if let attributed = try? AttributedString(
            markdown: raw,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(raw)
    }
}

// MARK: - About Window View

private struct WindowTitlebarSeparatorConfigurator: NSViewRepresentable {
    final class TitlebarSeparatorHookView: NSView {
        private var hasClearedInitialFocus = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            configureTitlebar(for: window)
            if !hasClearedInitialFocus, let window {
                hasClearedInitialFocus = true
                window.initialFirstResponder = nil
                DispatchQueue.main.async {
                    window.makeFirstResponder(nil)
                }
            }
        }

        func configureTitlebar(for window: NSWindow?) {
            guard let window else { return }
            if window.styleMask.contains(.fullSizeContentView) {
                let currentFrame = window.frame
                window.styleMask.remove(.fullSizeContentView)
                window.setFrame(currentFrame, display: true)
            }
            window.titlebarAppearsTransparent = false
            window.titlebarSeparatorStyle = .line
        }
    }

    func makeNSView(context: Context) -> TitlebarSeparatorHookView {
        TitlebarSeparatorHookView()
    }

    func updateNSView(_ nsView: TitlebarSeparatorHookView, context: Context) {
        nsView.configureTitlebar(for: nsView.window)
    }
}

private struct WindowBackdropMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct AboutView: View {
    @EnvironmentObject var updateManager: UpdateManager
    @State private var copiedInfo = false
    @State private var showLicenseSheet = false
    @State private var copyResetTask: Task<Void, Never>?

    private var dateRowLabel: String {
        updateManager.currentVersionReleaseDate != nil ? "Released" : "Build Date"
    }

    private var dateRowValue: String {
        if let releaseDate = updateManager.currentVersionReleaseDate {
            return AppMetadata.formattedDate(releaseDate)
        }
        if let buildDate = AppMetadata.buildDate {
            return AppMetadata.formattedDate(buildDate)
        }
        return "Available offline"
    }

    var body: some View {
        VStack(spacing: 18) {
            headerSection
            metadataCard
            actionButtons
            linkChipsRow
            footerSection
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .padding(.bottom, 20)
        .frame(width: 380)
        .background(WindowBackdropMaterial().ignoresSafeArea())
        .adaptiveFocusEffectDisabled()
        .sheet(isPresented: $showLicenseSheet) {
            LicenseSheetView(
                isPresented: $showLicenseSheet,
                referenceDate: updateManager.currentVersionReleaseDate
            )
        }
        .onChange(of: showLicenseSheet) { isOpen in
            if !isOpen {
                AboutWindowController.shared.clearFocus()
            }
        }
        .onDisappear {
            copyResetTask?.cancel()
            copyResetTask = nil
        }
    }

    private var headerSection: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accentColor.opacity(0.24), Color.clear],
                            center: .center,
                            startRadius: 8,
                            endRadius: 56
                        )
                    )
                    .frame(width: 112, height: 112)

                if let icon = NSApp.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 88, height: 88)
                        .shadow(color: .black.opacity(0.22), radius: 10, x: 0, y: 5)
                } else {
                    Image(systemName: "app.dashed")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)
                        .frame(width: 88, height: 88)
                }
            }
            .padding(.bottom, 2)

            VStack(spacing: 3) {
                Text(AppMetadata.appName)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.primary)

                Text("macOS Icon & Iconset Creator")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Button {
                copyDiagnostics()
            } label: {
                HStack(spacing: 6) {
                    Text("Version \(AppMetadata.versionDisplay)")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(.primary)

                    Image(systemName: copiedInfo ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(copiedInfo ? .green : .secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .adaptiveInteractiveGlassCapsule()
            }
            .buttonStyle(.plain)
            .help("Copy version and environment details")
        }
    }

    private var metadataCard: some View {
        VStack(spacing: 9) {
            AboutInfoRow(label: dateRowLabel) {
                Text(dateRowValue)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.primary)
            }

            Divider().opacity(0.5)

            AboutInfoRow(label: "Architecture") {
                Text(AppMetadata.architecture)
                    .font(.callout)
                    .foregroundStyle(.primary)
            }

            Divider().opacity(0.5)

            AboutInfoRow(label: "System") {
                Text(AppMetadata.macOSVersionString)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.primary)
            }

            Divider().opacity(0.5)

            AboutInfoRow(label: "Updates") {
                updateStatusValue
            }

            Divider().opacity(0.5)

            AboutInfoRow(label: "License") {
                Button {
                    showLicenseSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Text("MIT License")
                            .font(.callout)
                            .foregroundStyle(.primary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
        )
    }

    @ViewBuilder
    private var updateStatusValue: some View {
        if let update = updateManager.availableUpdate {
            Button {
                triggerUpdateAction()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.caption)
                    Text("v\(update.version) Available")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.accentColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.accentColor.opacity(0.14)))
            }
            .buttonStyle(.plain)
        } else {
            switch updateManager.state {
            case .checking:
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.mini)
                    Text("Checking…")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            case .upToDate:
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                    Text("Up to Date")
                        .font(.callout)
                        .foregroundStyle(.primary)
                }
            default:
                if let lastCheck = updateManager.lastCheckDate {
                    Text("Checked \(AppMetadata.relativeDate(lastCheck))")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    Text("GitHub Releases")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var actionButtons: some View {
        AdaptiveGlassContainer(spacing: 10) {
            if let update = updateManager.availableUpdate {
                Button {
                    triggerUpdateAction()
                } label: {
                    Label("Update to v\(update.version)", systemImage: "arrow.down.circle")
                        .frame(maxWidth: .infinity)
                }
                .adaptiveGlassProminentButton()
                .controlSize(.regular)
            } else {
                Button {
                    triggerUpdateAction()
                } label: {
                    Label("Check for Updates…", systemImage: "arrow.triangle.2.circlepath")
                        .frame(maxWidth: .infinity)
                }
                .adaptiveGlassButton()
                .controlSize(.regular)
            }

            Button {
                copyDiagnostics()
            } label: {
                Label(copiedInfo ? "Copied" : "Copy Info", systemImage: copiedInfo ? "checkmark" : "doc.on.doc")
                    .frame(minWidth: 98)
            }
            .adaptiveGlassButton()
            .controlSize(.regular)
        }
        .frame(maxWidth: .infinity)
    }

    private var linkChipsRow: some View {
        HStack(spacing: 8) {
            AboutLinkChip(title: "GitHub", systemImage: "chevron.left.forwardslash.chevron.right", url: AppMetadata.repositoryURL)
            AboutLinkChip(title: "Releases", systemImage: "shippingbox", url: AppMetadata.releasesURL)
            AboutLinkChip(title: "Issues", systemImage: "ladybug", url: AppMetadata.issuesURL)
        }
    }

    private var footerSection: some View {
        Text("\(AppMetadata.copyrightLine(referenceDate: updateManager.currentVersionReleaseDate)) · Open-Source Software")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .padding(.top, 2)
    }

    private func triggerUpdateAction() {
        if let mainWindow = NSApp.windows.first(where: { $0.canBecomeMain && !($0 is AboutPanel) && !($0 is PreferencesPanel) }) {
            mainWindow.makeKeyAndOrderFront(nil)
        }
        if updateManager.availableUpdate != nil {
            updateManager.presentAvailableUpdateSheet()
        } else {
            updateManager.checkForUpdatesManually()
        }
    }

    private func copyDiagnostics() {
        let text = AppMetadata.diagnosticsSummary(releaseDate: updateManager.currentVersionReleaseDate)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        withAnimation(.easeInOut(duration: 0.18)) {
            copiedInfo = true
        }
        copyResetTask?.cancel()
        copyResetTask = Task {
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.18)) {
                copiedInfo = false
            }
        }
    }
}

private struct AboutInfoRow<Value: View>: View {
    let label: String
    @ViewBuilder let value: () -> Value

    init(label: String, @ViewBuilder value: @escaping () -> Value) {
        self.label = label
        self.value = value
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(label)
                .font(.callout)
                .foregroundStyle(.secondary)
            Spacer(minLength: 12)
            value()
        }
    }
}

private struct AboutLinkChip: View {
    let title: String
    let systemImage: String
    let url: URL
    @State private var isHovered = false

    var body: some View {
        Button {
            NSWorkspace.shared.open(url)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .medium))
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(isHovered ? .primary : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(Color.primary.opacity(isHovered ? 0.10 : 0.05))
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.primary.opacity(isHovered ? 0.14 : 0.07), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

private struct LicenseSheetView: View {
    @Binding var isPresented: Bool
    let referenceDate: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MIT License")
                        .font(.headline)
                    Text("\(AppMetadata.appName) · Open-Source Software")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            ScrollView {
                Text(AppMetadata.mitLicenseText(referenceDate: referenceDate))
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(12)
            }
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            )

            HStack {
                Button("View on GitHub") {
                    NSWorkspace.shared.open(AppMetadata.licenseURL)
                }
                .adaptiveGlassButton()

                Spacer()

                Button("Done") {
                    isPresented = false
                }
                .adaptiveGlassProminentButton()
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420, height: 340)
        .adaptiveFocusEffectDisabled()
    }
}

// MARK: - Preferences Window View

struct PreferencesView: View {
    @EnvironmentObject var g: GlobalVariables
    @EnvironmentObject var updateManager: UpdateManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PreferenceSectionCard("General") {
                PreferenceToggleRow(
                    title: "Remember User Settings",
                    subtitle: "Restore appearance, color, and export options on launch.",
                    isOn: $g.rememberUserSettings
                )

                Divider().opacity(0.5)

                PreferenceToggleRow(
                    title: "Reveal in Finder After Export",
                    subtitle: "Show generated icon files in Finder once export finishes.",
                    isOn: $g.revealInFinderAfterExport
                )

                Divider().opacity(0.5)

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Default Workspace Settings")
                            .font(.callout)
                            .foregroundStyle(.primary)

                        Text(
                            g.hasCustomSettings
                                ? "Restore appearance and export options to defaults."
                                : "All workspace settings are at their defaults."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 12)

                    Button("Reset") {
                        g.resetSettingsToDefaults()
                    }
                    .adaptiveGlassButton()
                    .controlSize(.small)
                    .disabled(!g.hasCustomSettings)
                }
            }

            PreferenceSectionCard("Locations") {
                PreferenceToggleRow(
                    title: "Remember Last Open Location",
                    subtitle: "Reopen the last folder used when opening an image.",
                    isOn: $g.rememberLastOpenLocation
                )

                PreferenceLocationRow(
                    title: "Default Open Location",
                    path: g.defaultOpenLocation,
                    isDisabled: g.rememberLastOpenLocation,
                    onChoose: { g.chooseDefaultOpenLocation() },
                    onClear: { g.clearDefaultOpenLocation() }
                )

                Divider().opacity(0.5)

                PreferenceToggleRow(
                    title: "Remember Last Save Location",
                    subtitle: "Reopen the last folder used when exporting icons.",
                    isOn: $g.rememberLastSaveLocation
                )

                PreferenceLocationRow(
                    title: "Default Save Location",
                    path: g.defaultSaveLocation,
                    isDisabled: g.rememberLastSaveLocation,
                    onChoose: { g.chooseDefaultSaveLocation() },
                    onClear: { g.clearDefaultSaveLocation() }
                )
            }

            PreferenceSectionCard("Updates") {
                PreferenceToggleRow(
                    title: "Automatically Check for Updates",
                    subtitle: "Check GitHub Releases daily for new versions.",
                    isOn: $updateManager.automaticallyChecksForUpdates
                )
            }
        }
        .padding(.top, 42)
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .frame(width: 460, alignment: .leading)
        .background(WindowBackdropMaterial().ignoresSafeArea())
        .adaptiveFocusEffectDisabled()
    }
}

private struct PreferenceSectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            )
        }
    }
}

private struct PreferenceToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout)
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PreferenceLocationRow: View {
    let title: String
    let path: String
    let isDisabled: Bool
    let onChoose: () -> Void
    let onClear: () -> Void

    private var hasCustomPath: Bool {
        !GlobalVariables.normalizedDirectoryPath(path).isEmpty
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                HStack(spacing: 5) {
                    Image(systemName: hasCustomPath ? "folder.fill" : "house.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(isDisabled ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tint))

                    Text(GlobalVariables.displayLocationPath(path))
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .help(hasCustomPath ? path : GlobalVariables.realUserHomePath)
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                if hasCustomPath && !isDisabled {
                    Button(action: onClear) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Reset to Home Folder")
                }

                Button("Choose…") {
                    onChoose()
                }
                .adaptiveGlassButton()
                .controlSize(.small)
                .disabled(isDisabled)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(isDisabled ? 0.025 : 0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
        )
        .opacity(isDisabled ? 0.5 : 1.0)
        .animation(.easeInOut(duration: 0.16), value: isDisabled)
    }
}

// MARK: - Previews

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(GlobalVariables())
            .environmentObject(UpdateManager())
            .frame(width: 740, height: 520)
    }
}
