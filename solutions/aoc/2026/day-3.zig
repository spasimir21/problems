const Problem = @import("problems").Problem;
const utils = @import("utils");
const AOC = @import("providers").aoc;
const std = @import("std");

const TEST_INPUTS = .{
  \\#.#.#
  \\.....
  \\#.#.#
  \\.....
  \\#.#.#
  ,
  \\#######
  \\#######
  \\#######
  \\#######
  \\#######
  \\#######
  \\#######
};

pub const Input = struct {
  rows: []const []const u8,
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var lines = std.mem.tokenizeAny(u8, source, "\r\n");
    
    var count: usize = 0;
    while (lines.next()) |_| count += 1;

    const rows = try allocator.alloc([]const u8, count);
    lines.reset();
    count = 0;
    while (lines.next()) |line| : (count += 1) rows[count] = line;

    return .{ .rows = rows, .allocator = allocator };
  }

  pub fn deinit(self: *Input) void {
    self.allocator.free(self.rows);
  }
};

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const grid = input.rows;

  var result: usize = 0;
  for (grid, 0..) |row, y|
    for (row, 0..) |cell, x| {
      if (cell != '#') continue;

      for (1..@min(row.len - x, grid.len - y)) |i| {
        if (
          grid[y + i][x + i] != '#' or
          grid[y][x + i] != '#' or
          grid[y + i][x] != '#'
        ) continue;

        result += 1;
      }
    };

  return .{ .usize = result };
}

fn checkCorner(x: usize, y: usize, dx: isize, dy: isize, grid: []const []const u8) bool {
  return grid[@intCast(utils.asSigned(y) + dy)][@intCast(utils.asSigned(x) + dx)] == '#';
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const grid = input.rows;

  var result: usize = 0;
  for (grid, 0..) |row, y|
    for (row, 0..) |cell, x| {
      if (cell != '#') continue;

      for (1..row.len - x) |udx| {
        for (0..@min(x + 1, grid.len - y -| udx)) |udy| {
          const dx: isize = @intCast(udx);
          const dy: isize = @intCast(udy);

          if (!checkCorner(x, y, dx, dy, grid)) continue;
          if (!checkCorner(x, y, dx - dy, dy + dx, grid)) continue;
          if (!checkCorner(x, y, -dy, dx, grid)) continue;

          result += 1;
        }
      }
    };

  return .{ .usize = result };
}

pub const Day: AOC.Day = .{
  .day = 3,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 5 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 196 } } }
  }
};
