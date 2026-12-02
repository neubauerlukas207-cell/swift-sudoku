/// Precomputed layout of a board: rows, columns, boxes and the peers of every cell.
///
/// Cells are numbered row by row, `cell = row * side + column`. A board with box size `b`
/// has `side = b * b` rows, columns, boxes and digits.
public struct Geometry: Sendable {
    /// Box sizes the library supports: 4×4, 9×9 and 16×16 boards.
    public static let supportedBoxSizes = [2, 3, 4]

    private static let cache: [Int: Geometry] = Dictionary(
        uniqueKeysWithValues: supportedBoxSizes.map { ($0, Geometry(computing: $0)) }
    )

    public let boxSize: Int
    public let side: Int
    public let cellCount: Int
    public let rows: [[Int]]
    public let columns: [[Int]]
    public let boxes: [[Int]]
    /// All units in a fixed order: rows, then columns, then boxes.
    public let units: [[Int]]
    /// For every cell the other cells that share its row, column or box.
    public let peers: [[Int]]

    /// Returns the (cached) geometry for a supported box size.
    public static func of(boxSize: Int) -> Geometry {
        if let geometry = cache[boxSize] {
            return geometry
        }
        return Geometry(computing: boxSize)
    }

    private init(computing boxSize: Int) {
        precondition(boxSize >= 2 && boxSize <= 4, "unsupported box size \(boxSize)")
        let side = boxSize * boxSize
        self.boxSize = boxSize
        self.side = side
        self.cellCount = side * side

        rows = (0..<side).map { row in (0..<side).map { row * side + $0 } }
        columns = (0..<side).map { column in (0..<side).map { $0 * side + column } }
        boxes = (0..<side).map { box in
            let top = (box / boxSize) * boxSize
            let left = (box % boxSize) * boxSize
            return (0..<side).map { (top + $0 / boxSize) * side + left + $0 % boxSize }
        }
        units = rows + columns + boxes

        var peers: [[Int]] = []
        for cell in 0..<(side * side) {
            let row = cell / side
            let column = cell % side
            let box = (row / boxSize) * boxSize + column / boxSize
            let all = Set(rows[row] + columns[column] + boxes[box]).subtracting([cell])
            peers.append(all.sorted())
        }
        self.peers = peers
    }

    public func row(of cell: Int) -> Int {
        cell / side
    }

    public func column(of cell: Int) -> Int {
        cell % side
    }

    public func box(of cell: Int) -> Int {
        (row(of: cell) / boxSize) * boxSize + column(of: cell) / boxSize
    }

    /// Human readable cell name, e.g. `r3c7` (1-based).
    public func name(of cell: Int) -> String {
        "r\(row(of: cell) + 1)c\(column(of: cell) + 1)"
    }

    /// Czech name of a unit from `units`, e.g. `řádek 3` or `blok 5` (1-based).
    public func name(ofUnit index: Int) -> String {
        switch index / side {
        case 0: return "řádek \(index % side + 1)"
        case 1: return "sloupec \(index % side + 1)"
        default: return "blok \(index % side + 1)"
        }
    }
}
