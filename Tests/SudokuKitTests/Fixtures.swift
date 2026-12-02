import SudokuKit

/// Known puzzles with their solutions (checked independently with a reference solver).
enum Fixtures {
    struct Known {
        let name: String
        let puzzle: String
        let solution: String
        let difficulty: Difficulty
    }

    static let known: [Known] = [
        Known(
            name: "Project Euler #96, mřížka 01",
            puzzle: "003020600900305001001806400008102900700000008006708200002609500800203009005010300",
            solution: "483921657967345821251876493548132976729564138136798245372689514814253769695417382",
            difficulty: .easy
        ),
        Known(
            name: "17 zadaných čísel",
            puzzle: ".......1.4.........2...........5.4.7..8...3....1.9....3..4..2...5.1........8.6...",
            solution: "693784512487512936125963874932651487568247391741398625319475268856129743274836159",
            difficulty: .easy
        ),
        Known(
            name: "střední (naked pair)",
            puzzle: "..457......7...83.69...87......4..9.4.3...6.8.8..2......96...72.18...3......154..",
            solution: "834572961257169834691438725175846293423957618986321547549683172718294356362715489",
            difficulty: .medium
        ),
        Known(
            name: "těžká (X-Wing)",
            puzzle: ".2...9..7.9....4..1...28.9.....82.36..8...1..96.13.....1.85...3..4....1.5..2...8.",
            solution: "325419867896573421147628395451782936738946152962135748619854273284367519573291684",
            difficulty: .hard
        ),
        Known(
            name: "těžká (X-Wing) 2",
            puzzle: "..5..1....64.7315.7........6..4..82..8.....9..91..6..7........9.7615.38....2..5..",
            solution: "925681743864973152713542968637495821482317695591826437358764219276159384149238576",
            difficulty: .hard
        ),
        Known(
            name: "Arto Inkala 2012",
            puzzle: "8..........36......7..9.2...5...7.......457.....1...3...1....68..85...1..9....4..",
            solution: "812753649943682175675491283154237896369845721287169534521974368438526917796318452",
            difficulty: .expert
        ),
        Known(
            name: "Easter Monster",
            puzzle: "1.......2.9.4...5...6...7...5.9.3.......7.......85..4.7.....6...3...9.8...2.....1",
            solution: "174385962293467158586192734451923876928674315367851249719548623635219487842736591",
            difficulty: .expert
        ),
        Known(
            name: "Norvig hardest",
            puzzle: "..53.....8......2..7..1.5..4....53...1..7...6..32...8..6.5....9..4....3......97..",
            solution: "145327698839654127672918543496185372218473956753296481367542819984761235521839764",
            difficulty: .expert
        ),
    ]

    static let small = Known(
        name: "4×4",
        puzzle: "3......24......1",
        solution: "3214143241232341",
        difficulty: .easy
    )

    static let large = Known(
        name: "16×16",
        puzzle: """
            .GF5.B76.E..28..68.....DC..........EF8..1B..9...4BAD....37F.....\
            CF..89.3..1..GA2B9..C....5G2F1.......1.A.3..6.5..1.2..........4C\
            FD..........B.8..6.8..G.B.4.......EB258....C..9GGA2..6..7.81..E4\
            .....CFG....897E...4..A7..B6G..........8G.....2B..6G..9.FD7.C41.
            """,
        solution: """
            1GF54B769EAD28C36839AE1DCG2547BF2C7EF8351B649AGD4BAD9GC237F8E561\
            CF5689B3E417DGA2B9DAC74E65G2F138E487G12AD3CF6B5931G25D6F8A9B7E4C\
            FD417AEC593GB28656983FG1B24EACD773EB2584A6DC1F9GGA2CB6D97F8153E4\
            D2B36CFG415A897E9EC413A728B6GDF5A71FD458GCE9362B856GE29BFD73C41A
            """,
        difficulty: .easy
    )

    /// No two givens clash, yet there is no solution (PE #96 grid 01 with one changed clue).
    static let unsolvable = """
        5.3.2.6..9..3.5..1..18.64....81.29..7..        .....8..67.82....26.95..8..2.3..9..5.1.3..
        """

    /// The 17-clue puzzle without one clue: still consistent, but no longer unique.
    static let ambiguous = ".........4.........2...........5.4.7..8...3....1.9....3..4..2...5.1........8.6..."

    static func grid(_ text: String) -> Grid {
        try! Grid(text)
    }
}
