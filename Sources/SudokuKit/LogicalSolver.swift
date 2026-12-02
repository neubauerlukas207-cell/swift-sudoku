/// Solves a puzzle step by step the way a person would, using pencil marks (candidates).
///
/// Every step is found by the simplest technique that makes progress. All techniques are
/// sound: they only place digits that are forced and only remove candidates that cannot be
/// part of any solution, so the solver never contradicts the exact solution.
public struct LogicalSolver {
    public let geometry: Geometry
    public private(set) var grid: Grid
    /// Candidate bit masks; bit `d` is set when digit `d` is still possible. Filled cells hold 0.
    public private(set) var candidates: [UInt32]
    public private(set) var steps: [Step] = []

    public init(puzzle: Grid) {
        geometry = puzzle.geometry
        grid = puzzle
        let all = (UInt32(1) << UInt32(puzzle.side + 1)) - 2
        candidates = Array(repeating: 0, count: geometry.cellCount)
        for cell in 0..<geometry.cellCount where puzzle[cell] == 0 {
            var mask = all
            for peer in geometry.peers[cell] where puzzle[peer] != 0 {
                mask &= ~LogicalSolver.bit(puzzle[peer])
            }
            candidates[cell] = mask
        }
    }

    public var isSolved: Bool { grid.isComplete }

    /// True when some empty cell has no candidate left (the puzzle has no solution).
    public var isContradictory: Bool {
        (0..<geometry.cellCount).contains { grid[$0] == 0 && candidates[$0] == 0 }
    }

    /// Candidates of a cell as sorted digits.
    public func candidateDigits(at cell: Int) -> [Int] {
        LogicalSolver.digits(in: candidates[cell])
    }

    /// Removes a pencil mark by hand, e.g. to set up a position for a single technique.
    public mutating func removeCandidate(_ digit: Int, at cell: Int) {
        candidates[cell] &= ~LogicalSolver.bit(digit)
    }

    /// Finds the next step without applying it.
    public func nextStep() -> Step? {
        guard !isSolved, !isContradictory else {
            return nil
        }
        for technique in Technique.allCases {
            if let step = find(technique) {
                return step
            }
        }
        return nil
    }

    /// Finds and applies the next step. Returns `nil` when solved or stuck.
    @discardableResult
    public mutating func step() -> Step? {
        guard let step = nextStep() else {
            return nil
        }
        apply(step)
        return step
    }

    /// Applies steps until the puzzle is solved or no technique helps. Returns `isSolved`.
    @discardableResult
    public mutating func solve() -> Bool {
        while step() != nil {}
        return isSolved
    }

    public mutating func apply(_ step: Step) {
        for placement in step.placements {
            place(placement.digit, at: placement.cell)
        }
        for elimination in step.eliminations {
            removeCandidate(elimination.digit, at: elimination.cell)
        }
        steps.append(step)
    }

    private mutating func place(_ digit: Int, at cell: Int) {
        grid[cell] = digit
        candidates[cell] = 0
        for peer in geometry.peers[cell] {
            candidates[peer] &= ~LogicalSolver.bit(digit)
        }
    }

    // MARK: - Techniques

    public func find(_ technique: Technique) -> Step? {
        switch technique {
        case .nakedSingle: return findNakedSingle()
        case .hiddenSingle: return findHiddenSingle()
        case .nakedPair: return findNakedPair()
        case .hiddenPair: return findHiddenPair()
        case .pointing: return findPointing()
        case .boxLineReduction: return findBoxLineReduction()
        case .xWing: return findXWing()
        }
    }

    /// A cell with a single candidate.
    private func findNakedSingle() -> Step? {
        for cell in 0..<geometry.cellCount where grid[cell] == 0 {
            guard candidates[cell].nonzeroBitCount == 1 else {
                continue
            }
            let digit = candidates[cell].trailingZeroBitCount
            return Step(
                technique: .nakedSingle,
                placements: [Candidate(cell: cell, digit: digit)],
                eliminations: [],
                explanation: "\(geometry.name(of: cell)) = \(symbol(digit)) (jediný kandidát)"
            )
        }
        return nil
    }

