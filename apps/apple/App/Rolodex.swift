import CoreGraphics

// The list, as a rolodex: the selected window always sits in the fixed highlight in
// the middle and the (cyclic) list rolls past it. Next windows are above the center,
// so swiping down pulls the next one down into the highlight.
struct Rolodex {
    let count: Int
    let selected: Int

    // An even count puts the extra one above.
    var below: Int { (count - 1) / 2 }
    var above: Int { count - 1 - below }

    static func neighbor<ID: Equatable>(of id: ID, _ step: Int, in ids: [ID]) -> ID {
        let index = ids.firstIndex(of: id) ?? 0
        return ids[((index + step) % ids.count + ids.count) % ids.count]
    }

    // Offset of each window from the center row; next windows above (positive).
    func offset(_ index: Int) -> Int {
        let distance = (index - selected + count) % count
        return distance <= above ? distance : distance - count
    }

    func height(_ offset: Int) -> CGFloat { Tuning.rowHeight * Tuning.rowScale(offset) }

    var panelHeight: CGFloat {
        (-below...above).reduce(Tuning.panelPad * 2) { $0 + height($1) } + Tuning.rowGap * CGFloat(count - 1)
    }

    var centerY: CGFloat {
        Tuning.panelPad + (-below..<0).reduce(0) { $0 + height($1) + Tuning.rowGap } + Tuning.rowHeight / 2
    }

    func y(_ offset: Int) -> CGFloat {
        var y = centerY
        if offset > 0 { for j in 1...offset { y += (height(j - 1) + height(j)) / 2 + Tuning.rowGap } }
        if offset < 0 { for j in stride(from: -1, through: offset, by: -1) { y -= (height(j + 1) + height(j)) / 2 + Tuning.rowGap } }
        return y
    }

    static func rowWidth(widestName: CGFloat) -> CGFloat {
        min(Tuning.maxRowWidth, max(Tuning.minRowWidth, (Tuning.rowPad + Tuning.iconSize + 14 + widestName + Tuning.rowPad + 8).rounded(.up)))
    }
}
