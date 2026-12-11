const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT =
  \\acc = acc + 48 if acc < 460
  \\acc = 1538 - acc
  \\acc = 2109 - acc if acc > 1055
  \\acc = acc + 513
  \\acc = acc + -8 if acc > 1554
  \\acc = 3937 - acc
  \\acc = 4773 - acc if acc > 2385
  \\acc = acc + 1 if acc > 2380
  \\acc = 4765 - acc if acc < 2382
  \\acc = acc + -1 if acc < 2384
  \\acc = 4769 - acc if acc < 2385
  \\acc = acc + -359
  ;

const Instruction = struct {
  pub const Conditional = union (enum) {
    lt: isize,
    gt: isize,

    pub fn check(self: Conditional, acc: isize) bool {
      return switch (self) {
        .lt => |n| acc < n,
        .gt => |n| acc > n
      };
    }

    pub fn appliesTo(self: Conditional, interval: utils.Interval(isize)) ?utils.Interval(isize) {
      return switch (self) {
        .lt => |n| interval.lte(n - 1),
        .gt => |n| interval.gte(n + 1)
      };
    }

    pub fn doesntApplyTo(self: Conditional, interval: utils.Interval(isize)) ?utils.Interval(isize) {
      return switch (self) {
        .lt => |n| interval.gte(n),
        .gt => |n| interval.lte(n)
      };
    }
  };

  pub const Operation = union (enum) {
    add: isize,
    subtractFrom: isize,

    pub fn execute(self: Operation, acc: isize) isize {
      return switch (self) {
        .add => |n| acc + n,
        .subtractFrom => |n| n - acc
      };
    }

    pub fn executeBackwards(self: Operation, interval: utils.Interval(isize)) utils.Interval(isize) {
      return switch (self) {
        .add => |n| .make(interval.min - n, interval.max - n),
        .subtractFrom => |n| .make(n - interval.min, n - interval.max)
      };
    }
  };

  operation: Operation,
  conditional: ?Conditional,

  pub fn parse(source: []const u8) !Instruction {
    return .{
      .operation =
        if (utils.after(u8, source, "acc = acc + ")) |rest| .{ .add = try std.fmt.parseInt(isize, utils.before(u8, rest, " "), 10) }
        else if (utils.after(u8, source, "acc = ")) |rest| .{ .subtractFrom = try std.fmt.parseInt(isize, utils.before(u8, rest, " "), 10) }
        else unreachable,
      .conditional =
        if (utils.after(u8, source, " if acc > ")) |n| .{ .gt = try std.fmt.parseInt(isize, n, 10) }
        else if (utils.after(u8, source, " if acc < ")) |n| .{ .lt = try std.fmt.parseInt(isize, n, 10) }
        else null
    };
  }

  pub fn execute(self: Instruction, acc: isize) isize {
    if (self.conditional) |conditional| if (!conditional.check(acc)) return acc;
    return self.operation.execute(acc);
  }

  pub fn executeBackwards(self: Instruction, interval: utils.Interval(isize)) [2]?utils.Interval(isize) {
    const before = self.operation.executeBackwards(interval);
    if (self.conditional == null) return .{ before, null };

    return .{ self.conditional.?.appliesTo(before), self.conditional.?.doesntApplyTo(interval) };
  }
};

fn parseInstructions(input: []const u8, allocator: std.mem.Allocator) ![]const Instruction {
  var lines = std.mem.tokenizeAny(u8, input, "\r\n");

  const instructions = try allocator.alloc(Instruction, utils.countRemainingOfIterator(lines));
  errdefer allocator.free(instructions);

  var i: usize = 0;
  while (lines.next()) |line| : (i += 1) instructions[i] = try .parse(line);

  return instructions;
}

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const instructions = try parseInstructions(input, allocator);
  defer allocator.free(instructions);

  var acc: isize = 2026;
  for (instructions) |inst| acc = inst.execute(acc);
  
  return .{ .usize = @intCast(acc) };
}

fn part2(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const instructions = try parseInstructions(input, allocator);
  defer allocator.free(instructions);

  var ids: utils.Interval(isize).Set = .init(allocator);
  defer ids.deinit();

  var nextIds: utils.Interval(isize).Set = .init(allocator);
  defer nextIds.deinit();

  try ids.insert(.of(2026));

  var i: usize = instructions.len;
  while (i > 0 and ids.intervals.items.len > 0) {
    i -= 1;

    for (ids.intervals.items) |interval|
      for (instructions[i].executeBackwards(interval)) |nextInterval|
        if (nextInterval) |next|
          try nextIds.insert(next);

    std.mem.swap(utils.Interval(isize).Set, &ids, &nextIds);
    nextIds.intervals.clearRetainingCapacity();
  }
  
  return .{ .usize = @intCast(ids.count()) };
}

pub const Day: AOC.Day = .{
  .day = 11,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 3545 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 40 } } }
  }
};
