/// Difficulty levels derived from the hardest technique a puzzle needs.
public enum Difficulty: Int, CaseIterable, Comparable, Sendable, CustomStringConvertible {
    /// Singles only.
    case easy = 1
    /// Needs pairs or intersections (pointing, box/line reduction).
    case medium
    /// Needs an X-Wing.
    case hard
    /// Not solvable by the implemented techniques; a solver has to guess.
    case expert

    public static func < (lhs: Difficulty, rhs: Difficulty) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Parses English or Czech names (`easy`, `lehká`, `stredni`, ...).
    public init?(name: String) {
        switch name.lowercased() {
        case "easy", "lehká", "lehka": self = .easy
        case "medium", "střední", "stredni": self = .medium
        case "hard", "těžká", "tezka": self = .hard
        case "expert", "expertní", "expertni": self = .expert
        default: return nil
        }
    }

    public var name: String {
        switch self {
        case .easy: return "easy"
        case .medium: return "medium"
        case .hard: return "hard"
        case .expert: return "expert"
        }
    }

    /// Czech label used by the command line tool.
    public var description: String {
        switch self {
        case .easy: return "lehká"
        case .medium: return "střední"
        case .hard: return "těžká"
        case .expert: return "expertní"
        }
    }
}

/// Human solving techniques in the order the logical solver tries them (simplest first).
public enum Technique: String, CaseIterable, Sendable, CustomStringConvertible {
    case nakedSingle = "naked single"
    case hiddenSingle = "hidden single"
    case nakedPair = "naked pair"
    case hiddenPair = "hidden pair"
    case pointing = "pointing"
    case boxLineReduction = "box/line reduction"
    case xWing = "X-Wing"

    public var difficulty: Difficulty {
        switch self {
        case .nakedSingle, .hiddenSingle: return .easy
        case .nakedPair, .hiddenPair, .pointing, .boxLineReduction: return .medium
        case .xWing: return .hard
        }
    }

    /// Contribution of one use of the technique to the difficulty score.
    public var weight: Int {
        switch self {
        case .hiddenSingle: return 1
        case .nakedSingle: return 2
        case .pointing, .boxLineReduction: return 5
        case .nakedPair: return 6
        case .hiddenPair: return 8
        case .xWing: return 15
        }
    }

    public var description: String { rawValue }
}

/// A digit in a cell: something placed or a candidate that was removed.
public struct Candidate: Hashable, Sendable {
    public let cell: Int
    public let digit: Int

    public init(cell: Int, digit: Int) {
        self.cell = cell
        self.digit = digit
    }
}

/// One deduction of the logical solver.
public struct Step: Sendable, CustomStringConvertible {
    public let technique: Technique
    public let placements: [Candidate]
    public let eliminations: [Candidate]
    /// Czech explanation, e.g. `r1c3 = 7 (jediné místo pro 7: blok 1)`.
    public let explanation: String

    public var description: String { "\(technique): \(explanation)" }
}
