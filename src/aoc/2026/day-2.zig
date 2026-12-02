const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const AOC = common.AOC;

const TEST_INPUTS = .{ "vbgyor", "roygbvroygbvroygbv" };

const Color = enum (u8) {
  Red = 'r',
  Orange = 'o',
  Yellow = 'y',
  Green = 'g',
  Blue = 'b',
  Violet = 'v'
};

pub const Input = struct {
  source: []const u8,
  index: usize = 0,

  pub fn init(source: []const u8) Input {
    return .{ .source = std.mem.trim(u8, source, &std.ascii.whitespace) };
  }

  pub fn next(self: *Input) ?Color {
    if (self.index >= self.source.len) return null;
    const color: Color = @enumFromInt(self.source[self.index]);
    self.index += 1;
    return color;
  }
};

const PATTERN = [_]Color { .Red, .Orange, .Yellow, .Green, .Blue, .Violet };

fn distanceBetween(a: Color, b: Color) usize {
  const aIndex = std.mem.indexOfScalar(Color, &PATTERN, a).?;
  const bIndex = std.mem.indexOfScalar(Color, &PATTERN, b).?;
  return if (aIndex < bIndex) bIndex - aIndex else PATTERN.len - aIndex + bIndex;
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var input: Input = .init(rawInput);
  var distance: usize = 0;

  var currentColor: Color = .Red;
  while (input.next()) |color| : (currentColor = color) distance += distanceBetween(currentColor, color);

  return .{ .usize = distance };
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var input: Input = .init(rawInput);

  var moves: utils.EnumMap(Color, usize) = .init(0);
  while (input.next()) |color| moves.at(color).* += 1;

  var distance: usize = moves.get(.Red) * PATTERN.len;

  var currentColor: Color = .Red;
  var i: usize = PATTERN.len - 1;
  while (i > 0) : (i -= 1) {
    const color = PATTERN[i];
    const nMoves = moves.get(color);
    if (nMoves == 0) continue;

    distance += distanceBetween(currentColor, color) + PATTERN.len * (nMoves - 1);
    currentColor = color;
  }

  return .{ .usize = distance };
}

pub const problems = AOC.problemsForDay(.{
  .year = 2026,
  .day = 2,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 30 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 103 } } }
  }
});
