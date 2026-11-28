const std = @import("std");

const TrackingAllocator = @import("./TrackingAllocator.zig");
const utils = @import("./utils.zig");

const Problem = @This();

pub const Input = union (enum) {
  literal: []const u8,
  path: []const u8
};

pub const Answer = union (enum) {
  usize: usize,
  ownedString: []const u8,
  borrowedString: []const u8,

  pub fn deinit(self: Answer, allocator: std.mem.Allocator) void {
    if (self == .ownedString) allocator.free(self.ownedString);
  }

  pub fn asString(self: Answer, buffer: []u8) []const u8 {
    return switch (self) {
      .ownedString, .borrowedString => |s| s,
      .usize => |n| buffer[0..std.fmt.printInt(buffer, n, 10, .lower, .{})]
    };
  }

  pub fn equal(self: Answer, other: Answer) bool {
    var a: [32]u8 = undefined;
    var b: [32]u8 = undefined;
    return std.mem.eql(u8, self.asString(&a), other.asString(&b)); 
  }

  pub fn format(self: Answer, writer: *std.Io.Writer) !void {
    switch (self) {
      .usize => |v| try writer.print("{d}", .{ v }),
      .ownedString, .borrowedString => |v| try writer.writeAll(v)
    }
  }
};

pub const Func = *const fn([]const u8, std.mem.Allocator) anyerror!Answer;

pub const Client = struct {
  pub const VTable = struct {
    fetchInput: ?*const fn(*const anyopaque, *const std.StringHashMap([]const u8), std.Io, std.mem.Allocator) anyerror![]const u8 = null,
    submitAnswer: ?*const fn(*const anyopaque, Answer, *const std.StringHashMap([]const u8), std.Io, std.mem.Allocator) anyerror!Status = null
  };

  context: *const anyopaque,
  vtable: *const VTable
};

id: []const u8,
name: []const u8,
input: Input,
func: Func,
expected: ?Answer = null,
client: ?Client = null,

pub const GroupOptions = struct {
  groupId: ?[]const u8 = null,
  namePrefix: []const u8 = ""
};

fn totalProblemCount(comptime problemLists: anytype) usize {
  var count: usize = 0;
  for (0..@typeInfo(@TypeOf(problemLists)).@"struct".fields.len) |i| count += problemLists[i].len;
  return count;
}

pub fn group(comptime options: GroupOptions, comptime problemLists: anytype) [totalProblemCount(problemLists)]Problem {
  var problems: [totalProblemCount(problemLists)]Problem = undefined;

  var index: usize = 0;
  for (0..@typeInfo(@TypeOf(problemLists)).@"struct".fields.len) |problemListIndex|
    for (problemLists[problemListIndex]) |problem| {
      problems[index] = .{
        .id = 
          if (options.groupId) |groupId| groupId ++ ":" ++ problem.id
          else problem.id,
        .name = options.namePrefix ++ problem.name,
        .input = problem.input,
        .func = problem.func,
        .expected = problem.expected,
        .client = problem.client
      };

      index += 1;
    };

  return problems;
}

pub const Filter = struct {
  requiredTags: []const []const u8,
  forbiddenTags: []const []const u8,

  pub fn free(self: Filter, allocator: std.mem.Allocator) void {
    allocator.free(self.requiredTags);
    allocator.free(self.forbiddenTags);
  }
};

pub fn tags(self: Problem) std.mem.SplitIterator(u8, .scalar) {
  return std.mem.splitScalar(u8, self.id, ':');
}

pub fn testFilter(self: Problem, filter: Filter) bool {
  @setEvalBranchQuota(1_000_000);
  var tagsIt = self.tags();

  for (filter.requiredTags) |requiredTag|
    if (std.mem.eql(u8, self.id, requiredTag)) return true;

  for (filter.forbiddenTags) |forbiddenTag| {
    if (std.mem.eql(u8, self.id, forbiddenTag)) return false;

    tagsIt.reset();
    while (tagsIt.next()) |tag|
      if (std.mem.eql(u8, tag, forbiddenTag)) return false;
  }

  for (filter.requiredTags) |requiredTag| {
    tagsIt.reset();
    while (tagsIt.next()) |tag| {
      if (std.mem.eql(u8, tag, requiredTag)) break;
    } else return false;
  }

  return true;
}

pub const Status = enum { Correct, Incorrect, Unknown };

pub const Result = struct {
  answer: anyerror!Answer,
  expected: ?Answer,
  duration: std.Io.Duration,
  peakMemory: usize,
  status: Status,

  pub fn deinit(self: Result, allocator: std.mem.Allocator) void {
    if (self.answer) |answer| answer.deinit(allocator)
    else |_| {}
  }
};

pub const WithResult = struct {
  problem: *const Problem,
  result: Result,

  pub fn deinit(self: WithResult, allocator: std.mem.Allocator) void {
    self.result.deinit(allocator);
  }
};

