const solutions = @import("solutions");
const problems = @import("problems");
const config = @import("config");
const utils = @import("utils");
const std = @import("std");

const allProblems = (problems.Problem.Filter {
  .forbiddenTags = config.forbiddenTags,
  .requiredTags = config.requiredTags
}).atComptime(solutions.problems);

const CLI = utils.CLI.ArgumentParser(config.name, "[...tags] [...!tags]", &.{
  .{
    .name = "help",
    .kind = .Flag,
    .shortName = "h",
    .description = "Displays this help screen."
  },
  .{
    .name = "list",
    .kind = .Flag,
    .shortName = "l",
    .description = "Lists all available problems and tags."
  },
  .{
    .name = "fetch-inputs",
    .kind = .Flag,
    .shortName = "f",
    .description = "Fetches the needed inputs before running the problems."
  },
  .{
    .name = "submit",
    .kind = .Flag,
    .shortName = "s",
    .description = "Automatically submits the results of problems without a currently known answer."
  },
  .{
    .name = "secrets",
    .kind = .Value,
    .description = "The path of a .env file with secrets for fetching inputs and submitting answers.",
    .default = ".env"
  },
  .{
    .name = "inputs-root",
    .kind = .Value,
    .description = "The root directory of all problem inputs.",
    .default = "./inputs"
  },
  .{
    .name = "expected",
    .kind = .Value,
    .description = "A YAML-like file with expected problem answers.",
    .default = "./expected.yml"
  },
  .{
    .name = "export",
    .kind = .Value,
    .description = "JSON, CSV, or ZON file in which to export the results and summary."
  },
  .{
    .name = "pure",
    .kind = .Flag,
    .shortName = "p",
    .description = "Stops the modification of all files (inputs, expected answers and exports)."
  },
  .{
    .name = "no-ansi",
    .kind = .Flag,
    .description = "Stops the output from containing ANSI escape sequences."
  },
  .{
    .name = "count",
    .shortName = "c",
    .kind = .Flag,
    .description = "Print only the number of problems that match the given filter."
  }
});

fn listProblemsAndTags(stdout: *std.Io.Writer, allocator: std.mem.Allocator) !void {
  try stdout.print("Problems ({d}):\n", .{ allProblems.len });
  for (allProblems) |problem| try stdout.print("  - {s}\n", .{ problem.id });

  var tagsSet: std.StringHashMap(void) = .init(allocator);
  defer tagsSet.deinit();

  for (allProblems) |problem| {
    var tags = problem.tagsIterator();
    while (tags.next()) |tag| try tagsSet.put(tag, {});
  }

  const tags: [][]const u8 = try allocator.alloc([]const u8, tagsSet.count());
  defer allocator.free(tags);

  var tagIt = tagsSet.keyIterator();
  var index: usize = 0;
  while (tagIt.next()) |tag| : (index += 1) tags[index] = tag.*;

  std.mem.sort([]const u8, tags, {}, utils.ascAlphabetical);

  try stdout.print("\nTags ({d}):\n", .{ tags.len });
  for (tags) |tag| try stdout.print("  - {s}\n", .{ tag });

  try stdout.flush();
}

fn countProblems(filter: problems.Problem.Filter, stdout: *std.Io.Writer) !void {
  try stdout.print("{d}\n", .{ filter.count(allProblems) });
  try stdout.flush();
}

