/// How many solutions a puzzle has (the search stops after the second one).
public enum SolutionCount: Equatable, Sendable {
    case none
    case unique
    case multiple
}

/// Result of an exact search.
public struct SolveResult: Sendable {
    /// Found solutions, at most as many as the requested limit.
    public let solutions: [Grid]
    /// Search tree nodes visited by Algorithm X.
    public let visitedNodes: Int

    public var count: SolutionCount {
        switch solutions.count {
        case 0: return .none
        case 1: return .unique
        default: return .multiple
        }
    }

    /// The solution when it is unique.
    public var uniqueSolution: Grid? {
        count == .unique ? solutions[0] : nil
    }
}

/// Exact solver that maps sudoku to an exact cover problem and runs Dancing Links.
///
/// Every candidate "digit d in cell (r, c)" is one row of the matrix and covers four columns:
/// the cell is filled, row r has d, column c has d and the box has d. A solution picks rows so
/// that every column is covered exactly once.
public enum Solver {
    /// Searches for up to `limit` solutions. The default of 2 is enough to tell unique puzzles
    /// from ambiguous ones.
    public static func solve(_ puzzle: Grid, limit: Int = 2) -> SolveResult {
        guard !puzzle.hasConflicts else {
            return SolveResult(solutions: [], visitedNodes: 0)
        }
        return search(puzzle, rows: candidateRows(for: puzzle), limit: limit)
    }

    public static func countSolutions(_ puzzle: Grid) -> SolutionCount {
        solve(puzzle, limit: 2).count
    }

    /// A random complete board: the matrix rows are added in random order, so Algorithm X
    /// tries the candidates of every column in random order.
    public static func randomSolution<G: RandomNumberGenerator>(
        boxSize: Int,
        using generator: inout G
    ) -> Grid {
        let empty = try! Grid(boxSize: boxSize)
        var rows = candidateRows(for: empty)
        rows.shuffle(using: &generator)
        guard let grid = search(empty, rows: rows, limit: 1).solutions.first else {
            preconditionFailure("an empty board always has a solution")
        }
        return grid
    }

    private struct CandidateRow {
        let cell: Int
        let digit: Int
        let columns: [Int]
    }

    private static func candidateRows(for puzzle: Grid) -> [CandidateRow] {
        let geometry = puzzle.geometry
        let side = geometry.side
        let area = geometry.cellCount
        var rows: [CandidateRow] = []
        for cell in 0..<area {
            let given = puzzle[cell]
            // Digits already used by a peer can never appear here, so their rows are skipped.
            var digits = [given]
            if given == 0 {
                digits = (1...side).filter { digit in
                    !geometry.peers[cell].contains { puzzle[$0] == digit }
                }
            }
            let row = geometry.row(of: cell)
            let column = geometry.column(of: cell)
            let box = geometry.box(of: cell)
            for digit in digits {
                let columns = [
                    cell,
                    area + row * side + digit - 1,
                    2 * area + column * side + digit - 1,
                    3 * area + box * side + digit - 1,
                ]
                rows.append(CandidateRow(cell: cell, digit: digit, columns: columns))
            }
        }
        return rows
    }

    private static func search(_ puzzle: Grid, rows: [CandidateRow], limit: Int) -> SolveResult {
        var links = DancingLinks(columnCount: 4 * puzzle.geometry.cellCount)
        for row in rows {
            links.addRow(row.columns)
        }
        let solutions = links.solve(limit: limit).map { chosen -> Grid in
            var grid = puzzle
            for id in chosen {
                grid[rows[id].cell] = rows[id].digit
            }
            return grid
        }
        return SolveResult(solutions: solutions, visitedNodes: links.visitedNodes)
    }
}
