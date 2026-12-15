pub const Client = @import("./Client.zig");

const std = @import("std");

const Problem = @This();

pub const Input = union (enum) {
  external: []const u8,
  embedded: []const u8
};

pub const Answer = union (enum) {
  usize: usize,
  string: []const u8,

  pub fn parse(value: []const u8, allocator: std.mem.Allocator) !Answer {
    return
      if (std.fmt.parseUnsigned(usize, value, 10)) |n| .{ .usize = n }
      else |_| .fromString(value, allocator);
  }

  pub fn fromString(string: []const u8, allocator: std.mem.Allocator) !Answer {
    return .{ .string = try allocator.dupe(u8, string) };
  }

  pub fn equal(self: Answer, other: Answer) bool {
    switch (self) {
      .usize => |s| switch (other) {
        .usize => |o| return s == o,
        .string => |o| return s == (std.fmt.parseUnsigned(usize, o, 10) catch return false)
      },
      .string => |s| switch (other) {
        .usize => |o| return o == (std.fmt.parseUnsigned(usize, s, 10) catch return false),
        .string => |o| return std.mem.eql(u8, s, o)
      }
    }
  }

  pub fn format(self: Answer, writer: *std.Io.Writer) !void {
    switch (self) {
      .string => |s| try writer.writeAll(s),
      .usize => |n| try writer.printInt(n, 10, .lower, .{})
    }
  }

  pub fn clone(self: Answer, allocator: std.mem.Allocator) !Answer {
    return switch (self) {
      .string => |s| try fromString(s, allocator),
      .usize => |n| .{ .usize = n }
    };
  }

  pub fn deinit(self: Answer, allocator: std.mem.Allocator) void {
    switch (self) {
      .string => |s| allocator.free(s),
      else => {}
    }
  }
};

pub const Func = fn ([]const u8, std.mem.Allocator) anyerror!Answer;

id: []const u8,
name: []const u8,
input: Input,
expected: ?Answer = null,
func: *const Func,
client: ?Client = null,

pub const Result = struct {
  pub const Status = enum { Correct, Incorrect, Unknown };

  problem: *const Problem,
  answer: anyerror!Answer,
  expected: ?Answer,
  status: Status,
  duration: std.Io.Duration,
  peakHeapUsage: usize,

  pub fn deinit(self: Result, allocator: std.mem.Allocator) void {
    if (self.answer) |answer| answer.deinit(allocator)
    else |_| {}
  }
};

pub const Summary = struct {
  total: usize = 0,
  correct: usize = 0,
  incorrect: usize = 0,
  unknown: usize = 0,

  totalDuration: std.Io.Duration = .fromNanoseconds(0),
  peakHeapUsage: usize = 0
};

pub const Filter = struct {
  requiredTags: []const []const u8,
  forbiddenTags: []const []const u8,
  arena: ?std.heap.ArenaAllocator = null,

  pub fn atComptime(self: Filter, problems: []const Problem) []const Problem {
    @setEvalBranchQuota(1_000_000);

    var filtered: []const Problem = &.{};
    for (problems) |problem| {
      if (problem.testFilter(self)) filtered = filtered ++ &[_]Problem { problem };
    }
    return filtered;
  }

  pub fn count(self: Filter, problems: []const Problem) usize {
    var n: usize = 0;
    for (problems) |problem| {
      if (problem.testFilter(self)) n += 1;
    }
    return n;
  }

  pub fn fromTags(tags: []const []const u8, allocator: std.mem.Allocator) !Filter {
    var arena: std.heap.ArenaAllocator = .init(allocator);
    errdefer arena.deinit();

    const arenaAllocator = arena.allocator();

    var forbidden: usize = 0;
    var required: usize = 0;
    for (tags) |tag| {
      if (std.mem.startsWith(u8, tag, "!")) forbidden += 1
      else required += 1;
    }

    const forbiddenTags = try arenaAllocator.alloc([]const u8, forbidden);
    const requiredTags = try arenaAllocator.alloc([]const u8, required);

    forbidden = 0;
    required = 0;
    for (tags) |tag|
      if (std.mem.startsWith(u8, tag, "!")) {
        forbiddenTags[forbidden] = try arenaAllocator.dupe(u8, tag[1..]);
        forbidden += 1;
      } else {
        requiredTags[required] = try arenaAllocator.dupe(u8, tag);
        required += 1;
      };

    return .{
      .forbiddenTags = forbiddenTags,
      .requiredTags = requiredTags,
      .arena = arena
    };
  }

  pub fn deinit(self: Filter) void {
    if (self.arena) |arena| arena.deinit();
  }

  pub const Iterator = struct {
    problems: []const Problem,
    filter: Filter,
    index: usize = 0,

    pub fn next(self: *Iterator) ?*const Problem {
      while (self.index < self.problems.len) {
        const problem = &self.problems[self.index];
        self.index += 1;

        if (problem.testFilter(self.filter)) return problem;
      }

      return null;
    }

    pub fn reset(self: *Iterator) void {
      self.index = 0;
    }
  };

  pub fn iterator(self: Filter, problems: []const Problem) Iterator {
    return .{ .problems = problems, .filter = self };
  }
};

pub fn tagsIterator(self: *const Problem) std.mem.SplitIterator(u8, .scalar) {
  return std.mem.splitScalar(u8, self.id, ':');
}

pub fn hasTag(self: *const Problem, tag: []const u8) bool {
  const index = std.mem.indexOf(u8, self.id, tag) orelse return false;

  return
    (
      index == 0 or
      self.id[index - 1] == ':'
    ) and
    (
      index + tag.len == self.id.len or
      self.id[index + tag.len] == ':'
    );
}

pub fn testFilter(self: *const Problem, filter: Filter) bool {
  for (filter.requiredTags) |tag| {
    if (std.mem.eql(u8, self.id, tag)) return true;
    if (!self.hasTag(tag)) return false;
  }

  for (filter.forbiddenTags) |tag| if (self.hasTag(tag)) return false;

  return true;
}
