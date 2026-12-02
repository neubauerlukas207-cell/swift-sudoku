import Foundation
import SudokuKit

/// Exit codes: 0 = OK, 1 = no solution, 2 = more solutions, 64 = bad usage, 65 = bad input.
enum ExitCode: Int32 {
    case ok = 0
    case noSolution = 1
    case multipleSolutions = 2
    case usage = 64
    case dataError = 65
}

let usage = """
    Použití:
      sudoku solve [ZADÁNÍ|SOUBOR|-] [--compact]
          vyřeší zadání přes Dancing Links a ověří, že má jediné řešení
      sudoku rate [ZADÁNÍ|SOUBOR|-] [--steps]
          ohodnotí obtížnost lidskými technikami, --steps vypíše jednotlivé kroky
      sudoku generate [--size 4|9|16] [--difficulty easy|medium|hard|expert] [--seed N] [--compact]
          vytvoří zadání s jediným řešením a požadovanou obtížností

    ZADÁNÍ je řetězec 16, 81 nebo 256 znaků; prázdné políčko je '.' nebo '0', u 16×16 se
    hodnoty píšou 1–9 a A–G. Mezery, konce řádků a znaky | + - se ignorují. Místo zadání
    lze uvést cestu k souboru; bez zadání nebo s '-' se čte standardní vstup.
    """

struct UsageError: Error, CustomStringConvertible {
    let description: String
}

func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func elapsedMilliseconds(since start: ContinuousClock.Instant) -> String {
    let duration = ContinuousClock.now - start
    let (seconds, attoseconds) = duration.components
    let milliseconds = Double(seconds) * 1000 + Double(attoseconds) / 1e15
    return String(format: "%.1f ms", milliseconds).replacingOccurrences(of: ".", with: ",")
}

/// Splits arguments into positional values, boolean flags and `--name value` options.
struct Arguments {
    var positional: [String] = []
    var flags: Set<String> = []
    var options: [String: String] = [:]

    init(_ raw: [String], valueOptions: Set<String>) throws {
        var index = 0
        while index < raw.count {
            let argument = raw[index]
            if valueOptions.contains(argument) {
                guard index + 1 < raw.count else {
                    throw UsageError(description: "chybí hodnota pro \(argument)")
                }
                options[argument] = raw[index + 1]
                index += 2
                continue
            }
            if argument.hasPrefix("--") {
                flags.insert(argument)
            } else {
                positional.append(argument)
            }
            index += 1
        }
    }
}

func readPuzzle(_ arguments: Arguments) throws -> Grid {
    var text = arguments.positional.first ?? "-"
    if text != "-" && FileManager.default.fileExists(atPath: text) {
        text = try String(contentsOfFile: text, encoding: .utf8)
    } else if text == "-" {
        var lines: [String] = []
        while let line = readLine() {
            lines.append(line)
        }
        text = lines.joined(separator: "\n")
    }
    return try Grid(text)
}

func solve(_ raw: [String]) throws -> ExitCode {
    let arguments = try Arguments(raw, valueOptions: [])
    let puzzle = try readPuzzle(arguments)
    let start = ContinuousClock.now
    let result = Solver.solve(puzzle)
    let time = elapsedMilliseconds(since: start)
    switch result.count {
    case .none:
        printError("Zadání nemá řešení.")
        return .noSolution
    case .multiple:
        printError("Zadání nemá jediné řešení (našla se alespoň dvě).")
        if !arguments.flags.contains("--compact") {
            print(result.solutions[0])
            print()
            print(result.solutions[1])
        }
        return .multipleSolutions
    case .unique:
        let solution = result.solutions[0]
        if arguments.flags.contains("--compact") {
            print(solution.compact)
        } else {
            print(solution)
            print()
            print("Řešení je jediné (\(result.visitedNodes) uzlů prohledávání, \(time)).")
        }
        return .ok
    }
}

func rate(_ raw: [String]) throws -> ExitCode {
    let arguments = try Arguments(raw, valueOptions: [])
    let puzzle = try readPuzzle(arguments)
    switch Solver.countSolutions(puzzle) {
    case .none:
        printError("Zadání nemá řešení.")
        return .noSolution
    case .multiple:
        printError("Zadání nemá jediné řešení, obtížnost nelze určit.")
        return .multipleSolutions
    case .unique:
        break
    }
    let rating = Rater.rate(puzzle)
    if arguments.flags.contains("--steps") {
        for (number, step) in rating.steps.enumerated() {
            print("\(number + 1). \(step)")
        }
        print()
    }
    print("Obtížnost: \(rating.difficulty) (skóre \(rating.score))")
    print("Zadaných čísel: \(puzzle.givenCount) z \(puzzle.cells.count)")
    let counts = rating.techniqueCounts
    let used = Technique.allCases.compactMap { technique in
        counts[technique].map { "\(technique) ×\($0)" }
    }
    print("Techniky: \(used.isEmpty ? "žádné" : used.joined(separator: ", "))")
    if !rating.solvedLogically {
        print("Implementované techniky nestačí, zbývá \(rating.finalGrid.emptyCount) prázdných políček.")
    }
    return .ok
}

func generate(_ raw: [String]) throws -> ExitCode {
    let arguments = try Arguments(raw, valueOptions: ["--size", "--difficulty", "--seed"])
    let size = Int(arguments.options["--size"] ?? "9")
    guard let boxSize = [4: 2, 9: 3, 16: 4][size ?? 0] else {
        throw UsageError(description: "velikost musí být 4, 9 nebo 16")
    }
    let difficultyName = arguments.options["--difficulty"] ?? "medium"
    guard let difficulty = Difficulty(name: difficultyName) else {
        throw UsageError(description: "neznámá obtížnost '\(difficultyName)'")
    }
    let seed: UInt64
    if let text = arguments.options["--seed"] {
        guard let value = UInt64(text) else {
            throw UsageError(description: "seed musí být nezáporné celé číslo")
        }
        seed = value
    } else {
        seed = UInt64.random(in: 0...UInt64(UInt32.max))
    }

    let start = ContinuousClock.now
    let generated = try Generator(boxSize: boxSize, difficulty: difficulty).generate(seed: seed)
    if arguments.flags.contains("--compact") {
        print(generated.puzzle.compact)
        return .ok
    }
    print(generated.puzzle)
    print()
    print("Obtížnost: \(generated.rating.difficulty), zadaných čísel: \(generated.puzzle.givenCount)")
    print("Seed: \(seed), pokusů: \(generated.attempts), čas: \(elapsedMilliseconds(since: start))")
    return .ok
}

func run() -> ExitCode {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard let command = arguments.first else {
        print(usage)
        return .usage
    }
    let rest = Array(arguments.dropFirst())
    do {
        switch command {
        case "solve": return try solve(rest)
        case "rate": return try rate(rest)
        case "generate": return try generate(rest)
        case "help", "--help", "-h":
            print(usage)
            return .ok
        default:
            throw UsageError(description: "neznámý příkaz '\(command)'")
        }
    } catch let error as UsageError {
        printError("Chyba: \(error)\n\n\(usage)")
        return .usage
    } catch {
        printError("Chyba: \(error)")
        return .dataError
    }
}

exit(run().rawValue)
