/// Exact cover solver: Knuth's Algorithm X on a toroidal doubly linked list ("Dancing Links").
///
/// The links live in flat arrays instead of objects: node `0` is the root, nodes
/// `1...columnCount` are column headers and every further node is a 1 in the matrix.
/// Covering a column unlinks it and all rows that intersect it; uncovering relinks them
/// in reverse order, so the structure is exactly restored after every search.
public struct DancingLinks {
    public let columnCount: Int
    public private(set) var rowCount = 0
    /// Number of search tree nodes visited by the last `solve` call.
    public private(set) var visitedNodes = 0

    private var left: [Int]
    private var right: [Int]
    private var up: [Int]
    private var down: [Int]
    private var columnOf: [Int]
    private var rowOf: [Int]
    private var size: [Int]

    public init(columnCount: Int) {
        precondition(columnCount > 0, "the matrix needs at least one column")
        self.columnCount = columnCount
        let headers = columnCount + 1
        left = (0..<headers).map { ($0 + headers - 1) % headers }
        right = (0..<headers).map { ($0 + 1) % headers }
        up = Array(0..<headers)
        down = Array(0..<headers)
        columnOf = Array(0..<headers)
        rowOf = Array(repeating: -1, count: headers)
        size = Array(repeating: 0, count: headers)
    }

    /// Adds a row with 1s in the given (0-based, distinct) columns and returns its id.
    @discardableResult
    public mutating func addRow(_ columns: [Int]) -> Int {
        precondition(!columns.isEmpty, "a row must cover at least one column")
        let id = rowCount
        rowCount += 1
        var first = -1
        for column in columns {
            precondition(column >= 0 && column < columnCount, "column \(column) out of range")
            let header = column + 1
            let node = left.count
            columnOf.append(header)
            rowOf.append(id)
            // Append to the bottom of the column list.
            up.append(up[header])
            down.append(header)
            down[up[header]] = node
            up[header] = node
            size[header] += 1
            // Append to the end of the row ring.
            if first < 0 {
                first = node
                left.append(node)
                right.append(node)
            } else {
                left.append(left[first])
                right.append(first)
                right[left[first]] = node
                left[first] = node
            }
        }
        return id
    }

    /// Finds up to `limit` exact covers. Every solution is a list of row ids.
    public mutating func solve(limit: Int = .max) -> [[Int]] {
        var solutions: [[Int]] = []
        var partial: [Int] = []
        visitedNodes = 0
        if limit > 0 {
            _ = search(&partial, &solutions, limit)
        }
        return solutions
    }

    /// Returns `true` once enough solutions were found and the search should stop.
    private mutating func search(_ partial: inout [Int], _ solutions: inout [[Int]], _ limit: Int) -> Bool {
        visitedNodes += 1
        if right[0] == 0 {
            solutions.append(partial)
            return solutions.count >= limit
        }

        // Knuth's "S heuristic": branch on the column with the fewest remaining rows.
        var best = right[0]
        var column = right[best]
        while column != 0 {
            if size[column] < size[best] {
                best = column
            }
            column = right[column]
        }
        if size[best] == 0 {
            return false
        }

        cover(best)
        var stop = false
        var row = down[best]
        while row != best {
            partial.append(rowOf[row])
            var node = right[row]
            while node != row {
                cover(columnOf[node])
                node = right[node]
            }
            stop = search(&partial, &solutions, limit)
            node = left[row]
            while node != row {
                uncover(columnOf[node])
                node = left[node]
            }
            partial.removeLast()
            if stop {
                break
            }
            row = down[row]
        }
        uncover(best)
        return stop
    }

    private mutating func cover(_ header: Int) {
        right[left[header]] = right[header]
        left[right[header]] = left[header]
        var row = down[header]
        while row != header {
            var node = right[row]
            while node != row {
                down[up[node]] = down[node]
                up[down[node]] = up[node]
                size[columnOf[node]] -= 1
                node = right[node]
            }
            row = down[row]
        }
    }

    private mutating func uncover(_ header: Int) {
        var row = up[header]
        while row != header {
            var node = left[row]
            while node != row {
                size[columnOf[node]] += 1
                down[up[node]] = node
                up[down[node]] = node
                node = left[node]
            }
            row = up[row]
        }
        right[left[header]] = header
        left[right[header]] = header
    }
}
