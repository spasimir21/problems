const std = @import("std");

const TrackingAllocator = @import("./TrackingAllocator.zig");
const utils = @import("./utils.zig");

const Problem = @This();

pub const Input = union (enum) {
  literal: []const u8,
  path: []const u8
};

pub const Func = *const fn([]const u8, std.mem.Allocator) anyerror!usize;

pub const FetchFunc = *const fn(*const anyopaque, *const std.StringHashMap([]const u8), std.Io, std.mem.Allocator) anyerror![]const u8;

pub const Fetch = struct {
  context: *const anyopaque,
  func: FetchFunc
};

id: []const u8,
name: []const u8,
input: Input,
func: Func,
expected: ?usize = null,
fetch: ?Fetch = null,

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
        .fetch = problem.fetch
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
  result: anyerror!usize,
  expected: ?usize,
  duration: std.Io.Duration,
  peakMemory: usize,
  status: Status
};

pub const WithResult = struct { problem: *const Problem, result: Result };

fn getInput(
  input: Input,
  inputsRoot: []const u8,
  io: std.Io,
  allocator: std.mem.Allocator
) ![]const u8 {
  if (input == .literal) return input.literal;

  const path = try std.fs.path.join(allocator, &.{ inputsRoot, input.path });
  defer allocator.free(path);

  return std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .unlimited);
}

pub fn run(
  self: Problem,
  inputsRoot: []const u8,
  externalExpected: ?usize,
  stdout: *std.Io.Writer,
  io: std.Io,
  allocator: std.mem.Allocator
) !Result {
  const input = getInput(self.input, inputsRoot, io, allocator) catch |err| switch (err) {
    error.FileNotFound => null,
    else => return err
  };

  defer if (self.input == .path and input != null) allocator.free(input.?);

  var trackingAllocator: TrackingAllocator = .{ .backingAllocator = allocator };

  const startTime: std.Io.Timestamp = .now(io, .boot);
  const result = if (input) |i| self.func(i, trackingAllocator.allocator()) else error.MissingInput;
  const duration = startTime.durationTo(.now(io, .boot));

  const expected = if (externalExpected) |e| e else self.expected;

  const status: Status =
    if (result) |value|
      (if (expected) |e|
        (if (value == e) .Correct else .Incorrect)
        else .Unknown)
    else |_| .Incorrect;

  try stdout.print("\x1b[1m{s}\x1b[0m: \x1b[33m{?d}\x1b[0m \x1b[2m(", .{ self.name, result catch null });

  switch (status) {
    .Correct => try stdout.writeAll("\x1b[32mCorrect\x1b[39m"),
    .Incorrect => {
      if (result) |_| try stdout.print("\x1b[31mIncorrect: expected {d}\x1b[39m", .{ expected.? })
      else |err| try stdout.print("\x1b[31mError: {t}\x1b[39m", .{ err });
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
    .result = result,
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
