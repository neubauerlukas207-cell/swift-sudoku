# swift-sudoku

[![CI](https://github.com/neubauerlukas207-cell/swift-sudoku/actions/workflows/ci.yml/badge.svg)](https://github.com/neubauerlukas207-cell/swift-sudoku/actions/workflows/ci.yml)

Swift balíček (knihovna `SudokuKit` + příkazová řádka `sudoku`) pro sudoku 4×4, 9×9 a 16×16. Přesný řešič je **Knuthův Algorithm X s Dancing Links**, obtížnost se hodnotí **lidskými technikami** (singles, pairs, pointing, X-Wing) a **generátor** vytváří zadání s jediným řešením a požadovanou obtížností. Bez závislostí.

```
$ sudoku generate --difficulty hard --seed 2024
. . 1 | . . . | . . .
9 3 . | . . 6 | . . .
. 7 2 | . . 4 | . 1 .
------+-------+------
. . 5 | 1 8 . | . 4 .
. . . | 7 . 9 | . . .
. 6 . | . 3 5 | 2 . .
------+-------+------
. 8 . | 5 . . | 6 7 .
. . . | 9 . . | . 5 2
. . . | . . . | 9 . .

Obtížnost: těžká, zadaných čísel: 26
Seed: 2024, pokusů: 84, čas: 571,3 ms

$ sudoku rate ".2...9..7.9....4..1...28.9.....82.36..8...1..96.13.....1.85...3..4....1.5..2...8."
Obtížnost: těžká (skóre 145)
Zadaných čísel: 28 z 81
Techniky: naked single ×38, hidden single ×15, naked pair ×1, hidden pair ×1, pointing ×4, box/line reduction ×1, X-Wing ×1

$ sudoku solve examples/inkala.txt        # „nejtěžší sudoku světa“ (Arto Inkala)
8 1 2 | 7 5 3 | 6 4 9
9 4 3 | 6 8 2 | 1 7 5
6 7 5 | 4 9 1 | 2 8 3
------+-------+------
1 5 4 | 2 3 7 | 8 9 6
3 6 9 | 8 4 5 | 7 2 1
2 8 7 | 1 6 9 | 5 3 4
------+-------+------
5 2 1 | 9 7 4 | 3 6 8
4 3 8 | 5 2 6 | 9 1 7
7 9 6 | 3 1 8 | 4 5 2

Řešení je jediné (2741 uzlů prohledávání, 2,9 ms).
```

## Jak to funguje

```
 text / soubor ──► Grid ──┬──► Solver ──► DancingLinks ──► řešení (0 / 1 / víc)
                          │
                          ├──► LogicalSolver ──► kroky ──► Rater ──► obtížnost + skóre
                          │
 seed ──► Generator ──────┴──► náhodná plná mřížka (DLX) ──► odebírání čísel ──► zadání
```

| Část | Soubor | Co dělá |
|---|---|---|
| Mřížka | `Grid.swift`, `Geometry.swift` | parsování (`.`/`0` = prázdné, u 16×16 znaky `1–9A–G`), výpis s rámečky, předpočítané řádky/sloupce/bloky a „sousedé“ každého políčka |
| Dancing Links | `DancingLinks.swift` | obecný řešič exact cover; uzly v plochých polích (`left/right/up/down`), Knuthova heuristika „sloupec s nejméně řádky“, limit počtu řešení |
| Přesný řešič | `Solver.swift` | převod sudoku na exact cover, detekce 0 / 1 / více řešení, náhodná plná mřížka |
| Lidské techniky | `LogicalSolver.swift`, `Technique.swift` | kandidáti jako bitové masky, krok = nejjednodušší technika, která něco změní, s českým vysvětlením |
| Hodnocení | `Rating.swift` | obtížnost podle nejtěžší potřebné techniky, skóre jako součet vah kroků |
| Generátor | `Generator.swift`, `SeededGenerator.swift` | zadání s jediným řešením a cílovou obtížností; deterministický podle seedu (SplitMix64) |

### Sudoku jako exact cover

Každý kandidát „číslice *d* v políčku (*r*, *c*)“ je jeden řádek matice a pokrývá čtyři sloupce: *políčko (r, c) je vyplněné*, *řádek r má d*, *sloupec c má d*, *blok má d*. Pro 9×9 je to 729 řádků × 324 sloupců. Řešení sudoku je přesně výběr řádků, který pokryje každý sloupec právě jednou. Zadaná čísla mají jen svůj jeden řádek a kandidáti, které vylučuje zadaný soused, se do matice vůbec nepřidají.

Dancing Links umí sloupec „zakrýt“ (vyřadit ho i všechny řádky, které ho protínají) a pak ho v opačném pořadí přesně obnovit, takže backtracking nepotřebuje kopírovat stav. Hledání se zastaví po druhém řešení – to stačí na rozlišení jednoznačných a víceznačných zadání.

### Techniky a obtížnost

| Technika | Co dělá | Obtížnost |
|---|---|---|
| naked single | políčko má jediného kandidáta | lehká |
| hidden single | číslice se do řádku/sloupce/bloku vejde jen na jedno místo | lehká |
| naked pair | dvě políčka jednotky mají stejné dva kandidáty → zbytek jednotky je ztrácí | střední |
| hidden pair | dvě číslice se vejdou jen do stejných dvou políček → ta ztrácí ostatní kandidáty | střední |
| pointing | číslice je v bloku jen v jednom řádku/sloupci → mizí ze zbytku té čáry | střední |
| box/line reduction | číslice je v řádku/sloupci jen v jednom bloku → mizí ze zbytku bloku | střední |
| X-Wing | číslice má ve dvou řádcích stejná dvě možná místa → mizí ze zbytku obou sloupců (i naopak) | těžká |

Řešitel vždy použije nejjednodušší techniku, která udělá pokrok. Obtížnost je úroveň nejtěžší použité techniky; když techniky nestačí (je potřeba hádat), je zadání **expertní**. Všechny techniky jsou korektní – jen umisťují vynucené číslice a mažou nemožné kandidáty – takže nikdy nejdou proti skutečnému řešení.

### Generátor

1. Algorithm X vyplní prázdnou mřížku, řádky matice jsou přidané v náhodném pořadí → náhodná plná mřížka.
2. Čísla se odebírají v náhodném pořadí ve středově souměrných dvojicích. Odebrání zůstane, jen když má zadání dál jediné řešení a není těžší než cíl.
3. Když už nejde nic odebrat, zadání se ohodnotí; když neodpovídá cíli přesně, zkusí se nová mřížka.

Pro cíle lehká–těžká stačí na kontrolu jednoznačnosti logický řešič: dělá jen vynucené kroky, takže když vyplní celou mřížku, každé řešení se jí musí rovnat. Algorithm X se pouští jen u expertních zadání. Lehké a střední zadání 9×9 je v release buildu hotové za desítky milisekund; těžká potřebují desítky pokusů (zadání, kde je X-Wing opravdu nutný, jsou vzácná), takže trvají kolem půl sekundy.

## Spuštění

Potřeba je Swift 5.10 nebo 6.0 (macOS 13+ nebo Linux).

```bash
swift build -c release
.build/release/sudoku solve "8..........36......7..9.2...5...7.......457.....1...3...1....68..85...1..9....4.."
.build/release/sudoku solve examples/16x16.txt --compact      # ze souboru, jeden řádek
.build/release/sudoku rate examples/inkala.txt --steps        # i s jednotlivými kroky
.build/release/sudoku generate --size 9 --difficulty medium --seed 42
echo "<zadání>" | .build/release/sudoku solve                  # ze standardního vstupu
```

Návratové kódy: `0` vyřešeno, `1` bez řešení, `2` více řešení, `64` špatné použití, `65` neplatné zadání.

Jako knihovna:

```swift
import SudokuKit

let puzzle = try Grid("..457......7...83.69...87......4..9.4.3...6.8.8..2......96...72.18...3......154..")
let result = Solver.solve(puzzle)            // result.count == .unique
let rating = Rater.rate(puzzle)              // rating.difficulty == .medium
for step in rating.steps.prefix(3) { print(step) }   // technika + české vysvětlení kroku

let generated = try Generator(boxSize: 3, difficulty: .hard).generate(seed: 7)
print(generated.puzzle)
```

## Testy

**33 testů** (XCTest), v CI běží na Swiftu 5.10 i 6.0:

- **Známá těžká zadání** – Arto Inkala, Easter Monster, Norvigovo „nejtěžší“, zadání se 17 čísly, 16×16 a 4×4; řešení se porovnávají s nezávisle spočítanými.
- **Neřešitelná a víceznačná zadání** – zadání bez řešení, i když se žádná čísla nepřekrývají; kolize zadaných čísel; prázdná mřížka; odebrání libovolného čísla z minimálního zadání se 17 čísly musí vést k více řešením.
- **Dancing Links** – příklad z Knuthova článku, obnovení struktury po hledání, limit řešení a spočítání všech **288** mřížek 4×4.
- **Techniky nemění řešení** – u každého kroku na známých i vygenerovaných zadáních se kontroluje, že umístěná číslice odpovídá řešení a že správná číslice nikdy nezmizí z kandidátů.
- **Každá technika zvlášť** na ručně připravené pozici (prázdná mřížka s odebranými kandidáty) – kontroluje se přesná množina vyškrtnutých kandidátů.
- **Generátor** – pro 4×4, 9×9 (všechny obtížnosti) a 16×16: jediné řešení ověřené Algorithmem X, přesná cílová obtížnost, souměrnost, determinismus podle seedu, minimálnost expertních zadání, chyba u nedosažitelného cíle.
- **Smoke test** v CI (`scripts/smoke.sh`) – release binárka vyřeší Inkalovo zadání a výstup se porovná s očekávaným řešením, dál čtení ze souboru a stdin, hodnocení, generování a návratové kódy.

Že testy opravdu něco hlídají, jsem ověřil schválně zanesenými chybami (např. neobnovená velikost sloupce v `uncover`, špatný index sloupce bloku v matici, X-Wing bez vynechání základních řádků, generátor, který nevrací odebraná čísla) – každou testy zachytily.

Formátování hlídá `swift format lint --strict` (konfigurace v `.swift-format`).

## Omezení a další kroky

- Implementované techniky končí u X-Wingu; zadání vyžadující swordfish, XY-Wing nebo řetězce jsou rovnou „expertní“. Další techniky by zjemnily stupnici.
- 4×4 jsou tak malá, že vždy vyjdou jako lehká; 16×16 generátor zvládá lehká a střední zadání, expertní 16×16 může trvat dlouho.
- Generátor hledá zadání metodou pokus–omyl; pro vzácné obtížnosti by šlo cíleně upravovat hotové zadání místo nové mřížky.
