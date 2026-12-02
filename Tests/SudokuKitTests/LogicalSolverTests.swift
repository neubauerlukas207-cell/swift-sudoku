import SudokuKit
import XCTest

final class LogicalSolverTests: XCTestCase {
    func testInitialCandidates() {
        let solver = LogicalSolver(puzzle: Fixtures.grid(Fixtures.known[0].puzzle))
        // r1c1: row has 3 2 6, column 9 7 8, box 3 9 1
        XCTAssertEqual(solver.candidateDigits(at: 0), [4, 5])
        XCTAssertEqual(solver.candidateDigits(at: 2), [])  // given
    }

    /// Every step must agree with the exact solution: placed digits are correct and the
    /// solution digit of a cell is never eliminated.
    func testStepsNeverContradictTheSolution() throws {
        var cases = (Fixtures.known + [Fixtures.small, Fixtures.large]).map { ($0.puzzle, $0.solution) }
        for (index, difficulty) in [Difficulty.medium, .hard, .expert].enumerated() {
            let generated = try Generator(difficulty: difficulty).generate(seed: UInt64(100 + index))
            cases.append((generated.puzzle.compact, generated.solution.compact))
        }

        for (puzzleText, solutionText) in cases {
            let solution = Fixtures.grid(solutionText)
            var solver = LogicalSolver(puzzle: Fixtures.grid(puzzleText))
            while let step = solver.step() {
                for placement in step.placements {
                    XCTAssertEqual(solution[placement.cell], placement.digit, "\(puzzleText): \(step)")
                }
                for elimination in step.eliminations {
                    XCTAssertNotEqual(solution[elimination.cell], elimination.digit, "\(puzzleText): \(step)")
                }
                XCTAssertFalse(step.placements.isEmpty && step.eliminations.isEmpty, "step without progress")
            }
            // the solution digit stays a candidate of every empty cell
            for cell in solution.cells.indices where solver.grid[cell] == 0 {
                XCTAssertTrue(solver.candidateDigits(at: cell).contains(solution[cell]), puzzleText)
            }
            if solver.isSolved {
                XCTAssertEqual(solver.grid, solution, puzzleText)
            }
        }
    }

    func testRatingsOfKnownPuzzles() {
        for known in Fixtures.known + [Fixtures.small, Fixtures.large] {
            let rating = Rater.rate(Fixtures.grid(known.puzzle))
            XCTAssertEqual(rating.difficulty, known.difficulty, known.name)
            XCTAssertEqual(rating.solvedLogically, known.difficulty != .expert, known.name)
            if rating.solvedLogically {
                XCTAssertEqual(rating.finalGrid, Fixtures.grid(known.solution), known.name)
            }
            let techniques = Set(rating.steps.map(\.technique))
            switch known.difficulty {
            case .easy:
                XCTAssertTrue(techniques.isSubset(of: [.nakedSingle, .hiddenSingle]), known.name)
            case .medium:
                XCTAssertFalse(techniques.isSubset(of: [.nakedSingle, .hiddenSingle]), known.name)
                XCTAssertFalse(techniques.contains(.xWing), known.name)
            case .hard:
                XCTAssertTrue(techniques.contains(.xWing), known.name)
                XCTAssertEqual(rating.hardestTechnique, .xWing, known.name)
            case .expert:
                XCTAssertFalse(rating.finalGrid.isComplete, known.name)
            }
        }
    }

    func testScoreGrowsWithDifficulty() {
        let easy = Rater.rate(Fixtures.grid(Fixtures.known[0].puzzle))
        let hard = Rater.rate(Fixtures.grid(Fixtures.known[3].puzzle))
        XCTAssertGreaterThan(hard.score, easy.score)
        XCTAssertEqual(easy.techniqueCounts.values.reduce(0, +), easy.steps.count)
    }

    // MARK: - Single techniques on hand-made positions (empty 9×9 board with pencil marks removed)

    private func emptySolver() throws -> LogicalSolver {
        LogicalSolver(puzzle: try Grid(boxSize: 3))
    }

    private func candidates(_ cells: [Int], _ digits: [Int]) -> Set<Candidate> {
        Set(cells.flatMap { cell in digits.map { Candidate(cell: cell, digit: $0) } })
    }

    func testNakedPair() throws {
        var solver = try emptySolver()
        for cell in [0, 1] {
            for digit in 3...9 {
                solver.removeCandidate(digit, at: cell)
            }
        }
        let step = try XCTUnwrap(solver.nextStep())
        XCTAssertEqual(step.technique, .nakedPair)
        // r1c1 and r1c2 hold {1, 2}, so the rest of row 1 loses 1 and 2
        XCTAssertEqual(Set(step.eliminations), candidates(Array(2...8), [1, 2]))
    }

    func testHiddenPair() throws {
        var solver = try emptySolver()
        for cell in 2...8 {
            solver.removeCandidate(1, at: cell)
            solver.removeCandidate(2, at: cell)
        }
        let step = try XCTUnwrap(solver.nextStep())
        XCTAssertEqual(step.technique, .hiddenPair)
        // 1 and 2 fit in row 1 only into r1c1 and r1c2, so those cells drop everything else
        XCTAssertEqual(Set(step.eliminations), candidates([0, 1], Array(3...9)))
    }

    func testPointing() throws {
        var solver = try emptySolver()
        for cell in [9, 10, 11, 18, 19, 20] {
            solver.removeCandidate(5, at: cell)
        }
        let step = try XCTUnwrap(solver.nextStep())
        XCTAssertEqual(step.technique, .pointing)
        // inside box 1 the 5 must be in row 1, so it leaves the rest of row 1
        XCTAssertEqual(Set(step.eliminations), candidates(Array(3...8), [5]))
    }

    func testBoxLineReduction() throws {
        var solver = try emptySolver()
        for cell in 3...8 {
            solver.removeCandidate(5, at: cell)
        }
        let step = try XCTUnwrap(solver.nextStep())
        XCTAssertEqual(step.technique, .boxLineReduction)
        // in row 1 the 5 must be in box 1, so it leaves the other rows of box 1
        XCTAssertEqual(Set(step.eliminations), candidates([9, 10, 11, 18, 19, 20], [5]))
    }

    func testXWing() throws {
        var solver = try emptySolver()
        // rows 2 and 6 allow a 7 only in columns 2 and 7
        for row in [1, 5] {
            for column in [0, 2, 3, 4, 5, 7, 8] {
                solver.removeCandidate(7, at: row * 9 + column)
            }
        }
        let step = try XCTUnwrap(solver.nextStep())
        XCTAssertEqual(step.technique, .xWing)
        let targets = [0, 2, 3, 4, 6, 7, 8].flatMap { row in [row * 9 + 1, row * 9 + 6] }
        XCTAssertEqual(Set(step.eliminations), candidates(targets, [7]))
    }

    func testStuckSolverReportsNoStep() {
        var solver = LogicalSolver(puzzle: Fixtures.grid(Fixtures.known[5].puzzle))
        XCTAssertFalse(solver.solve())
        XCTAssertNil(solver.nextStep())
        XCTAssertFalse(solver.isContradictory)
    }
}
