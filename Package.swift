// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "swift-sudoku",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "SudokuKit", targets: ["SudokuKit"]),
        .executable(name: "sudoku", targets: ["sudoku"]),
    ],
    targets: [
        .target(name: "SudokuKit"),
        .executableTarget(name: "sudoku", dependencies: ["SudokuKit"]),
        .testTarget(name: "SudokuKitTests", dependencies: ["SudokuKit"]),
    ]
)
