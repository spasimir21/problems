# Problems

A collection of programming puzzle solutions written in Zig, with a shared runner for
[Advent of Code](https://adventofcode.com/), [Everybody Codes](https://everybody.codes/), and more.

The runner can select solutions by tags, download puzzle inputs, verify answers, submit answers automatically,
and export timing and peak memory benchmarks + results. Test cases are registered alongside the real puzzle
parts and use embedded inputs, so they can run without credentials or downloaded files.

## Implemented problem sets

| Platform        | Event   |        Implemented | Puzzle parts | Embedded tests | Registered problems |
| --------------- | ------- | -----------------: | -----------: | -------------: | ------------------: |
| Advent of Code  | 2025    |          Days 1–12 |           23 |             22 |                  45 |
| Everybody Codes | 2026    |        Quests 1–20 |           60 |             57 |                 117 |
| Everybody Codes | Story 4 |         Quests 1–3 |            9 |              8 |                  17 |
| **Total**       |         | **35 days/quests** |       **92** |         **87** |             **179** |

“Registered problems” includes both real puzzle parts and embedded test cases. Run `zig build run -- --list`
to get the full list of problem IDs and tags.

## Requirements

- Zig 0.16.0 or newer
- Puzzle-site credentials only when fetching inputs or submitting answers

The project has no third-party package dependencies.

## Quick start

Build the executable:

```sh
zig build
```

Run every embedded test case:

```sh
zig build run -- test
```

Run a specific set, excluding its embedded tests:

```sh
zig build run -- aoc 2025 !test
zig build run -- ec 2026 !test
zig build run -- ec story-4 !test
```

Run every available problem:

```sh
zig build run
```

Use `-Doptimize=ReleaseFast` when benchmarking problem solutions:

```sh
zig build run -Doptimize=ReleaseFast
```

## Selecting problems

Every problem has a colon-separated ID whose components also serve as separate tags. For example:

```text
aoc:2025:day-1:part-1:test
ec:2026:quest-10:part-3
ec:story-4:quest-2:part-1
```

Positional arguments are runtime filters. All positive tags must match (**AND** matching), while a tag
prefixed with `!` is excluded (**NOT** matching). Multiple complete problem IDs may also be passed for exact
matches.

```sh
# One real puzzle part
zig build run -- aoc 2025 day-1 part-1 !test

# All part 3 tests from Everybody Codes 2026
zig build run -- ec 2026 part-3 test

# Exactly one registered problem
zig build run -- aoc:2025:day-1:part-1:test
```

Problems can also be filtered at compile time with the comma-separated `-Dtags` build option. This uses the
same positive/negative tag rules:

```sh
zig build -Dtags="ec,2026,!test"
```

## Inputs and credentials

Inputs are stored under `inputs/`.

The runner creates the appropriate subpaths when `--fetch-inputs` is used. Copy `.example.env` to `.env` and
provide only the credentials you need:

```dotenv
AOC_SESSION=
EC_SESSION=
EC_SEED=
```

- `AOC_SESSION` is the Advent of Code session-cookie value. (Can be found in the Cookie header using the Dev
  Tools, exclude `session=`)
- `EC_SESSION` is the Everybody Codes session-cookie value. (Can be found on the EC Profile page)
- `EC_SEED` is the numeric Everybody Codes input seed. (The seed value from
  https://api.everybody.codes/user/me)

Fetching inputs and submitting answers make authenticated requests to the corresponding puzzle sites.

```sh
# Download missing inputs before running each problem
zig build run -- ec 2026 quest-1 !test --fetch-inputs

# Use non-default locations
zig build run -- aoc 2025 !test --fetch-inputs \
  --secrets=./private.env --inputs-root=./private-inputs
```

## Answers, submission, and exports

Expected answers live in `expected.yml` (will be automatically created on first run and updated when new
problems are registered), keyed by the components of each problem ID. A result is reported as correct,
incorrect, or unknown. Unknown answers can be submitted with `--submit`; a correct answer is then added to the
expected answers file (This is disabled for Advent Of Code due to rate limiting).

```sh
zig build run -- ec 2026 quest-1 !test --fetch-inputs --submit
```

Results can be exported as JSON, CSV, or ZON; the format is inferred from the filename extension (unknown
extensions default to using CSV).

```sh
zig build run -- test --export=results.json
zig build run -- ec 2026 !test --export=results.csv
zig build run -- aoc 2025 !test --export=results.zon
```

Each exported problem includes its ID, display name, expected value, result or error, status, duration in
milliseconds, and peak allocated memory. JSON and ZON exports also include an aggregate summary; CSV contains
one row per problem.

Add the `--pure` flag to prevent the modification/creation of any files, including inputs, exports and
expected answers.

## Command-line reference

| Option                 | Short | Description                                                                                                                            |
| ---------------------- | ----- | -------------------------------------------------------------------------------------------------------------------------------------- |
| `--help`               | `-h`  | Show command help.                                                                                                                     |
| `--list`               | `-l`  | List all problems and tags included in the executable (compile-time filtering fully excludes some problems from the final executable). |
| `--fetch-inputs`       | `-f`  | Fetch missing inputs before running.                                                                                                   |
| `--submit`             | `-s`  | Submit results that do not yet have a known answer.                                                                                    |
| `--secrets=<path>`     |       | Secrets file; defaults to `.env`.                                                                                                      |
| `--inputs-root=<path>` |       | Input directory; defaults to `./inputs`.                                                                                               |
| `--expected=<path>`    |       | Expected answers file; defaults to `./expected.yml`.                                                                                   |
| `--export=<path>`      |       | Export results as `.json`, `.csv`, or `.zon`.                                                                                          |
| `--pure`               | `-p`  | Disable file updates.                                                                                                                  |

Options with values use the `--option=value` form.

## Project layout

```text
common/              Shared problem model, runner helpers, site clients, and utils
src/
├── aoc/             Advent of Code solution sets
├── ec/              Everybody Codes solution sets
├── main.zig         CLI and execution pipeline
├── problems.zig     Top-level problem registry
├── expected.zig     Expected answer persistence
└── export.zig       JSON, CSV, and ZON results export
inputs/              Local puzzle inputs (ignored by Git)
expected.yml         Known answers (ignored by Git)
build.zig            Build, run, check, and compile-time filtering
```

## Adding a solution

1. Add a day or quest module under the relevant event directory.
2. Implement each part with the signature `fn ([]const u8, std.mem.Allocator) !Problem.Answer`.
3. Register the parts with `AOC.problemsForDay` or `EC.problemsForQuest`; include embedded test inputs and
   expected answers where available.
4. Import the new module from that event's `problems.zig` registry, or create a new `problems.zig` when adding
   a new event.

## License

Licensed under the Apache License 2.0. See [LICENSE](LICENSE).