const RunnerHost = struct {
  stdout: *std.Io.Writer,
  ansi: *const utils.ANSI.Formatter,
  dir: std.Io.Dir,
  io: std.Io,
  inputsRoot: []const u8,
  pure: bool,
  allocator: std.mem.Allocator,

  pub fn host(self: *RunnerHost) problems.Runner.Host {
    return .{
      .ptr = self,
      .vtable = &.{
        .getInput = &getInput,
        .storeInput = &storeInput,
        .getTimestamp = &getTimestamp,
        .onEvent = &onEvent
      }
    };
  }

  pub fn getInput(selfOpaque: *anyopaque, id: []const u8, allocator: std.mem.Allocator) !?[]const u8 {
    const self: *RunnerHost = @ptrCast(@alignCast(selfOpaque));

    const filename = try std.mem.concat(self.allocator, u8, &.{ id, ".txt" });
    defer self.allocator.free(filename);

    const path = try std.fs.path.join(self.allocator, &.{ self.inputsRoot, filename });
    defer self.allocator.free(path);

    return self.dir.readFileAlloc(self.io, path, allocator, .unlimited) catch |err| switch (err) {
      error.FileNotFound => null,
      else => err
    };
  }

  pub fn storeInput(selfOpaque: *anyopaque, id: []const u8, input: []const u8) !void {
    const self: *RunnerHost = @ptrCast(@alignCast(selfOpaque));
    if (self.pure) return;

    const filename = try std.mem.concat(self.allocator, u8, &.{ id, ".txt" });
    defer self.allocator.free(filename);

    const path = try std.fs.path.join(self.allocator, &.{ self.inputsRoot, filename });
    defer self.allocator.free(path);

    if (std.fs.path.dirname(path)) |dirname| try self.dir.createDirPath(self.io, dirname);

    try self.dir.writeFile(self.io, .{ .sub_path = path, .data = input });
  }

  pub fn getTimestamp(selfOpaque: *anyopaque) std.Io.Timestamp {
    const self: *RunnerHost = @ptrCast(@alignCast(selfOpaque));
    return .now(self.io, .real);
  }

  pub fn onEvent(selfOpaque: *anyopaque, event: problems.Runner.Event) !void {
    const self: *RunnerHost = @ptrCast(@alignCast(selfOpaque));
    
    switch (event) {
      .StartInputFetching => |problem|
        try self.stdout.print(
          "{f}\r",
          .{
            self.ansi.format(
              "[{f}] Fetching input for {f}...",
              .{
                self.ansi.format("*", .{}, &.{ .Blinking }),
                self.ansi.format("{s}", .{ problem.name }, &.{ .Bold })
              },
              &.{ .Blue }
            )
          }
        ),
      .StartAnswerSubmission => |submission|
        try self.stdout.print(
          "{f}\r",
          .{
            self.ansi.format(
              "[{f}] Submitting {f} for {f}...",
              .{
                self.ansi.format("*", .{}, &.{ .Blinking }),
                self.ansi.format("{f}", .{ submission.answer }, &.{ .Bold }),
                self.ansi.format("{s}", .{ submission.problem.name }, &.{ .Bold })
              },
              &.{ .Blue }
            )
          }
        )
    }

    try self.stdout.flush();
  }
};

fn durationToMs(duration: std.Io.Duration) f64 {
  return utils.asF64(duration.toMicroseconds()) / 1_000;
}

fn bytesToMb(bytes: usize) f64 {
  return utils.asF64(bytes) / 1_000_000;
}

fn formatStatus(
  result: problems.Problem.Result,
  writer: *std.Io.Writer
) !void {
  try writer.print("{t}", .{ result.status });
  if (result.status == .Incorrect and result.expected != null) try writer.print(": expected {f}", .{ result.expected.? });
}

