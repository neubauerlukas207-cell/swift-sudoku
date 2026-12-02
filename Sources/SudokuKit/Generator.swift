/// A generated puzzle together with its solution and rating.
public struct GeneratedPuzzle: Sendable {
    public let puzzle: Grid
    public let solution: Grid
    public let rating: Rating
    /// How many complete boards had to be tried before one reached the target difficulty.
    public let attempts: Int
}

public enum GeneratorError: Error, Equatable, CustomStringConvertible {
    case unsupportedBoxSize(Int)
    case targetNotReached(Difficulty, attempts: Int)

    public var description: String {
        switch self {
        case .unsupportedBoxSize(let size):
            return "nepodporovaná velikost bloku \(size), povolené jsou 2, 3 a 4"
        case .targetNotReached(let difficulty, let attempts):
            return "obtížnost \(difficulty) se nepodařilo vytvořit ani po \(attempts) pokusech"
        }
    }
}

/// Generates puzzles with a unique solution and a requested difficulty.
///
/// 1. Algorithm X fills an empty board with randomly ordered candidates.
/// 2. Clues are removed in random order (in point-symmetric pairs by default). A removal is
///    kept only when the puzzle still has a unique solution and is not harder than the target.
/// 3. When no further clue can be removed, the puzzle is rated; if it does not match the
///    target exactly, a new board is tried.
public struct Generator {
    public var boxSize: Int
    public var difficulty: Difficulty
    /// Remove clues in pairs `cell` / `cellCount - 1 - cell` (classic 180° symmetry).
    public var symmetric = true
    public var maxAttempts = 1000

    public init(boxSize: Int = 3, difficulty: Difficulty = .medium) {
        self.boxSize = boxSize
        self.difficulty = difficulty
    }

    public func generate(seed: UInt64) throws -> GeneratedPuzzle {
        var generator = SeededGenerator(seed: seed)
        return try generate(using: &generator)
    }

    public func generate<G: RandomNumberGenerator>(using generator: inout G) throws -> GeneratedPuzzle {
        guard Geometry.supportedBoxSizes.contains(boxSize) else {
            throw GeneratorError.unsupportedBoxSize(boxSize)
        }
        let cellCount = boxSize * boxSize * boxSize * boxSize
        for attempt in 1...max(1, maxAttempts) {
            let solution = Solver.randomSolution(boxSize: boxSize, using: &generator)
            var puzzle = solution
            var groups = removalGroups(cellCount: cellCount)
            groups.shuffle(using: &generator)
            for group in groups {
                for cell in group {
                    puzzle[cell] = 0
                }
                if !isAcceptable(puzzle) {
                    for cell in group {
                        puzzle[cell] = solution[cell]
                    }
                }
            }
            let rating = Rater.rate(puzzle)
            if rating.difficulty == difficulty {
                return GeneratedPuzzle(puzzle: puzzle, solution: solution, rating: rating, attempts: attempt)
            }
        }
        throw GeneratorError.targetNotReached(difficulty, attempts: max(1, maxAttempts))
    }

    private func removalGroups(cellCount: Int) -> [[Int]] {
        guard symmetric else {
            return (0..<cellCount).map { [$0] }
        }
        return (0..<((cellCount + 1) / 2)).map { cell in
            let mirror = cellCount - 1 - cell
            return mirror == cell ? [cell] : [cell, mirror]
        }
    }

    private func isAcceptable(_ puzzle: Grid) -> Bool {
        if difficulty == .expert {
            // Anything goes as long as the solution stays unique; only Algorithm X can tell.
            return Solver.countSolutions(puzzle) == .unique
        }
        // The logical solver only makes forced deductions. When it fills the whole board, every
        // solution must equal that board, so the puzzle is unique without running a search.
        let rating = Rater.rate(puzzle)
        return rating.solvedLogically && rating.difficulty <= difficulty
    }
}
