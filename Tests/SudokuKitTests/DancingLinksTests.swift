import SudokuKit
import XCTest

final class DancingLinksTests: XCTestCase {
    /// The example from Knuth's paper "Dancing Links" (columns A–G).
    private func knuthExample() -> DancingLinks {
        var links = DancingLinks(columnCount: 7)
        links.addRow([2, 4, 5])  // C E F
        links.addRow([0, 3, 6])  // A D G
        links.addRow([1, 2, 5])  // B C F
        links.addRow([0, 3])  // A D
        links.addRow([1, 6])  // B G
        links.addRow([3, 4, 6])  // D E G
        return links
    }

    func testKnuthExampleHasExactlyOneCover() {
        var links = knuthExample()
        let solutions = links.solve()
        XCTAssertEqual(solutions.count, 1)
        XCTAssertEqual(Set(solutions[0]), [0, 3, 4])
    }

    func testStructureIsRestoredAfterSearch() {
        var links = knuthExample()
        let first = links.solve()
        let second = links.solve()
        XCTAssertEqual(first, second)
    }

    func testNoCover() {
        var links = DancingLinks(columnCount: 3)
        links.addRow([0, 1])
        links.addRow([1, 2])
        XCTAssertTrue(links.solve().isEmpty)
    }

    func testLimitStopsSearch() {
        // Columns {0, 1}: rows {0}, {1}, {0, 1} give two covers.
        var links = DancingLinks(columnCount: 2)
        links.addRow([0])
        links.addRow([1])
        links.addRow([0, 1])
        XCTAssertEqual(links.solve().count, 2)
        XCTAssertEqual(links.solve(limit: 1).count, 1)
        XCTAssertEqual(links.solve(limit: 0).count, 0)
    }

    func testCountsAll288FourByFourBoards() throws {
        let result = Solver.solve(try Grid(boxSize: 2), limit: .max)
        XCTAssertEqual(result.solutions.count, 288)
        XCTAssertEqual(Set(result.solutions).count, 288)
        XCTAssertTrue(result.solutions.allSatisfy { $0.isComplete && !$0.hasConflicts })
    }
}
