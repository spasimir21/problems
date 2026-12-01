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

const Entry = struct {
  id: usize,
  count: usize,

  pub fn lessThan(_: void, a: Entry, b: Entry) bool {
    return a.count < b.count;
  }

  pub fn greaterThan(_: void, a: Entry, b: Entry) bool {
    return a.count > b.count;
  }
};

fn solveFor(compare: fn (void, Entry, Entry) bool, topN: usize) fn ([]const u8, std.mem.Allocator) anyerror!Problem.Answer {
  return struct {
    pub fn solve(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      var input: Input = .init(rawInput);
  
      var ids: std.AutoHashMap(usize, usize) = .init(allocator);
      defer ids.deinit();

      while (try input.next()) |id| {
        const entry = try ids.getOrPutValue(id, 0);
        entry.value_ptr.* += 1;
      }

      var entries: std.ArrayList(Entry) = .empty;
      defer entries.deinit(allocator);

      var it = ids.iterator();
      while (it.next()) |entry| try entries.append(allocator, .{ .id = entry.key_ptr.*, .count = entry.value_ptr.* });

      std.mem.sort(Entry, entries.items, {}, compare);

      var result: usize = 1;
      for (0..topN) |i| result *= entries.items[i].id;

      return .{ .usize = result };
    }
  }.solve;
}

pub const problems = AOC.problemsForDay(.{
  .year = 2026,
  .day = 1,
  .parts = &.{
    .{ .run = &solveFor(Entry.greaterThan, 3), .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 186276 } } },
    .{ .run = &solveFor(Entry.lessThan, 3), .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 193050 } } }
  }
});
