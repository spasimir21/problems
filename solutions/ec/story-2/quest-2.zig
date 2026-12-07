const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  "GRBGGGBBBRRRRRRRR",
  "BBRGGRRGBBRGGBRGBBRRBRRRBGGRRRBGBGG"
};

const BOLTS_SEQUENCE = "RGB";

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var index: usize = 0;
  for (input, 0..) |color, j| {
    const bolt = BOLTS_SEQUENCE[index % BOLTS_SEQUENCE.len];
    if (bolt == color or j == input.len - 1) continue;
    index += 1;
  }
  
  return .{ .usize = index + 1 };
}

fn solveWithRepetitions(comptime repetitions: usize) Problem.Func {
  return struct {
    fn solve(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      std.debug.assert(repetitions % 2 == 0);

      var right: utils.Queue(u8) = try .init(input.len * (repetitions / 2), allocator);
      defer right.deinit(allocator);

      for (0..repetitions / 2) |_|
        for (input) |color|
          try right.push(color);

      var left = try right.clone(allocator);
      defer left.deinit(allocator);

      var shots: usize = 0;
      while (right.size > 0) : (shots += 1) {
        const bolt = BOLTS_SEQUENCE[shots % BOLTS_SEQUENCE.len];

        if (right.size == left.size and bolt == right.peek()) {
          _ = right.pop();
          _ = left.pop();
          continue;
        }

        _ = right.pop();
        if (right.size < left.size) try right.push(left.pop().?);
      }
      
      return .{ .usize = shots };
    }
  }.solve;
}

pub const Quest: EC.Quest = .{
  .quest = 2,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 7 } } },
    .{ .run = &solveWithRepetitions(100), .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 2955 } } },
    .{ .run = &solveWithRepetitions(100_000) }
  }
};
