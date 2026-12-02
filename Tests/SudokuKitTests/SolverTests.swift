import SudokuKit
import XCTest

final class SolverTests: XCTestCase {
    func testSolvesKnownPuzzlesIncludingHardestOnes() {
        for known in Fixtures.known + [Fixtures.small, Fixtures.large] {
            let puzzle = Fixtures.grid(known.puzzle)
            let result = Solver.solve(puzzle)
            XCTAssertEqual(result.count, .unique, known.name)
            XCTAssertEqual(result.uniqueSolution, Fixtures.grid(known.solution), known.name)
            XCTAssertTrue(result.uniqueSolution?.isSolution(of: puzzle) ?? false, known.name)
        }
    }

    func testSolvedBoardIsItsOwnSolution() {
        let solution = Fixtures.grid(Fixtures.known[5].solution)
        XCTAssertEqual(Solver.solve(solution).uniqueSolution, solution)
    }

    func testDetectsUnsolvablePuzzleWithoutVisibleConflict() {
        let puzzle = Fixtures.grid(Fixtures.unsolvable)
        XCTAssertFalse(puzzle.hasConflicts)
        XCTAssertEqual(Solver.countSolutions(puzzle), SolutionCount.none)
    }

    func testDetectsConflictingGivens() {
        var puzzle = Fixtures.grid(Fixtures.known[0].puzzle)
        puzzle[0] = 3  // row 1 already has a 3
        XCTAssertTrue(puzzle.hasConflicts)
        XCTAssertEqual(Solver.countSolutions(puzzle), SolutionCount.none)
    }

    func testDetectsMultipleSolutions() throws {
        let ambiguous = Fixtures.grid(Fixtures.ambiguous)
        let result = Solver.solve(ambiguous)
        XCTAssertEqual(result.count, .multiple)
        XCTAssertEqual(result.solutions.count, 2)
        XCTAssertNotEqual(result.solutions[0], result.solutions[1])
        XCTAssertTrue(result.solutions.allSatisfy { $0.isSolution(of: ambiguous) })
        XCTAssertNil(result.uniqueSolution)

        XCTAssertEqual(Solver.countSolutions(try Grid(boxSize: 3)), .multiple)
        XCTAssertEqual(Solver.countSolutions(try Grid("1...........4...")), .multiple)
    }

    func testRemovingAnyClueOfMinimalPuzzleBreaksUniqueness() {
        // A 17-clue puzzle is minimal: every single clue is necessary.
        let puzzle = Fixtures.grid(Fixtures.known[1].puzzle)
        for cell in puzzle.cells.indices where puzzle[cell] != 0 {
            var reduced = puzzle
            reduced[cell] = 0
            XCTAssertEqual(Solver.countSolutions(reduced), .multiple, "clue at \(cell)")
        }
    }

    func testRandomSolutionsAreValidAndDependOnSeed() {
        for boxSize in [2, 3, 4] {
            var first = SeededGenerator(seed: 1)
            var second = SeededGenerator(seed: 2)
            let a = Solver.randomSolution(boxSize: boxSize, using: &first)
            let b = Solver.randomSolution(boxSize: boxSize, using: &second)
            XCTAssertTrue(a.isComplete && !a.hasConflicts)
            XCTAssertTrue(b.isComplete && !b.hasConflicts)
            XCTAssertNotEqual(a, b)
        }
    }
}