fn fetchInput(
  self: Problem,
  inputsRoot: []const u8,
  secrets: *const std.StringHashMap([]const u8),
  pure: bool,
  stdout: *std.Io.Writer,
  io: std.Io,
  allocator: std.mem.Allocator
) !?[]const u8 {
  if (self.client == null or self.client.?.vtable.fetchInput == null) return null;

  try stdout.print("\x1b[34m[\x1b[5m*\x1b[25m] Fetching input for \x1b[1m{s}\x1b[22m...\x1b[0m\r", .{ self.name });
  try stdout.flush();

  const input = try self.client.?.vtable.fetchInput.?(self.client.?.context, secrets, io, allocator);

  if (!pure) {
    const cwd: std.Io.Dir = .cwd();

    const path = try std.fs.path.join(allocator, &.{ inputsRoot, self.input.path });
    defer allocator.free(path);

    if (std.fs.path.dirname(path)) |dirname| try cwd.createDirPath(io, dirname);

    try cwd.writeFile(io, .{ .sub_path = path, .data = input });
  }

  return input;
}

fn getInput(
  self: Problem,
  inputsRoot: []const u8,
  io: std.Io,
  allocator: std.mem.Allocator
) !?[]const u8 {
  if (self.input == .literal) return self.input.literal;

  const path = try std.fs.path.join(allocator, &.{ inputsRoot, self.input.path });
  defer allocator.free(path);

  return
    std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .unlimited) catch |err| switch (err) {
      error.FileNotFound => null,
      else => err
    };
}

fn submitAnswer(
  self: Problem,
  answer: Answer,
  secrets: *const std.StringHashMap([]const u8),
  stdout: *std.Io.Writer,
  io: std.Io,
  allocator: std.mem.Allocator
) !?Status {
  if (self.client == null or self.client.?.vtable.submitAnswer == null) return null;

  try stdout.print("\x1b[34m[\x1b[5m*\x1b[25m] Submitting \x1b[1m{f}\x1b[22m for \x1b[1m{s}\x1b[22m...\x1b[0m\r", .{ answer, self.name });
  try stdout.flush();

  return try self.client.?.vtable.submitAnswer.?(self.client.?.context, answer, secrets, io, allocator);
}

pub const RunOptions = struct {
  inputsRoot: []const u8,
  fetchInput: bool = false,
  submitAnswer: bool = false,
  pure: bool = false
};

pub fn run(
  self: Problem,
  options: RunOptions,
  answers: *std.StringHashMap(Answer),
  secrets: *const std.StringHashMap([]const u8),
  stdout: *std.Io.Writer,
  io: std.Io,
  allocator: std.mem.Allocator
) !Result {
  var input = try self.getInput(options.inputsRoot, io, allocator);
  if (input == null and options.fetchInput) input = try self.fetchInput(options.inputsRoot, secrets, options.pure, stdout, io, allocator);
  defer if (self.input == .path and input != null) allocator.free(input.?);

  var trackingAllocator: TrackingAllocator = .{ .backingAllocator = allocator };

  const startTime: std.Io.Timestamp = .now(io, .boot);
  const answer = if (input) |i| self.func(i, trackingAllocator.allocator()) else error.MissingInput;
  const duration = startTime.durationTo(.now(io, .boot));

  const expected = if (answers.get(self.id)) |e| e else self.expected;

  var status: Status =
    if (answer) |value|
      (if (expected) |e|
        (if (value.equal(e)) .Correct else .Incorrect)
        else .Unknown)
    else |_| .Incorrect;

  if (status == .Unknown and options.submitAnswer)
    if (try self.submitAnswer(answer catch unreachable, secrets, stdout, io, allocator)) |newStatus| {
      status = newStatus;
      if (newStatus == .Correct) try answers.put(self.id, answer catch unreachable);
    };

  try stdout.print("\x1b[1m{s}\x1b[0m: \x1b[33m{?f}\x1b[0m \x1b[2m(", .{ self.name, answer catch null });

  switch (status) {
    .Correct => try stdout.writeAll("\x1b[32mCorrect\x1b[39m"),
    .Incorrect => {
      if (answer) |_| {
        if (expected) |e| try stdout.print("\x1b[31mIncorrect: expected {f}\x1b[39m", .{ e })
        else try stdout.writeAll("\x1b[31mIncorrect\x1b[39m");
      } else |err| try stdout.print("\x1b[31mError: {t}\x1b[39m", .{ err });
    },
    .Unknown => try stdout.writeAll("\x1b[33mUnknown\x1b[39m"),
  }

  try stdout.print(
    ", {d}ms, {d:.2}mb)\x1b[0m\n",
    .{
      duration.toMilliseconds(),
      utils.asF64(trackingAllocator.peak) / 1_000_000
    }
  );

  try stdout.flush();

  return .{
    .answer = answer,
    .expected = expected,
    .duration = duration,
    .peakMemory = trackingAllocator.peak,
    .status = status
  };
}

fn comptimeFilterCount(comptime problems: anytype, comptime filter: Filter) usize {
  var count: usize = 0;
  for (problems) |problem| {
    if (problem.testFilter(filter)) count += 1;
  }
  return count;
}

pub fn comptimeFilter(comptime problems: anytype, comptime filter: Filter) [comptimeFilterCount(problems, filter)]Problem { 
  var filteredProblems: [comptimeFilterCount(problems, filter)]Problem = undefined;
  var index: usize = 0;
  for (problems) |problem| {
    if (!problem.testFilter(filter)) continue;
    filteredProblems[index] = problem;
    index += 1;
  }
  return filteredProblems;
}
