const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\rgbrgbrgbr
  \\?rv
  \\o??v???y
  \\??bg?v??
  \\??b?????
  \\???
  ,
  \\rro??
  \\?g
  \\?g???
  \\??r?????
  \\??g?
  \\??
  \\yy?v?o
  \\???v
  \\b?g??
  \\?y??v?or
  \\????r?o
  \\??
  \\?????
  \\?r??v?r
};

pub const Input = struct {
  lineIt: std.mem.TokenIterator(u8, .any),

  pub fn init(source: []const u8) Input {
    return .{ .lineIt = std.mem.tokenizeAny(u8, source, "\r\n") };
  }

  pub fn next(self: *Input) ?[]const u8 {
    return self.lineIt.next();
  }

  pub fn collect(self: *Input, allocator: std.mem.Allocator) ![]const u8 {
    var all: std.ArrayList(u8) = .empty;
    defer all.deinit(allocator);

    while (self.next()) |line| try all.appendSlice(allocator, line);

    return all.toOwnedSlice(allocator);
  }
};

fn getFewestInstructionsForPattern(pattern: []const u8) usize {
  length: for (1..pattern.len) |length| {
    for (0..length) |phase| {
      var value: ?u8 = null;
      var i: usize = phase;

      while (i < pattern.len) : (i += length) {
        if (pattern[i] == '?' or pattern[i] == value) continue;

        if (value == null) {
          value = pattern[i];
          continue;
        }

        continue :length;
      }
    }

    return length;
  }

  return pattern.len;
}

fn part1(rawInput: []const u8, _: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput);

  var result: usize = 0;
  while (input.next()) |pattern| result += getFewestInstructionsForPattern(pattern);
  
  return .{ .usize = result };
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput);

  const all = try input.collect(allocator);
  defer allocator.free(all);
  
  return .{ .usize = getFewestInstructionsForPattern(all) };
}

pub const Day: AOC.Day = .{
  .day = 4,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 16 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 16 } } }
  }
};
