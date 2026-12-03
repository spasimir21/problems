const Problem = @import("./Problem.zig");

const utils = @import("utils");
const std = @import("std");

pub const Format = enum {
  JSON, CSV, ZON,

  pub fn inferFromFilename(filename: []const u8) ?Format {
    if (std.mem.endsWith(u8, filename, ".json")) return .JSON;
    if (std.mem.endsWith(u8, filename, ".csv")) return .CSV;
    if (std.mem.endsWith(u8, filename, ".zon")) return .ZON;
    return null;
  }
};

pub const ResultExport = struct {
  id: []const u8,
  name: []const u8,
  expected: ?Problem.Answer,
  result: union (enum) {
    answer: Problem.Answer,
    @"error": []const u8
  },
  durationNs: usize,
  peakHeapUsage: usize,
  status: Problem.Result.Status
};

pub const SummaryExport = struct {
  total: usize,
  correct: usize,
  incorrect: usize,
  unknown: usize,
  totalDurationNs: usize,
  peakHeapUsage: usize
};

pub const Export = struct {
  results: []const ResultExport,
  summary: SummaryExport
};

fn writeCSVAnswer(answer: Problem.Answer, writer: *std.Io.Writer) !void { 
  switch (answer) {
    .usize => |n| try writer.printInt(n, 10, .lower, .{}),
    .string => |s| try utils.CSV.writeString(s, writer)
  }
}

fn doCSVExport(results: []const ResultExport, writer: *std.Io.Writer) !void {
  try writer.writeAll(
    "\"ID\"," ++
    "\"Name\"," ++
    "\"Expected\"," ++
    "\"Result\"," ++
    "\"Status\"," ++
    "\"Duration (ns)\"," ++
    "\"Peak Heap Usage (bytes)\"\n"
  );

  for (results) |result| {
    try writer.print("{f},{f},", .{ utils.CSV.string(result.id), utils.CSV.string(result.name) });

    if (result.expected) |expected| try writeCSVAnswer(expected, writer);
    try writer.writeByte(',');

    switch (result.result) {
      .answer => |answer| try writeCSVAnswer(answer, writer),
      .@"error" => |err| {
        try writer.writeAll("\"error.");
        try utils.CSV.writeAsEscapedStringContent(err, writer);
        try writer.writeByte('"');
      }
    }
    try writer.writeByte(',');

    try writer.print("\"{t}\",{d},{d}\n", .{ result.status, result.durationNs, result.peakHeapUsage });
  }
}

pub fn doExport(
  results: []const Problem.Result,
  summary: Problem.Summary,
  format: Format,
  writer: *std.Io.Writer,
  allocator: std.mem.Allocator
) !void {
  const resultExports = try allocator.alloc(ResultExport, results.len);
  defer allocator.free(resultExports);

  for (results, 0..) |result, i| resultExports[i] = .{
    .id = result.problem.id,
    .name = result.problem.name,
    .expected = result.expected,
    .result =
      if (result.answer) |answer| .{ .answer = answer }
      else |err| .{ .@"error" = @errorName(err) },
    .durationNs = @intCast(result.duration.nanoseconds),
    .peakHeapUsage = result.peakHeapUsage,
    .status = result.status
  };

  const value: Export = .{
    .results = resultExports,
    .summary = .{
      .total = summary.total,
      .correct = summary.correct,
      .incorrect = summary.incorrect,
      .unknown = summary.unknown,
      .totalDurationNs = @intCast(summary.totalDuration.nanoseconds),
      .peakHeapUsage = summary.peakHeapUsage
    }
  };

  switch (format) {
    .JSON => {
      var json: std.json.Stringify = .{ .writer = writer };
      try json.write(value);
    },
    .ZON => try std.zon.stringify.serialize(value, .{}, writer),
    .CSV => try doCSVExport(value.results, writer)
  }
}
