import CoreGraphics

// Tuning. Distances are fractions of the trackpad's height.
enum Tuning {
    static let openDistance: Float = 0.035 // vertical travel that opens the list and moves one window
    static let stepDistance: Float = 0.08 // further travel per window while holding
    static let flickTime: Double = 0.2 // after opening, travel within this long is the rest of the flick, not more steps
    static let chainTime: Double = 1.0 // a switch this soon after the last one starts from that window (macOS reports the old focused window for a moment)
    static let minShow: Double = 0.4 // how long the list stays up after an fn+up/down switch made without holding fn
    static let slideDuration: Double = 0.16
    static let stepHaptic: Int32 = 3

    // Sizes. Radii are concentric: panel radius = row radius + panel padding.
    static let iconSize: CGFloat = 44
    static let fontSize: CGFloat = 18
    static let rowPad: CGFloat = 10 // around the icon, inside a row
    static let rowHeight = iconSize + rowPad * 2
    static let textX = rowPad + iconSize + 12
    static let textTrail: CGFloat = 18
    static let rowGap: CGFloat = 4
    static let panelPad: CGFloat = 10
    static let rowRadius: CGFloat = 14
    static let panelRadius = rowRadius + panelPad
    static let minRowWidth: CGFloat = 340
    static let maxRowWidth: CGFloat = 560

    // Rolodex look: rows shrink and fade with distance from the center row
    static func rowScale(_ offset: Int) -> CGFloat { max(0.6, 1 - 0.12 * CGFloat(abs(offset))) }
    static func rowAlpha(_ offset: Int) -> Float { max(0.4, 1 - 0.2 * Float(abs(offset))) }
}
