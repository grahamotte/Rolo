import Cocoa

final class HUD {
    let panel: NSPanel
    let content = NSView()
    let highlight = CALayer()
    var visible = false
    var current: CGWindowID? // the selected window
    var apps: [pid_t: (NSImage, String)] = [:]
    var rows: [CGWindowID: Row] = [:]
    var shownIDs: [CGWindowID] = []
    var shownSelected: CGWindowID?
    var rowWidth = Tuning.minRowWidth
    var poll: Timer?

    // Visible while fn is held or a swipe is picking, and for Tuning.minShow after an
    // fn+up/down switch made without holding fn.
    var fnHeld = false
    var picking = false // a 3-finger swipe is in progress
    var holdUntil: CFTimeInterval = 0

    static let font = NSFont.systemFont(ofSize: Tuning.fontSize, weight: .medium)
    static let selectedFont = NSFont.systemFont(ofSize: Tuning.fontSize, weight: .semibold)
    static let detailFont = NSFont.systemFont(ofSize: Tuning.fontSize, weight: .regular)

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .popUpMenu // not layer 0, so Windows.stack() ignores it
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.animationBehavior = .none
        panel.appearance = NSAppearance(named: .vibrantDark) // a dark HUD in light mode too, so text colors match it

        let background = NSVisualEffectView()
        background.material = .hudWindow
        background.state = .active
        background.blendingMode = .behindWindow
        background.maskImage = {
            let radius = Tuning.panelRadius
            let side = radius * 2 + 1
            let mask = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
                NSColor.black.setFill()
                NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
                return true
            }
            mask.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
            mask.resizingMode = .stretch
            return mask
        }()
        panel.contentView = background

        content.wantsLayer = true
        content.autoresizingMask = [.width, .height]
        content.layer!.cornerRadius = Tuning.panelRadius
        content.layer!.cornerCurve = .continuous
        content.layer!.borderWidth = 1
        content.layer!.borderColor = NSColor(white: 1, alpha: 0.12).cgColor
        background.addSubview(content)
        highlight.cornerRadius = Tuning.rowRadius
        highlight.cornerCurve = .continuous
        highlight.borderWidth = 1
        highlight.borderColor = NSColor(white: 1, alpha: 0.18).cgColor
        highlight.shadowColor = NSColor.black.cgColor
        highlight.shadowOpacity = 0.25
        highlight.shadowRadius = 6
        highlight.shadowOffset = CGSize(width: 0, height: -2)
        content.layer!.addSublayer(highlight)
    }

    // App icon pre-rendered at row size (drawing the full multi-size icon is slow) and app name
    func appInfo(_ pid: pid_t) -> (NSImage, String) {
        if let info = apps[pid] { return info }
        let app = NSRunningApplication(processIdentifier: pid)
        let source = app?.icon ?? NSImage()
        let size = Tuning.iconSize
        let pixels = Int(size * 2)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = NSSize(width: size, height: size)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current?.imageInterpolation = .high
        source.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
        NSGraphicsContext.restoreGraphicsState()
        let flat = NSImage(size: rep.size)
        flat.addRepresentation(rep)
        let info = (flat, app?.localizedName ?? "?")
        apps[pid] = info
        return info
    }

    // One row: icon and name, drawn at full size and scaled as a whole
    final class Row {
        let layer = CALayer()
        let icon = CALayer()
        let text = CATextLayer()
        var label = NSAttributedString()
        var offset: Int? // position relative to the center row, last layout

        init(icon image: NSImage, scale: CGFloat) {
            icon.contents = image
            icon.contentsGravity = .resizeAspect
            icon.frame = CGRect(x: Tuning.rowPad, y: Tuning.rowPad, width: Tuning.iconSize, height: Tuning.iconSize)
            text.truncationMode = .end
            text.alignmentMode = .left
            text.contentsScale = scale
            icon.contentsScale = scale
            layer.addSublayer(icon)
            layer.addSublayer(text)
        }

        func setWidth(_ width: CGFloat) {
            layer.bounds = CGRect(x: 0, y: 0, width: width, height: Tuning.rowHeight)
            let height = (HUD.font.ascender - HUD.font.descender + HUD.font.leading).rounded(.up)
            text.frame = CGRect(x: Tuning.textX, y: ((Tuning.rowHeight - height) / 2).rounded(), width: width - Tuning.textX - Tuning.textTrail, height: height)
        }

        func setText(_ string: NSAttributedString) {
            if string != label { label = string; text.string = string }
        }
    }

    // App name, then the window's title or number in a quieter color
    static func label(_ name: Win.Name, selected: Bool, colors: (app: NSColor, detail: NSColor)) -> NSAttributedString {
        let out = NSMutableAttributedString(string: name.app, attributes: [.font: selected ? selectedFont : font, .foregroundColor: colors.app])
        if let detail = name.detail {
            out.append(NSAttributedString(string: "  \(detail)", attributes: [.font: detailFont, .foregroundColor: colors.detail]))
        }
        return out
    }

    func color(_ color: NSColor) -> CGColor {
        var cgColor = color.cgColor
        panel.effectiveAppearance.performAsCurrentDrawingAppearance { cgColor = color.cgColor }
        return cgColor
    }

    func render(front: Bool = true, animated: Bool = true) {
        let all = Windows.stack()
        guard !all.isEmpty else { panel.orderOut(nil); return }
        let byID = all.sorted { $0.id < $1.id }
        let ids = byID.map(\.id)

        // Selected = the window picked so far (swipe) or switched to (fn+up/down), else the
        // frontmost app's top window
        let frontPid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let selected = current.flatMap { id in ids.contains(id) ? id : nil }
            ?? all.first { $0.pid == frontPid }?.id ?? all[0].id
        let wasShown = front && panel.isVisible
        if wasShown && ids == shownIDs && selected == shownSelected { return } // nothing changed (polled while visible)

        let names = Win.names(byID) { appInfo($0).1 }
        let setChanged = ids != shownIDs
        if setChanged {
            let scale = NSScreen.main?.backingScaleFactor ?? 2
            for (id, row) in rows where !ids.contains(id) { row.layer.removeFromSuperlayer(); rows[id] = nil }
            for window in byID where rows[window.id] == nil {
                let row = Row(icon: appInfo(window.pid).0, scale: scale)
                rows[window.id] = row
                content.layer!.addSublayer(row.layer)
            }
            let widest = names.values.map { HUD.label($0, selected: true, colors: (.white, .white)).size().width }.max() ?? 0
            rowWidth = Rolodex.rowWidth(widestName: widest)
            shownIDs = ids
        }

        let rolodex = Rolodex(count: ids.count, selected: ids.firstIndex(of: selected)!)
        let panelWidth = rowWidth + Tuning.panelPad * 2
        let panelHeight = rolodex.panelHeight

        let label = NSColor(cgColor: color(.labelColor)) ?? .white, secondary = NSColor(cgColor: color(.secondaryLabelColor)) ?? .gray
        let selectedColors = (app: NSColor.white, detail: NSColor(white: 1, alpha: 0.75))
        CATransaction.begin()
        CATransaction.setAnimationDuration(Tuning.slideDuration)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
        CATransaction.setDisableActions(!(animated && wasShown) || setChanged)
        highlight.backgroundColor = color(.controlAccentColor)
        highlight.frame = CGRect(x: Tuning.panelPad, y: rolodex.centerY - Tuning.rowHeight / 2, width: rowWidth, height: Tuning.rowHeight)
        for (index, window) in byID.enumerated() {
            let row = rows[window.id]!
            let offset = rolodex.offset(index)
            // A row wrapping around from one end to the other jumps there instead of sliding across
            let wraps = row.offset.map { abs($0 - offset) > 1 } ?? true
            if wraps { CATransaction.begin(); CATransaction.setDisableActions(true) }
            if setChanged { row.setWidth(rowWidth) }
            row.setText(HUD.label(names[window.id]!, selected: offset == 0, colors: offset == 0 ? selectedColors : (label, secondary)))
            row.layer.position = CGPoint(x: panelWidth / 2, y: rolodex.y(offset))
            row.layer.transform = CATransform3DMakeScale(Tuning.rowScale(offset), Tuning.rowScale(offset), 1)
            row.layer.opacity = Tuning.rowAlpha(offset)
            if wraps { CATransaction.commit() }
            row.offset = offset
        }
        CATransaction.commit()
        shownSelected = selected

        // Size and place the panel when it opens or the window set changes; center it on
        // the screen the selected window is on (CG window frames are top-left origin)
        if !wasShown || setChanged {
            let frame = all.first { $0.id == selected }!.frame
            let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
            let point = NSPoint(x: frame.midX, y: primaryHeight - frame.midY)
            let screen = (NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main ?? NSScreen.screens[0]).frame
            panel.setFrame(NSRect(x: (screen.midX - panelWidth / 2).rounded(), y: (screen.midY - panelHeight / 2).rounded(),
                                  width: panelWidth, height: panelHeight), display: front)
            panel.invalidateShadow()
        }
        if front && !panel.isVisible {
            // .canJoinAllSpaces doesn't stick for this panel (it ends up pinned to whichever
            // desktop it was first shown on), so move it to the current desktop each time.
            let windowNumber = panel.windowNumber
            if windowNumber > 0 {
                let space = SLSGetActiveSpace(Windows.connection)
                if !(SLSCopySpacesForWindows(Windows.connection, 7, [windowNumber] as CFArray) as? [Int] ?? []).contains(space) {
                    SLSMoveWindowsToManagedSpace(Windows.connection, [windowNumber] as CFArray, space)
                }
            }
            panel.orderFrontRegardless()
        }
    }

    // The list's layers drawn into a PNG, over a plain dark background (no blur)
    func snapshot(_ path: String) {
        let bounds = content.bounds, scale: CGFloat = 2
        guard let context = CGContext(data: nil, width: Int(bounds.width * scale), height: Int(bounds.height * scale), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return }
        context.scaleBy(x: scale, y: scale)
        context.setFillColor(NSColor(white: 0.16, alpha: 1).cgColor)
        context.addPath(CGPath(roundedRect: bounds, cornerWidth: Tuning.panelRadius, cornerHeight: Tuning.panelRadius, transform: nil))
        context.fillPath()
        content.layer!.render(in: context)
        guard let image = context.makeImage() else { return }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    // While shown, re-check every 100ms: catches desktop switches (the window list lags
    // the animation), focus changes, and the end of a minimum-show period.
    // render() returns early when nothing changed.
    func present() {
        if !visible {
            visible = true; shownSelected = nil
            poll = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                guard let self else { return }
                // Safety net: a fn release event can occasionally go missing; check the real key state
                if self.fnHeld && !CGEventSource.flagsState(.hidSystemState).contains(.maskSecondaryFn) {
                    log("fn not held -> safety release"); self.fnHeld = false
                }
                if !self.maybeHide() { self.render() }
            }
        }
        render()
    }

    @discardableResult func maybeHide() -> Bool {
        guard visible, !fnHeld, !picking, CACurrentMediaTime() >= holdUntil else { return false }
        visible = false; current = nil; poll?.invalidate(); poll = nil; panel.orderOut(nil)
        return true
    }
}
