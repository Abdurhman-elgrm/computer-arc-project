# Computer Architecture Project — MIPS Pattern Generator

A small MIPS assembly project that generates classic console patterns (number pyramid, Pascal's triangle, star pattern) at the instruction level, paired with a Python GUI front end that runs the assembly through the MARS simulator. This is written like a short lesson in low-level programming: if you've only ever written high-level code, this project shows what your `for` loops and 2D arrays actually look like once compiled down to registers and memory addresses.

## Why this project is worth reading

Most people learn loops and 2D arrays in a language like Python, where `for i in range(n)` and `grid[i][j]` hide a lot of machinery. This project builds the same ideas — nested loops, conditional branching, and a manually-indexed 2D array — directly in **MIPS assembly**, using nothing but registers, labels, and syscalls. It's a good way to see exactly what a compiler or interpreter is doing on your behalf.

## Chapter 1 — Reading `patterns.asm`: Three Patterns, No Abstractions

The program reads a pattern type (`1`, `2`, or `3`) and a row count from standard input via `syscall`, then dispatches to one of three routines.

### Number Pyramid (pattern 1)

For each row `i` from `1` to `N`, it prints `(N - i)` leading spaces, then the numbers `1` through `i`. In MIPS, "printing spaces in a loop" is its own explicit inner loop (`pyramid_space_loop`) — there's no `" " * n` shortcut. This is a good first read because it only uses one loop nested inside another, with simple counters (`$s0` for the row, `$t5` for the number) held in registers.

### Pascal's Triangle (pattern 2)

This is the most interesting part of the project. Rather than computing binomial coefficients row-by-row on the fly, the program **builds a 16×16 table in memory first**, using the classic recurrence:

```
C(i, 0) = C(i, i) = 1
C(i, j) = C(i-1, j-1) + C(i-1, j)   for 0 < j < i
```

Because MIPS has no native 2D arrays, the table is stored as a flat `.space 256` block, and every access computes its own offset by hand:

```
offset = (i * 16 + j) * 4      # *4 because each entry is one word (4 bytes)
```

This is exactly what a 2D array becomes under the hood in C or Python's NumPy — row-major flattening into a 1D memory block. Watching this project compute `pascal[i][j]` manually is a good way to *feel* why array indexing has the cost it does, and why row-major vs. column-major layout matters for performance in lower-level languages.

Once the table is filled, a second pass (`pascal_print_phase`) walks it again to print each row with proper centering.

### Star Pattern (pattern 3)

This one is actually a **hollow diamond**, not a solid triangle. It's built in two mirrored halves:

- **Upper half** — for row `i` from `1` to `N`: `(N - i)` leading spaces, then `(2i - 1)` characters across
- **Lower half** — the same shape run backward, from `N-1` down to `1`, to mirror the top and complete the diamond

The "hollow" effect is the clever part: within each row, a star is only printed at the **first and last position** of that row's star-span — everywhere in between prints a space instead, *except* on the very first row and the widest (middle) row, which print solid. That's the difference between a filled diamond and an outlined one, and it's implemented with two extra `beq` checks (`star_up_print_all` for row 1 and the middle row) layered on top of the same space/star loop structure used in the pyramid.

This is a nice second read after the pyramid: same loop shape, but the "hollow vs. solid" logic is a small conditional layered on top — a good example of how a modest amount of extra branching turns a simple shape into a more complex one.

### The shared machinery

All three patterns route through a single `main` entry point that:
1. Prompts for and reads the pattern type and row count via `syscall`
2. Branches (`beq`) to the matching routine
3. Falls through to `exit_program` when done

This dispatch-by-comparison pattern (`beq $t0, $t2, do_pyramid`) is the assembly-level equivalent of a `switch` statement or `if/elif` chain — again, no shortcut exists, so the comparisons are written out explicitly.

## Chapter 2 — `main.py`: A GUI Wrapper Around a Terminal Program

MARS (the MIPS Assembler and Runtime Simulator) is normally a command-line and terminal-input tool. `main.py` wraps it in a proper desktop GUI using **PySide6**, so a user never has to touch a terminal:

- Radio buttons choose the pattern type instead of typing `1`, `2`, or `3`
- A spin box picks the number of rows (capped at 1–15, since Pascal's triangle table is sized for 16 rows)
- Clicking **Generate Pattern via MIPS** launches MARS as a subprocess (`java -jar Mars4_5.jar nc patterns.asm`) on a background `QThread`, so the GUI doesn't freeze while the simulator runs
- The GUI feeds MARS's interactive prompts programmatically, by writing `"{pattern_type}\n{rows}\n"` to the subprocess's stdin — simulating what a user would type by hand
- The output is captured from stdout and displayed in a monospace text box (important, since these patterns rely on precise character alignment)

**Why it matters:** this is a small but complete example of *wrapping a lower-level tool with a friendlier interface* — a pattern you'll see constantly in real software (GUIs around compilers, CLIs around APIs, dashboards around scripts).

## Running it yourself

**Requirements:**
- Java (required to run the MARS `.jar` simulator)
- Python 3 with `PySide6` installed (`pip install PySide6`)

**To run the GUI:**
```bash
python main.py
```
Make sure `Mars4_5.jar` (or `Mars4_5 (1).jar`) and `patterns.asm` are in the same directory as `main.py` — the script looks for them relative to the current working directory.

**To run the assembly directly (no GUI), via MARS's command line:**
```bash
java -jar "Mars4_5.jar" nc patterns.asm
```
Then follow the prompts to choose a pattern type and row count.

## Files in this repo

| File | Purpose |
|---|---|
| `patterns.asm` | The MIPS assembly program — all three pattern algorithms |
| `main.py` | PySide6 GUI front end that runs the assembly via MARS |
| `Mars4_5.jar` / `Mars4_5 (1).jar` | The MARS MIPS simulator (two copies present — worth keeping just one) |
| `.idea/` | JetBrains IDE project settings (not needed to run the project) |

## Suggested next steps

- The two copies of the MARS `.jar` file (`Mars4_5.jar` and `Mars4_5 (1).jar`) can likely be consolidated into one
- `main.py` currently hardcodes `"Mars4_5 (1).jar"` as the expected filename — worth double-checking this matches whichever `.jar` file is kept