pub fn main(init: std.process.Init) !void {
  var stderr: utils.File.Writer(4096) = .create(.stderr(), init.io);
  defer stderr.flush() catch {};
  stderr.begin();

  var stdout: utils.File.Writer(4096) = .create(.stdout(), init.io);
  defer stdout.flush() catch {};
  stdout.begin();

  var args: CLI.Arguments = try CLI.parseArguments(init.minimal.args, init.gpa);
  defer CLI.deinitArguments(&args);

  const ansi: utils.ANSI.Formatter = .{ .ANSI = config.ansi and !args.@"no-ansi" };

  for (args.warnings) |warning|
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Warning] {f}", .{ warning }, &.{ .Yellow })
    });

  try stderr.writer().flush();

  if (args.help) {
    try stdout.writer().writeAll(CLI.HELP_MESSAGE);
    return;
  }

  if (args.list) {
    try listProblemsAndTags(stdout.writer(), init.gpa);
    return;
  }

  const filter: problems.Problem.Filter = try .fromTags(args.positional, init.gpa);
  defer filter.deinit();

  if (args.count) {
    try countProblems(filter, stdout.writer());
    return;
  }

  const cwd: std.Io.Dir = .cwd();

  var host: RunnerHost = .{
    .stdout = stdout.writer(),
    .ansi = &ansi,
    .io = init.io,
    .dir = cwd,
    .inputsRoot = args.@"inputs-root",
    .pure = args.pure,
    .allocator = init.gpa
  };

  var runner: problems.Runner = .init(host.host(), init.gpa, init.environ_map);
  defer runner.deinit();

  secrets: {
    const dotEnvSource = cwd.readFileAlloc(init.io, args.secrets, init.gpa, .unlimited) catch |err| switch (err) {
      error.FileNotFound => break :secrets,
      else => return err
    };
    defer init.gpa.free(dotEnvSource);

    try runner.importSecretsFromDotEnv(dotEnvSource);
  }

  expected: {
    const expectedSource = cwd.readFileAlloc(init.io, args.expected, init.gpa, .unlimited) catch |err| switch (err) {
      error.FileNotFound => break :expected,
      else => return err
    };
    defer init.gpa.free(expectedSource);

    try runner.importExpectedAnswers(expectedSource);
  }

  var errors: usize = 0;

  var it = filter.iterator(allProblems);
  while (it.next()) |problem|
    if (runner.run(problem, .{
      .safe = @import("builtin").mode.runtimeSafety(),
      .fetchInput = args.@"fetch-inputs",
      .submitAnswer = args.submit,
      .io = init.io
    })) |result| {
      try stdout.writer().print("{f}: ", .{ ansi.format("{s}", .{ problem.name }, &.{ .Bold }) } );

      if (result.answer) |answer| try stdout.writer().print("{f} ", .{ ansi.format("{f}", .{ answer }, &.{ .Yellow }) })
      else |err| try stdout.writer().print("{f} ", .{ ansi.format("error.{t}", .{ err }, &.{ .Red }) });

      const statusModes = [_]utils.ANSI.Mode {
        switch (result.status) {
          .Correct => .BrightGreen,
          .Incorrect => .Red,
          .Unknown => .Yellow
        }
      };

      try stdout.writer().print(
        "{f}\n",
        .{
          ansi.format("({f}, {d:.3} ms, {d:.2} mb)", .{
            ansi.format("{f}", .{ std.fmt.Alt(problems.Problem.Result, formatStatus) { .data = result } }, &statusModes),
            durationToMs(result.duration),
            bytesToMb(result.peakHeapUsage)
          }, &.{ .Dim })
        }
      );

      try stdout.writer().flush();
    } else |err| {
      errors += 1;

      try stderr.writer().print("{f}\n", .{
          ansi.format("[Error] Encountered an error while running {s}: {t}", .{ problem.name, err }, &.{ .Red })
        });

      try stderr.writer().flush();
    };

  try stdout.writer().print(
    "{f} {f} problems ran: {f}, {f}, {f}, {f}, {f}\n",
    .{
      ansi.format("{s}", .{ if (runner.summary.total == allProblems.len) "All" else "Only" }, &.{ .Italic }),
      ansi.format("{d}/{d}", .{ runner.summary.total, allProblems.len }, &.{ .Bold }),
      ansi.format(
        "{d} correct",
        .{ runner.summary.correct },
        ([_]utils.ANSI.Mode { .BrightGreen, .Dim })[0..if (runner.summary.correct == 0) 2 else 1]
      ),
      ansi.format(
        "{d} incorrect",
        .{ runner.summary.incorrect },
        ([_]utils.ANSI.Mode { .Red, .Dim })[0..if (runner.summary.incorrect == 0) 2 else 1]
      ),
      ansi.format(
        "{d} unknown",
        .{ runner.summary.unknown },
        ([_]utils.ANSI.Mode { .Yellow, .Dim })[0..if (runner.summary.unknown == 0) 2 else 1]
      ),
      ansi.format("in {d:.3} ms", .{ durationToMs(runner.summary.totalDuration) }, &.{ .Dim }),
      ansi.format("with {d:.2} mb peak heap usage", .{ bytesToMb(runner.summary.peakHeapUsage) }, &.{ .Dim })
    }
  );

  if (!args.pure) {
    {
      var expected: utils.File.Writer(4096) = .create(
        try cwd.createFile(init.io, args.expected, .{}),
        init.io
      );

      expected.begin();
      defer expected.finish();

      try runner.exportExpectedAnswers(expected.writer());
    }

    if (args.@"export") |exportPath| {
      var exported: utils.File.Writer(4096) = .create(
        try cwd.createFile(init.io, exportPath, .{}),
        init.io
      );

      exported.begin();
      defer exported.finish();

      try runner.doExport(
        problems.Export.Format.inferFromFilename(exportPath) orelse .CSV,
        exported.writer()
      );
    }
  }

  if (runner.summary.total == 0)
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Warning] No problems were executed!", .{}, &.{ .Yellow })
    });

  if (errors > 0)
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Warning] Ran into {d} error(s)!", .{ errors }, &.{ .Yellow })
    });
}