    /// A digit that fits in only one cell of a unit.
    private func findHiddenSingle() -> Step? {
        for (index, unit) in geometry.units.enumerated() {
            for digit in 1...geometry.side {
                let cells = unit.filter { has(digit, $0) }
                guard cells.count == 1 else {
                    continue
                }
                let name = geometry.name(of: cells[0])
                let place = geometry.name(ofUnit: index)
                return Step(
                    technique: .hiddenSingle,
                    placements: [Candidate(cell: cells[0], digit: digit)],
                    eliminations: [],
                    explanation: "\(name) = \(symbol(digit)) (jediné místo v: \(place))"
                )
            }
        }
        return nil
    }

    /// Two cells of a unit with the same two candidates: nothing else in the unit can take them.
    private func findNakedPair() -> Step? {
        for (index, unit) in geometry.units.enumerated() {
            for first in unit.indices where candidates[unit[first]].nonzeroBitCount == 2 {
                let mask = candidates[unit[first]]
                for second in (first + 1)..<unit.count where candidates[unit[second]] == mask {
                    let pair = [unit[first], unit[second]]
                    let eliminations = removals(of: mask, from: unit.filter { !pair.contains($0) })
                    guard !eliminations.isEmpty else {
                        continue
                    }
                    let digits = LogicalSolver.digits(in: mask).map(symbol).joined(separator: ",")
                    let cells = pair.map(geometry.name(of:)).joined(separator: ", ")
                    return Step(
                        technique: .nakedPair,
                        placements: [],
                        eliminations: eliminations,
                        explanation: "{\(digits)} v \(cells) (\(geometry.name(ofUnit: index)))"
                    )
                }
            }
        }
        return nil
    }

    /// Two digits that fit only in the same two cells of a unit: those cells hold nothing else.
    private func findHiddenPair() -> Step? {
        let side = geometry.side
        for (index, unit) in geometry.units.enumerated() {
            // positions[d] = bit mask of the indices within the unit where digit d is possible
            var positions = Array(repeating: UInt32(0), count: side + 1)
            for (position, cell) in unit.enumerated() {
                for digit in candidateDigits(at: cell) {
                    positions[digit] |= UInt32(1) << UInt32(position)
                }
            }
            for first in 1...side where positions[first].nonzeroBitCount == 2 {
                for second in (first + 1)..<(side + 1) where positions[second] == positions[first] {
                    let keep = LogicalSolver.bit(first) | LogicalSolver.bit(second)
                    let cells = unit.indices
                        .filter { positions[first] & (UInt32(1) << UInt32($0)) != 0 }
                        .map { unit[$0] }
                    let eliminations = removals(of: ~keep, from: cells)
                    guard !eliminations.isEmpty else {
                        continue
                    }
                    let pair = "{\(symbol(first)),\(symbol(second))}"
                    let names = cells.map(geometry.name(of:)).joined(separator: ", ")
                    return Step(
                        technique: .hiddenPair,
                        placements: [],
                        eliminations: eliminations,
                        explanation: "\(pair) jen v \(names) (\(geometry.name(ofUnit: index)))"
                    )
                }
            }
        }
        return nil
    }

    /// A digit confined to one row or column inside a box is removed from the rest of that line.
    private func findPointing() -> Step? {
        let side = geometry.side
        for (boxIndex, box) in geometry.boxes.enumerated() {
            for digit in 1...side {
                let cells = box.filter { has(digit, $0) }
                guard cells.count >= 2 else {
                    continue
                }
                let rows = Set(cells.map(geometry.row(of:)))
                let columns = Set(cells.map(geometry.column(of:)))
                var lines: [Int] = []  // indices into geometry.units
                if rows.count == 1, let row = rows.first {
                    lines.append(row)
                }
                if columns.count == 1, let column = columns.first {
                    lines.append(side + column)
                }
                for line in lines {
                    let outside = geometry.units[line].filter { geometry.box(of: $0) != boxIndex }
                    let eliminations = removals(of: LogicalSolver.bit(digit), from: outside)
                    guard !eliminations.isEmpty else {
                        continue
                    }
                    let place = geometry.name(ofUnit: line)
                    return Step(
                        technique: .pointing,
                        placements: [],
                        eliminations: eliminations,
                        explanation: "\(symbol(digit)) v bloku \(boxIndex + 1) jen v: \(place)"
                    )
                }
            }
        }
        return nil
    }

