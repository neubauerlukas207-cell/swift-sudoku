import SudokuKit
import XCTest

final class GeneratorTests: XCTestCase {
    private let cases: [(boxSize: Int, difficulty: Difficulty, seed: UInt64)] = [
        (3, .easy, 1),
        (3, .easy, 2),
        (3, .medium, 3),
        (3, .medium, 4),
        (3, .hard, 5),
        (3, .expert, 6),
        (2, .easy, 7),
        (4, .easy, 8),
        (4, .medium, 9),
    ]

    func testGeneratedPuzzlesHaveUniqueSolutionAndTargetDifficulty() throws {
        for (boxSize, difficulty, seed) in cases {
            let label = "\(boxSize) \(difficulty.name) seed \(seed)"
            let generated = try Generator(boxSize: boxSize, difficulty: difficulty).generate(seed: seed)
            let puzzle = generated.puzzle

            // exactly one solution, checked independently by Algorithm X
            let result = Solver.solve(puzzle)
            XCTAssertEqual(result.count, .unique, label)
            XCTAssertEqual(result.uniqueSolution, generated.solution, label)
            XCTAssertTrue(generated.solution.isSolution(of: puzzle), label)

            XCTAssertEqual(Rater.rate(puzzle).difficulty, difficulty, label)
            XCTAssertEqual(generated.rating.difficulty, difficulty, label)
            XCTAssertGreaterThan(puzzle.emptyCount, 0, label)

            // point symmetric pattern of clues
            let count = puzzle.cells.count
            for cell in 0..<count {
                XCTAssertEqual(puzzle[cell] == 0, puzzle[count - 1 - cell] == 0, label)
            }
        }
    }

    func testExpertPuzzlesAreMinimal() throws {
        let puzzle = try Generator(difficulty: .expert).generate(seed: 11).puzzle
        // every remaining symmetric pair of clues is needed for uniqueness
        for cell in 0...40 where puzzle[cell] != 0 {
            var reduced = puzzle
            reduced[cell] = 0
            reduced[80 - cell] = 0
            XCTAssertEqual(Solver.countSolutions(reduced), .multiple, "cell \(cell)")
        }
    }

    func testSameSeedGivesSamePuzzle() throws {
        let generator = Generator(difficulty: .medium)
        let first = try generator.generate(seed: 42)
        let second = try generator.generate(seed: 42)
        let other = try generator.generate(seed: 43)
        XCTAssertEqual(first.puzzle, second.puzzle)
        XCTAssertNotEqual(first.puzzle, other.puzzle)
    }

    func testAsymmetricGeneration() throws {
        var generator = Generator(difficulty: .easy)
        generator.symmetric = false
        let generated = try generator.generate(seed: 5)
        XCTAssertEqual(Solver.countSolutions(generated.puzzle), .unique)
        XCTAssertEqual(generated.rating.difficulty, .easy)
    }

    func testUnreachableTargetThrows() {
        // 4×4 boards are too small to ever need an X-Wing
        var generator = Generator(boxSize: 2, difficulty: .hard)
        generator.maxAttempts = 20
        XCTAssertThrowsError(try generator.generate(seed: 1)) { error in
            XCTAssertEqual(error as? GeneratorError, .targetNotReached(.hard, attempts: 20))
        }
        XCTAssertThrowsError(try Generator(boxSize: 5).generate(seed: 1)) { error in
            XCTAssertEqual(error as? GeneratorError, .unsupportedBoxSize(5))
        }
    }
}
