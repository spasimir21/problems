# Problems

A collection of programming-puzzle solutions written in Zig, with a provider-based runner for
[Advent of Code](https://adventofcode.com/) and [Everybody Codes](https://everybody.codes/).

Providers and solution files are discovered automatically at build time. The runner supports runtime and
compile-time problem filtering, embedded examples, authenticated input fetching, answer verification,
Everybody Codes submissions, result exports, per-solution timing and peak-heap measurements, and allocation
leak detection in safety-enabled builds.

## Implemented problem sets

| Platform        | Event   |        Implemented | Puzzle parts | Embedded tests | Registered problems |
| --------------- | ------- | -----------------: | -----------: | -------------: | ------------------: |
| Advent of Code  | 2025    |          Days 1-12 |           23 |             22 |                  45 |
| Advent of Code  | 2026    |          Days 1–12 |           23 |             22 |                  45 |
| Everybody Codes | 2026    |        Quests 1–20 |           60 |             57 |                 117 |
| Everybody Codes | Story 1 |         Quests 1-3 |            9 |              8 |                  17 |
| Everybody Codes | Story 2 |         Quests 1-3 |            9 |              8 |                  17 |
| Everybody Codes | Story 3 |         Quests 1-3 |            9 |              9 |                  18 |
| Everybody Codes | Story 4 |         Quests 1–3 |            9 |              8 |                  17 |
| **Total**       |         | **56 days/quests** |      **142** |        **134** |             **276** |

Registered problems include real puzzle parts and embedded tests. Run `zig build run -- --list` for the
authoritative list of IDs and tags included in the executable.

## Requirements

- Zig 0.17.0
- Puzzle-site credentials only when fetching private inputs or submitting answers

The project has no third-party package dependencies.

## Quick start

Build the executable:

```sh
zig build
```

Run all embedded tests:

```sh
zig build run -- test
```

Run selected real problem sets:

```sh
zig build run -- aoc 2026 !test
zig build run -- ec 2026 !test
zig build run -- ec story-3 !test
```

Run every available problem:

```sh
zig build run
```

Check that the runner and every discovered solution compile:

```sh
zig build check
```

For benchmarks, use an optimized build and disable ANSI formatting if the output is being captured:

```sh
zig build run -Doptimize=fast -Dansi=false -- ec 2026 !test
```

## Selecting problems

Every problem has a colon-separated ID. Each component of that ID is also a tag:

```text
aoc:2026:day-1:part-1:test
ec:2026:quest-10:part-3
ec:story-4:quest-2:part-1
```

Positional arguments after `--` form a runtime filter. Every positive tag must match, and any tag prefixed
with `!` is excluded. A complete problem ID can be passed by itself for an exact match.

```sh
# One real puzzle part
zig build run -- aoc 2026 day-1 part-1 !test

# All part 3 tests from Everybody Codes 2026
zig build run -- ec 2026 part-3 test

# Exactly one registered problem
zig build run -- aoc:2026:day-1:part-1:test
```

Use the comma- or whitespace-separated `-Dfilter` build option to exclude nonmatching problems from the
executable at compile time. It follows the same positive and negative tag rules:

```sh
zig build -Dfilter="ec,2026,!test"
zig build run -Dfilter="aoc 2026" -- day-1
```

Because compile-time filtering removes problems from the executable, `--list` only shows the compiled subset.

## Inputs and credentials

External inputs are stored below `inputs/`:

```text
inputs/
├── aoc/<year>/day-<day>.txt
├── ec/year/<year>/quest-<quest>-<part>.txt
└── ec/story/<story>/quest-<quest>-<part>.txt
```

The runner reads credentials from `.env` first, then from process environment variables if not present in the
env file. Copy `.example.env` to `.env` to use a local secrets file:

```dotenv
AOC_SESSION=
EC_SESSION=
EC_SEED=
```

- `AOC_SESSION`: the value of the Advent of Code `session` cookie.
- `EC_SESSION`: the Everybody Codes session token.
- `EC_SEED`: the numeric Everybody Codes input seed.

`.env` and downloaded inputs are ignored by Git. Fetching and submission make authenticated requests to the
corresponding puzzle site.

```sh
# Fetch a missing input, save it, and run the problem
zig build run -- ec 2026 quest-1 part-1 !test --fetch-inputs

# Use different secrets and input locations
zig build run -- aoc 2026 !test --fetch-inputs \
  --secrets=./private.env --inputs-root=./private-inputs
```

Embedded tests never require downloaded input or credentials.

## Expected answers and submission

Expected answers are stored in the YAML-like `expected.yml` file, nested by the components of each problem ID.
The runner reports each result as `Correct`, `Incorrect`, or `Unknown`.

When a selected problem has no confirmed answer, a normal run records its candidate without treating it as
confirmed:

```yaml
part-1: null # 12345
```

Confirm it manually by replacing `null` with the answer, or let the runner submit supported answers:

```sh
zig build run -- ec 2026 quest-1 part-1 !test --fetch-inputs --submit
```

Everybody Codes problems support submission. Advent of Code problems support input fetching but do not submit
answers. A successful submission is written back as a confirmed expected answer.

Use `--expected=<path>` to select another answer file. Unless `--pure` is set, the runner rewrites the answer
file after a run.

## Result exports

Use `--export=<path>` to export the selected run as JSON, CSV, or ZON. The extension selects the format;
unrecognized extensions default to CSV.

```sh
zig build run -- test --export=results.json
zig build run -- ec 2026 !test --export=results.csv
zig build run -- aoc 2026 !test --export=results.zon
```

Every result contains its problem ID and name, expected value, answer or error, status, duration in
nanoseconds, and peak heap usage in bytes. JSON and ZON also contain the aggregate run summary; CSV contains
one row per result.

The terminal summary displays duration in milliseconds and peak heap usage in megabytes.

## Read-only runs and ANSI output

`--pure` prevents creation or modification of inputs, expected answers, and exports. If combined with
`--fetch-inputs`, a fetched input can be used for that run but is not saved.

ANSI terminal formatting is enabled by default. Disable it for one invocation with `--no-ansi`, or remove it
from the compiled executable with `-Dansi=false`.

```sh
zig build run -- test --pure --no-ansi
zig build -Dansi=false
```

## Command-line reference

| Option                 | Short | Description                                             |
| ---------------------- | ----- | ------------------------------------------------------- |
| `--help`               | `-h`  | Show command help.                                      |
| `--list`               | `-l`  | List all compiled problems and tags.                    |
| `--fetch-inputs`       | `-f`  | Fetch missing external inputs before running.           |
| `--submit`             | `-s`  | Submit supported results that have no confirmed answer. |
| `--secrets=<path>`     |       | Secrets file; defaults to `.env`.                       |
| `--inputs-root=<path>` |       | Input directory; defaults to `./inputs`.                |
| `--expected=<path>`    |       | Expected-answer file; defaults to `./expected.yml`.     |
| `--export=<path>`      |       | Export results as JSON, CSV, or ZON.                    |
| `--pure`               | `-p`  | Prevent all file writes.                                |
| `--no-ansi`            |       | Disable ANSI formatting for this run.                   |

Options with values use the `--option=value` form.

### Build options

| Option              | Description                                                 |
| ------------------- | ----------------------------------------------------------- |
| `-Dfilter=<tags>`   | Compile only problems matching the tag filter.              |
| `-Dansi=<bool>`     | Include or exclude ANSI output support; defaults to `true`. |
| `-Doptimize=<mode>` | Select `debug`, `safe`, `fast`, or `small`.                 |
| `-Dtarget=<target>` | Cross-compile for another target.                           |

The default `debug` mode and the `safe` mode run each solution with Zig's `SafeAllocator`. A solution that
does not release all memory allocated through its supplied allocator is reported as `error.LeakedMemory`. Use
`-Doptimize=fast` for performance measurements.

## Project layout

```text
build/
├── config.zig        Typed build-option parsing
├── providers.zig     Provider discovery and generated provider registry
├── solutions.zig     Solution discovery and generated problem registry
└── steps.zig         Tool, run, and compile-check steps
problems/             Problem model, runner, host, secrets, answers, templates, and exports
providers/
├── aoc/              Advent of Code model, client, and day template
└── ec/               Everybody Codes model, client, and quest template
solutions/
├── aoc/<year>/       Advent of Code solution files
└── ec/<event>/       Everybody Codes solution files
tools/new.zig         Template-based solution scaffolding tool
utils/                Shared algorithms, parsers, formatting, and allocators
inputs/               Local puzzle inputs (ignored by Git)
main.zig              CLI host and execution pipeline
expected.yml          Confirmed and candidate answers (ignored by Git)
build.zig             Module wiring, options, discovery, and build steps
```

The build scans each directory below `providers/`, then scans `solutions/<provider>/<set>/` for `.zig` files.
It generates the provider and solution registry modules, so adding a correctly placed file requires no manual
import or central registry edit. `main.zig` supplies the filesystem, process environment, console events, and
CLI around the reusable `problems`, `providers`, `solutions`, and `utils` modules.

## Adding a solution

The `new` build step creates a starter file from the selected provider's template. Its first argument is the
directory relative to `solutions/`, followed by the template name and its arguments:

```sh
# Creates solutions/aoc/2026/day-4.zig
zig build new -- aoc 2026 day 4

# Creates solutions/ec/story-4/quest-4.zig
zig build new -- ec story-4 quest 4
```

List all available templates and their arguments with:

```sh
zig build new -- --help
```

The scaffolder creates missing directories and refuses to overwrite an existing file. Use
`--solutions-root=<path>` for a different root and `--no-ansi` for plain output.

### Advent of Code days

1. Run `zig build new -- aoc <year> day <day>`, or create `solutions/aoc/<year>/day-<day>.zig` manually.
2. Export `pub const Day: AOC.Day` with its day number and parts.
3. Implement each part as `fn ([]const u8, std.mem.Allocator) !Problem.Answer` and add embedded tests where
   available.

### Everybody Codes quests

1. Run `zig build new -- ec <event> quest <quest>`, where the event is a year such as `2026` or a story such
   as `story-4`.
2. Export `pub const Quest: EC.Quest` with its quest number and parts.
3. Implement the same solution function signature and add embedded tests where available.

The directory names identify the provider and set. AOC sets must be numeric years; EC sets must be numeric
years or use the `story-<number>` form. The generated registry passes every solution file in a set to that
provider, which derives the problem IDs, names, inputs, tests, and clients from the exported `Day` or `Quest`.

Finish by checking the build and running the new embedded tests:

```sh
zig build check
zig build run -- <platform> <event> <day-or-quest> test
```

To add another provider, create `providers/<name>/root.zig`. A provider exposes `templates` and
`getProblemsOfSet(set, files)`; it can keep any supporting models, clients, and template definitions beside
its root. The build discovers the provider automatically, and solutions placed under `solutions/<name>/<set>/`
become available to its registry.

## License

Licensed under the Apache License 2.0. See [LICENSE](LICENSE).
