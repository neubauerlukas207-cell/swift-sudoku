/// Difficulty of a puzzle judged by the techniques a person needs to solve it.
public struct Rating: Sendable {
    public let difficulty: Difficulty
    /// Sum of technique weights over all steps; orders puzzles within one difficulty.
    public let score: Int
    public let steps: [Step]
    /// True when the implemented techniques solve the whole puzzle.
    public let solvedLogically: Bool
    /// Board after the last logical step (complete when `solvedLogically`).
    public let finalGrid: Grid

    /// The hardest technique that was needed, if any step was made.
    public var hardestTechnique: Technique? {
        steps.map(\.technique).max { $0.weight < $1.weight }
    }

    /// How many times each technique was used.
    public var techniqueCounts: [Technique: Int] {
        steps.reduce(into: [:]) { counts, step in counts[step.technique, default: 0] += 1 }
    }
}

public enum Rater {
    /// Solves the puzzle logically, always with the simplest technique that makes progress.
    /// The difficulty is the level of the hardest technique used, or `expert` when the
    /// techniques get stuck.
    public static func rate(_ puzzle: Grid) -> Rating {
        var solver = LogicalSolver(puzzle: puzzle)
        let solved = solver.solve()
        let hardest = solver.steps.map(\.technique.difficulty).max() ?? .easy
        return Rating(
            difficulty: solved ? hardest : .expert,
            score: solver.steps.reduce(0) { $0 + $1.technique.weight },
            steps: solver.steps,
            solvedLogically: solved,
            finalGrid: solver.grid
        )
    }
}