    /// A digit confined to one box inside a row or column is removed from the rest of that box.
    private func findBoxLineReduction() -> Step? {
        let side = geometry.side
        for index in 0..<(2 * side) {
            let line = geometry.units[index]
            for digit in 1...side {
                let cells = line.filter { has(digit, $0) }
                guard cells.count >= 2 else {
                    continue
                }
                let boxes = Set(cells.map(geometry.box(of:)))
                guard boxes.count == 1, let box = boxes.first else {
                    continue
                }
                let rest = geometry.boxes[box].filter { !line.contains($0) }
                let eliminations = removals(of: LogicalSolver.bit(digit), from: rest)
                guard !eliminations.isEmpty else {
                    continue
                }
                let place = geometry.name(ofUnit: index)
                return Step(
                    technique: .boxLineReduction,
                    placements: [],
                    eliminations: eliminations,
                    explanation: "\(symbol(digit)) v: \(place) jen v bloku \(box + 1)"
                )
            }
        }
        return nil
    }

    /// Two rows where a digit fits in exactly the same two columns: each of those columns gets
    /// the digit in one of the two rows, so it leaves the rest of both columns (and vice versa).
    private func findXWing() -> Step? {
        for digit in 1...geometry.side {
            for byRows in [true, false] {
                if let step = findXWing(digit: digit, byRows: byRows) {
                    return step
                }
            }
        }
        return nil
    }

    private func findXWing(digit: Int, byRows: Bool) -> Step? {
        let lines = byRows ? geometry.rows : geometry.columns
        let crossing = byRows ? geometry.columns : geometry.rows
        // Base lines where the digit has exactly two positions (= indices of crossing lines).
        var pairLines: [(line: Int, positions: [Int])] = []
        for (index, line) in lines.enumerated() {
            let positions = line.indices.filter { has(digit, line[$0]) }
            if positions.count == 2 {
                pairLines.append((index, positions))
            }
        }
        for first in pairLines.indices {
            for second in (first + 1)..<pairLines.count {
                guard pairLines[second].positions == pairLines[first].positions else {
                    continue
                }
                let base = [pairLines[first].line, pairLines[second].line]
                let targets = pairLines[first].positions.flatMap { position in
                    crossing[position].indices
                        .filter { !base.contains($0) }
                        .map { crossing[position][$0] }
                }
                let eliminations = removals(of: LogicalSolver.bit(digit), from: targets)
                guard !eliminations.isEmpty else {
                    continue
                }
                let kind = byRows ? ("řádky", "sloupce") : ("sloupce", "řádky")
                let baseNames = base.map { String($0 + 1) }.joined(separator: ",")
                let crossNames = pairLines[first].positions.map { String($0 + 1) }.joined(separator: ",")
                return Step(
                    technique: .xWing,
                    placements: [],
                    eliminations: eliminations,
                    explanation: "\(symbol(digit)): \(kind.0) \(baseNames), \(kind.1) \(crossNames)"
                )
            }
        }
        return nil
    }

    // MARK: - Helpers

    private func has(_ digit: Int, _ cell: Int) -> Bool {
        candidates[cell] & LogicalSolver.bit(digit) != 0
    }

    /// Candidates from `mask` that are still present in `cells`.
    private func removals(of mask: UInt32, from cells: [Int]) -> [Candidate] {
        cells.flatMap { cell in
            LogicalSolver.digits(in: candidates[cell] & mask).map { Candidate(cell: cell, digit: $0) }
        }
    }

    private func symbol(_ digit: Int) -> String {
        Grid.symbol(for: digit)
    }

    static func bit(_ digit: Int) -> UInt32 {
        UInt32(1) << UInt32(digit)
    }

    static func digits(in mask: UInt32) -> [Int] {
        var digits: [Int] = []
        var rest = mask
        while rest != 0 {
            digits.append(rest.trailingZeroBitCount)
            rest &= rest - 1
        }
        return digits
    }
}
