const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const AOC = common.AOC;

const TEST_INPUT =
  \\57
  \\57
  \\55
  \\57
  \\76
  \\78
  \\57
  \\45
  \\43
  \\78
  \\43
  \\76
  \\43
  \\78
  \\57
  \\45
  \\57
  \\76
  \\43
  \\43
  \\76
  ;

pub const Input = struct {
  lineIter: std.mem.TokenIterator(u8, .any),

  pub fn init(source: []const u8) Input {
    return .{ .lineIter = std.mem.tokenizeAny(u8, source, "\r\n") };
  }

  pub fn next(self: *Input) !?usize {
    const line = self.lineIter.next() orelse return null;
    return try std.fmt.parseUnsigned(usize, line, 10);
  }
};

fn solveFor(lessThan: fn (void, usize, usize) bool, topN: usize, maxId: usize) fn ([]const u8, std.mem.Allocator) anyerror!Problem.Answer {
  return struct {
    pub fn solve(rawInput: []const u8, _: std.mem.Allocator) !Problem.Answer {
      var input: Input = .init(rawInput);
  
      var ids: [maxId]usize = @splat(0);
      while (try input.next()) |id| ids[id - 1] += 1;

      var top: [topN]?usize = @splat(null);
      for (ids, 1..) |count, id| {
        if (count == 0) continue;

        var candidateIndex: ?usize = null;
        for (top, 0..) |topId, i| {
          if (topId == null) {
            candidateIndex = i;
            break;
          }

          if (!lessThan({}, count, ids[topId.? - 1])) continue;

          if (
            candidateIndex == null or
            lessThan({}, ids[top[candidateIndex.?].? - 1], ids[topId.? - 1])
          )
            candidateIndex = i;
        }

        if (candidateIndex) |i| top[i] = id;
      }

      var result: usize = 1;
      for (top) |id| result *= id.?;

      return .{ .usize = result };
    }
  }.solve;
}

pub const problems = AOC.problemsForDay(.{
  .year = 2026,
  .day = 1,
  .parts = &.{
    .{ .run = &solveFor(std.sort.desc(usize), 3, 1000), .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 186276 } } },
    .{ .run = &solveFor(std.sort.asc(usize), 3, 1000), .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 193050 } } }
  }
});
