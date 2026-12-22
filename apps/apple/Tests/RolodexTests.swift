import XCTest
@testable import RoloCore

final class RolodexTests: XCTestCase {
    func testNeighborWrapsBothWays() {
        let ids: [UInt32] = [10, 20, 30]

        XCTAssertEqual(Rolodex.neighbor(of: 10, 1, in: ids), 20)
        XCTAssertEqual(Rolodex.neighbor(of: 30, 1, in: ids), 10)
        XCTAssertEqual(Rolodex.neighbor(of: 10, -1, in: ids), 30)
        XCTAssertEqual(Rolodex.neighbor(of: 20, -4, in: ids), 10)
    }

    func testNeighborOfAMissingWindowStartsFromTheFirst() {
        XCTAssertEqual(Rolodex.neighbor(of: 99, 1, in: [10, 20, 30] as [UInt32]), 20)
    }

    func testOffsetsPutTheExtraWindowAbove() {
        let rolodex = Rolodex(count: 4, selected: 1)

        XCTAssertEqual(rolodex.below, 1)
        XCTAssertEqual(rolodex.above, 2)
        XCTAssertEqual((0..<4).map(rolodex.offset), [-1, 0, 1, 2])
    }

    func testOffsetsWrapAroundTheSelection() {
        let rolodex = Rolodex(count: 5, selected: 4)

        XCTAssertEqual((0..<5).map(rolodex.offset), [1, 2, -2, -1, 0])
    }

    func testSingleWindowSitsInTheHighlight() {
        let rolodex = Rolodex(count: 1, selected: 0)

        XCTAssertEqual(rolodex.offset(0), 0)
        XCTAssertEqual(rolodex.panelHeight, Tuning.rowHeight + Tuning.panelPad * 2)
        XCTAssertEqual(rolodex.centerY, Tuning.panelPad + Tuning.rowHeight / 2)
        XCTAssertEqual(rolodex.y(0), rolodex.centerY)
    }

    func testRowsShrinkAwayFromTheCenterAndStack() {
        let rolodex = Rolodex(count: 3, selected: 1)
        let small = Tuning.rowHeight * Tuning.rowScale(1)

        XCTAssertEqual(rolodex.panelHeight, Tuning.panelPad * 2 + Tuning.rowHeight + small * 2 + Tuning.rowGap * 2, accuracy: 0.001)
        XCTAssertEqual(rolodex.centerY, Tuning.panelPad + small + Tuning.rowGap + Tuning.rowHeight / 2, accuracy: 0.001)
        XCTAssertEqual(rolodex.y(1) - rolodex.centerY, (Tuning.rowHeight + small) / 2 + Tuning.rowGap, accuracy: 0.001)
        XCTAssertEqual(rolodex.centerY - rolodex.y(-1), (Tuning.rowHeight + small) / 2 + Tuning.rowGap, accuracy: 0.001)
    }

    func testScaleAndFadeBottomOut() {
        XCTAssertEqual(Tuning.rowScale(0), 1)
        XCTAssertEqual(Tuning.rowScale(-1), 0.88, accuracy: 0.0001)
        XCTAssertEqual(Tuning.rowScale(10), 0.6)
        XCTAssertEqual(Tuning.rowAlpha(0), 1)
        XCTAssertEqual(Tuning.rowAlpha(2), 0.6, accuracy: 0.0001)
        XCTAssertEqual(Tuning.rowAlpha(-9), 0.4)
    }

    func testRowWidthFitsTheWidestNameWithinBounds() {
        XCTAssertEqual(Rolodex.rowWidth(widestName: 0), Tuning.minRowWidth)
        XCTAssertEqual(Rolodex.rowWidth(widestName: 300.2), 391)
        XCTAssertEqual(Rolodex.rowWidth(widestName: 2000), Tuning.maxRowWidth)
    }
}
