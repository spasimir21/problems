const std = @import("std");

const common = @import("common");

const Problem = common.Problem;

pub const Format = enum {
  JSON,
  CSV,
  ZON,

  pub fn inferFromFilename(filename: []const u8) Format {
    return
      if (std.mem.endsWith(u8, filename, ".json")) .JSON
      else if (std.mem.endsWith(u8, filename, ".zon")) .ZON
      else .CSV;
  }
};

pub const ProblemExport = struct {
  id: []const u8,
  name: []const u8,
  expected: ?Problem.Answer,
  result: union (enum) {
    answer: Problem.Answer,
    @"error": []const u8
  },
  durationMs: usize,
  peakMemory: usize,
  status: Problem.Status
};

pub const Summary = struct {
  total: usize = 0,
  correct: usize = 0,
  incorrect: usize = 0,
  unknown: usize = 0,
  totalDurationMs: usize = 0,
  peakMemory: usize = 0
};

pub const Export = struct {
  problems: []const ProblemExport,
  summary: Summary,

  pub fn deinit(self: @This(), allocator: std.mem.Allocator) void {
    allocator.free(self.problems);
  }
};

fn prepareProblemsForExport(problems: []const Problem.WithResult, allocator: std.mem.Allocator) !Export {
  var problemExports: std.ArrayList(ProblemExport) = .empty;
  defer problemExports.deinit(allocator);

  var summary: Summary = .{};

  for (problems) |problem| {
    try problemExports.append(allocator, .{
      .id = problem.problem.id,
      .name = problem.problem.name,
      .expected = problem.result.expected,
      .result = if (problem.result.answer) |answer| .{ .answer = answer } else |err| .{ .@"error" = @errorName(err) },
      .durationMs = @intCast(problem.result.duration.toMilliseconds()),
      .peakMemory = problem.result.peakMemory,
      .status = problem.result.status
    });

    summary.total += 1;
    summary.totalDurationMs += @intCast(problem.result.duration.toMilliseconds());
    summary.peakMemory = @max(summary.peakMemory, problem.result.peakMemory);

    switch (problem.result.status) {
      .Correct => summary.correct += 1,
      .Incorrect => summary.incorrect += 1,
      .Unknown => summary.unknown += 1
    }
  }

  return .{
    .problems = try problemExports.toOwnedSlice(allocator),
    .summary = summary
  };
}

fn exportJSON(@"export": Export, writer: *std.Io.Writer) !void {
  var s: std.json.Stringify = .{ .writer = writer };
  try s.write(@"export");
}

fn exportZON(@"export": Export, writer: *std.Io.Writer) !void {
  try std.zon.stringify.serialize(@"export", .{}, writer);
}

fn writeAsEscapedCSVStringContent(value: []const u8, writer: *std.Io.Writer) !void {
  var quoteIt = std.mem.splitScalar(u8, value, '"');
  try writer.writeAll(quoteIt.first());

  while (quoteIt.next()) |part| {
    try writer.writeAll("\"\"");
    try writer.writeAll(part);
  }
}

fn writeCSVString(value: []const u8, writer: *std.Io.Writer) !void { 
  try writer.writeByte('"');
  try writeAsEscapedCSVStringContent(value, writer);
  try writer.writeByte('"');
}

fn csvString(value: []const u8) std.fmt.Alt([]const u8, writeCSVString) {
  return .{ .data = value };
}

fn exportCSV(@"export": Export, writer: *std.Io.Writer) !void {
  try writer.writeAll(
    "\"ID\"," ++
    "\"Name\"," ++
    "\"Expected\"," ++
    "\"Result\"," ++
    "\"Status\"," ++
    "\"Duration (ms)\"," ++
    "\"Peak Memory (bytes)\"\n"
  );

  for (@"export".problems) |problem| {
    try writer.print("{f},{f},", .{ csvString(problem.id), csvString(problem.name) });

    if (problem.expected) |expected| try writer.print("{f},", .{ expected })
    else try writer.writeByte(',');

    switch (problem.result) {
      .answer => |value| try writer.print("{f},", .{ value }),
      .@"error" => |err| {
        try writer.writeAll("\"error.");
        try writeAsEscapedCSVStringContent(err, writer);
        try writer.writeAll("\",");
      }
    }

    try writer.print("{t},{d},{d}\n", .{ problem.status, problem.durationMs, problem.peakMemory });
  }
}

pub fn doExport(problems: []const Problem.WithResult, writer: *std.Io.Writer, format: Format, allocator: std.mem.Allocator) !void {
  const @"export" = try prepareProblemsForExport(problems, allocator);
  defer @"export".deinit(allocator);

  switch (format) {
    .JSON => try exportJSON(@"export", writer),
    .ZON => try exportZON(@"export", writer),
    .CSV => try exportCSV(@"export", writer)
  }
}
