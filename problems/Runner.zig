const ExpectedAnswers = @import("./ExpectedAnswers.zig");
const Problem = @import("./Problem.zig");
const Secrets = @import("./Secrets.zig");
const Export = @import("./Export.zig");

pub const Host = @import("./Host.zig");

const utils = @import("utils");
const std = @import("std");

const Runner = @This();

pub const Event = union (enum) {
  StartInputFetching: *const Problem,
  StartAnswerSubmission: struct {
    problem: *const Problem,
    answer: Problem.Answer
  }
};

pub const Config = struct {
  safe: bool = false,
  fetchInput: bool = false,
  submitAnswer: bool = false,
  io: ?std.Io = null
};

allocator: std.mem.Allocator,
expected: ExpectedAnswers,
secrets: Secrets,
host: Host,

results: std.ArrayList(Problem.Result) = .empty,
summary: Problem.Summary = .{},

pub fn init(host: Host, allocator: std.mem.Allocator, env: ?*std.process.Environ.Map) Runner {
  return .{
    .allocator = allocator,
    .expected = .init(allocator),
    .secrets = .init(env, allocator),
    .host = host
  };
}

pub fn deinit(self: *Runner) void {
  self.expected.deinit();
  self.secrets.deinit();

  for (self.results.items) |result| result.deinit(self.allocator);
  self.results.deinit(self.allocator);
}

pub fn run(self: *Runner, problem: *const Problem, config: Config) !Problem.Result {
  const input = input: {
    if (problem.input == .embedded) break :input problem.input.embedded;
    if (try self.host.getInput(problem.input.external, self.allocator)) |i| break :input i;
    if (!config.fetchInput or problem.client == null or !problem.client.?.canFetchInput()) return error.MissingInput;

    try self.host.onEvent(.{ .StartInputFetching = problem });
    if (try problem.client.?.fetchInput(&self.secrets, config.io.?, self.allocator)) |i| {
      try self.host.storeInput(problem.input.external, i);
      break :input i;
    }

    return error.MissingInput;
  };

  defer if (problem.input == .external) self.allocator.free(input);

  var safeAllocator: std.heap.SafeAllocator = if (config.safe) .init(self.allocator, .{}) else undefined;

  var runAllocator: utils.TrackingAllocator = .{ .backingAllocator = if (config.safe) safeAllocator.allocator() else self.allocator };
  const startTime = self.host.getTimestamp();

  var answer = problem.func(input, runAllocator.allocator());

  const duration = startTime.durationTo(self.host.getTimestamp());
  const peakHeapUsage = runAllocator.peak;

  if (config.safe)
    if (answer) |value| {
      defer value.deinit(safeAllocator.allocator());
      answer = try value.clone(self.allocator);
    } else |_| {};

  errdefer if (answer) |value| value.deinit(self.allocator) else |_| {};

  if (config.safe)
    if (safeAllocator.deinit() > 0) return error.LeakedMemory;

  var expected = problem.expected orelse self.expected.get(problem.id);
  var status: Problem.Result.Status =
    if (answer) |a| (
      if (expected) |e| (
        if (a.equal(e)) .Correct
        else .Incorrect
      ) else .Unknown
    ) else |_| .Incorrect;

  if (answer) |a| {
    if (expected == null) try self.expected.put(problem.id, a, false);
  } else |_| {}

  if (status == .Unknown and config.submitAnswer and problem.client != null and problem.client.?.canSubmitAnswer()) {
    const certainAnswer = answer catch unreachable;

    try self.host.onEvent(.{ .StartAnswerSubmission = .{ .problem = problem, .answer = certainAnswer } });
    status = try problem.client.?.submitAnswer(certainAnswer, &self.secrets, config.io.?, self.allocator);
    if (status == .Correct) {
      expected = certainAnswer;
      try self.expected.put(problem.id, certainAnswer, true);
    }
  }

  const result: Problem.Result = .{
    .problem = problem,
    .answer = answer,
    .duration = duration,
    .peakHeapUsage = peakHeapUsage,
    .expected = expected,
    .status = status
  };

  try self.results.append(self.allocator, result);

  self.summary.total += 1;
  switch (status) {
    .Correct => self.summary.correct += 1,
    .Unknown => self.summary.unknown += 1,
    .Incorrect => self.summary.incorrect += 1
  }

  self.summary.totalDuration.nanoseconds += duration.nanoseconds;
  self.summary.peakHeapUsage = @max(self.summary.peakHeapUsage, peakHeapUsage);

  return result;
}

pub fn importSecretsFromDotEnv(self: *Runner, source: []const u8) !void {
  try self.secrets.importFromDotEnv(source);
}

pub fn importExpectedAnswers(self: *Runner, source: []const u8) !void {
  try self.expected.import(source);
}

pub fn exportExpectedAnswers(self: *Runner, writer: *std.Io.Writer) !void {
  try self.expected.doExport(writer);
}

pub fn doExport(self: *Runner, format: Export.Format, writer: *std.Io.Writer) !void {
  try Export.doExport(self.results.items, self.summary, format, writer, self.allocator);
}
