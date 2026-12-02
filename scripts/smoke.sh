#!/usr/bin/env bash
# Smoke test of the release binary: solve, rate, generate and error exit codes.
set -euo pipefail

BIN="${1:-.build/release/sudoku}"

expect_exit() {
    local expected=$1
    shift
    set +e
    "$@" >/dev/null 2>&1
    local actual=$?
    set -e
    if [ "$actual" -ne "$expected" ]; then
        echo "FAIL: '$*' exited with $actual, expected $expected"
        exit 1
    fi
}

# Arto Inkala's "world's hardest sudoku" - the solution must match exactly.
INKALA="8..........36......7..9.2...5...7.......457.....1...3...1....68..85...1..9....4.."
EXPECTED="812753649943682175675491283154237896369845721287169534521974368438526917796318452"
ACTUAL=$("$BIN" solve "$INKALA" --compact)
[ "$ACTUAL" = "$EXPECTED" ] || { echo "FAIL: wrong solution $ACTUAL"; exit 1; }
echo "ok: solve --compact"

# Pretty output read from stdin.
"$BIN" solve < examples/inkala.txt | tee /tmp/solved.txt
grep -q "8 1 2 | 7 5 3 | 6 4 9" /tmp/solved.txt
grep -q "Řešení je jediné" /tmp/solved.txt
echo "ok: solve from stdin"

# 16x16 board from a file and from stdin.
"$BIN" solve examples/16x16.txt --compact | grep -q "^1GF54B769EAD28C3"
"$BIN" solve - --compact < examples/16x16.txt | grep -q "^1GF54B769EAD28C3"
echo "ok: 16x16"

# Rating with human techniques.
"$BIN" rate ".2...9..7.9....4..1...28.9.....82.36..8...1..96.13.....1.85...3..4....1.5..2...8." | tee /tmp/rate.txt
grep -q "Obtížnost: těžká" /tmp/rate.txt
grep -q "X-Wing" /tmp/rate.txt
echo "ok: rate"

# Generated puzzle: deterministic for a seed, rated as requested and uniquely solvable.
PUZZLE=$("$BIN" generate --difficulty hard --seed 7 --compact)
[ "$PUZZLE" = "$("$BIN" generate --difficulty hard --seed 7 --compact)" ] || { echo "FAIL: seed"; exit 1; }
echo "$PUZZLE" | "$BIN" rate | grep -q "Obtížnost: těžká"
echo "$PUZZLE" | "$BIN" solve --compact | grep -Eq "^[1-9]{81}$"
"$BIN" generate --size 4 --difficulty easy --seed 1
echo "ok: generate"

# Exit codes: no solution, more solutions, bad input, bad usage.
expect_exit 1 "$BIN" solve "5.3.2.6..9..3.5..1..18.64....81.29..7.......8..67.82....26.95..8..2.3..9..5.1.3.."
expect_exit 2 "$BIN" solve ".........4.........2...........5.4.7..8...3....1.9....3..4..2...5.1........8.6..."
expect_exit 65 "$BIN" solve "123"
expect_exit 64 "$BIN" generate --size 7
expect_exit 64 "$BIN" frobnicate
echo "ok: exit codes"

echo "Smoke test passed."
