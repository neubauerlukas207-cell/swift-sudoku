/// Errors raised while building or parsing a grid.
public enum GridError: Error, Equatable, CustomStringConvertible {
    case unsupportedCellCount(Int)
    case unsupportedBoxSize(Int)
    case invalidCharacter(Character)
    case valueOutOfRange(cell: Int, value: Int)

    public var description: String {
        switch self {
        case .unsupportedCellCount(let count):
            return "zadání má \(count) políček, podporované jsou 16 (4×4), 81 (9×9) a 256 (16×16)"
        case .unsupportedBoxSize(let size):
            return "nepodporovaná velikost bloku \(size), povolené jsou 2, 3 a 4"
        case .invalidCharacter(let character):
            return "neplatný znak '\(character)'"
        case .valueOutOfRange(let cell, let value):
            return "hodnota \(value) v políčku \(cell) je mimo rozsah"
        }
    }
}

/// A square sudoku board. Empty cells hold `0`, filled cells a digit `1...side`.
public struct Grid: Hashable, Sendable, CustomStringConvertible {
    /// Symbols for digits 1...16; boards up to 9×9 use only the first nine.
    public static let symbols: [Character] = Array("123456789ABCDEFG")

    public let boxSize: Int
    public private(set) var cells: [Int]

    public var side: Int { boxSize * boxSize }
    public var geometry: Geometry { Geometry.of(boxSize: boxSize) }

    /// An empty board.
    public init(boxSize: Int) throws {
        let side = boxSize * boxSize
        try self.init(boxSize: boxSize, cells: Array(repeating: 0, count: side * side))
    }

    public init(boxSize: Int, cells: [Int]) throws {
        guard Geometry.supportedBoxSizes.contains(boxSize) else {
            throw GridError.unsupportedBoxSize(boxSize)
        }
        let side = boxSize * boxSize
        guard cells.count == side * side else {
            throw GridError.unsupportedCellCount(cells.count)
        }
        if let cell = cells.firstIndex(where: { $0 < 0 || $0 > side }) {
            throw GridError.valueOutOfRange(cell: cell, value: cells[cell])
        }
        self.boxSize = boxSize
        self.cells = cells
    }

    /// Parses a puzzle such as `53..7....6..195...` (`.`, `0` or `_` mark an empty cell).
    ///
    /// Whitespace and the frame characters `|`, `+` and `-` are ignored, so the output of
    /// `description` can be parsed back. The board size follows from the number of cells.
    public init(_ text: String) throws {
        var values: [Int] = []
        for character in text where !character.isWhitespace && !"|+-".contains(character) {
            if character == "." || character == "0" || character == "_" {
                values.append(0)
            } else if let index = Grid.symbols.firstIndex(where: { String($0) == character.uppercased() }) {
                values.append(index + 1)
            } else {
                throw GridError.invalidCharacter(character)
            }
        }
        let boxSize: Int
        switch values.count {
        case 16: boxSize = 2
        case 81: boxSize = 3
        case 256: boxSize = 4
        default: throw GridError.unsupportedCellCount(values.count)
        }
        try self.init(boxSize: boxSize, cells: values)
    }

    public subscript(cell: Int) -> Int {
        get { cells[cell] }
        set {
            precondition(newValue >= 0 && newValue <= side, "value \(newValue) out of range")
            cells[cell] = newValue
        }
    }

    public subscript(row: Int, column: Int) -> Int {
        get { cells[row * side + column] }
        set { self[row * side + column] = newValue }
    }

    public var givenCount: Int { cells.filter { $0 != 0 }.count }
    public var emptyCount: Int { cells.count - givenCount }
    public var isComplete: Bool { !cells.contains(0) }

    /// Cells whose digit also appears in one of their peers.
    public var conflictingCells: [Int] {
        let geometry = self.geometry
        return cells.indices.filter { cell in
            cells[cell] != 0 && geometry.peers[cell].contains { cells[$0] == cells[cell] }
        }
    }

    public var hasConflicts: Bool { !conflictingCells.isEmpty }

    /// True when this grid is a complete valid board that keeps every given of `puzzle`.
    public func isSolution(of puzzle: Grid) -> Bool {
        guard boxSize == puzzle.boxSize, isComplete, !hasConflicts else {
            return false
        }
        return zip(puzzle.cells, cells).allSatisfy { given, value in given == 0 || given == value }
    }

    public static func symbol(for digit: Int) -> String {
        digit == 0 ? "." : String(symbols[digit - 1])
    }

    /// One-line form, e.g. `53..7....6..195...`.
    public var compact: String {
        cells.map(Grid.symbol(for:)).joined()
    }

    /// Board with box separators, one row per line.
    public var description: String {
        let separator = Array(repeating: String(repeating: "-", count: 2 * boxSize - 1), count: boxSize)
            .joined(separator: "-+-")
        var lines: [String] = []
        for row in 0..<side {
            if row > 0 && row % boxSize == 0 {
                lines.append(separator)
            }
            let groups = stride(from: 0, to: side, by: boxSize).map { start in
                (start..<(start + boxSize)).map { Grid.symbol(for: self[row, $0]) }.joined(separator: " ")
            }
            lines.append(groups.joined(separator: " | "))
        }
        return lines.joined(separator: "\n")
    }
}
