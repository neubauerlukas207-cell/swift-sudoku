import SudokuKit
import XCTest

final class GridTests: XCTestCase {
    func testParsesDotsZerosAndSize() throws {
        let grid = try Grid("003020600900305001001806400008102900700000008006708200002609500800203009005010300")
        XCTAssertEqual(grid.boxSize, 3)
        XCTAssertEqual(grid.side, 9)
        XCTAssertEqual(grid[0, 2], 3)
        XCTAssertEqual(grid[8, 6], 3)
        XCTAssertEqual(grid.givenCount, 32)
        XCTAssertEqual(grid.emptyCount, 49)
        XCTAssertEqual(try Grid("1...........4...").boxSize, 2)
        XCTAssertEqual(Fixtures.grid(Fixtures.large.puzzle).boxSize, 4)
    }

    func testLettersForLargeBoards() throws {
        let grid = Fixtures.grid(Fixtures.large.solution)
        XCTAssertEqual(grid[0, 1], 16)  // "G"
        XCTAssertEqual(grid[0, 10], 10)  // "A"
        // lower case is accepted as well
        XCTAssertEqual(try Grid(Fixtures.large.solution.lowercased()), grid)
    }

    func testPrettyOutputParsesBack() throws {
        for text in [Fixtures.known[0].puzzle, Fixtures.small.puzzle, Fixtures.large.puzzle] {
            let grid = try Grid(text)
            XCTAssertEqual(try Grid(grid.description), grid)
            XCTAssertEqual(try Grid(grid.compact), grid)
        }
        let lines = Fixtures.grid(Fixtures.known[0].solution).description.split(separator: "\n")
        XCTAssertEqual(lines.count, 11)
        XCTAssertEqual(lines[0], "4 8 3 | 9 2 1 | 6 5 7")
        XCTAssertEqual(lines[3], "------+-------+------")
    }

    func testRejectsInvalidInput() {
        XCTAssertThrowsError(try Grid("123")) { error in
            XCTAssertEqual(error as? GridError, .unsupportedCellCount(3))
        }
        XCTAssertThrowsError(try Grid(String(repeating: ".", count: 80) + "x")) { error in
            XCTAssertEqual(error as? GridError, .invalidCharacter("x"))
        }
        // "A" means 10, which does not exist on a 9×9 board
        XCTAssertThrowsError(try Grid("A" + String(repeating: ".", count: 80))) { error in
            XCTAssertEqual(error as? GridError, .valueOutOfRange(cell: 0, value: 10))
        }
        XCTAssertThrowsError(try Grid(boxSize: 5)) { error in
            XCTAssertEqual(error as? GridError, .unsupportedBoxSize(5))
        }
    }

    func testConflictsAndSolutionCheck() throws {
        let puzzle = Fixtures.grid(Fixtures.known[0].puzzle)
        let solution = Fixtures.grid(Fixtures.known[0].solution)
        XCTAssertFalse(puzzle.hasConflicts)
        XCTAssertTrue(solution.isSolution(of: puzzle))
        XCTAssertFalse(puzzle.isSolution(of: puzzle))  // not complete

        var broken = solution
        broken[0] = solution[1]  // the same digit twice in row 1
        XCTAssertTrue(Set(broken.conflictingCells).isSuperset(of: [0, 1]))
        XCTAssertFalse(broken.isSolution(of: puzzle))

        // a valid board that ignores a given is not a solution of that puzzle
        var otherPuzzle = puzzle
        otherPuzzle[0] = solution[1]
        XCTAssertFalse(solution.isSolution(of: otherPuzzle))
    }

    func testGeometry() {
        let geometry = Geometry.of(boxSize: 3)
        XCTAssertEqual(geometry.units.count, 27)
        XCTAssertTrue(geometry.peers.allSatisfy { $0.count == 20 })
        XCTAssertEqual(geometry.boxes[4], [30, 31, 32, 39, 40, 41, 48, 49, 50])
        XCTAssertEqual(geometry.box(of: 80), 8)
        XCTAssertTrue(Geometry.of(boxSize: 4).peers.allSatisfy { $0.count == 39 })
        XCTAssertTrue(Geometry.of(boxSize: 2).peers.allSatisfy { $0.count == 7 })
    }
}
