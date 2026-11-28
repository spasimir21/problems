const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUT =
  \\width=30
  \\height=10
  \\horizontal-offsets=10011
  \\vertical-offsets=11011
  ;

const Input = struct {
  width: usize,
  height: usize,
  horizontalOffsets: []const u8,
  verticalOffsets: []const u8,

  pub fn init(source: []const u8) !Input {
    var lineIt = std.mem.tokenizeAny(u8, source, "\r\n");

    return .{
      .width = try std.fmt.parseUnsigned(usize, getPropertyValue(lineIt.next().?), 10),
      .height = try std.fmt.parseUnsigned(usize, getPropertyValue(lineIt.next().?), 10),
      .horizontalOffsets = getPropertyValue(lineIt.next().?),
      .verticalOffsets = getPropertyValue(lineIt.next().?)
    };
  }

  fn getPropertyValue(line: []const u8) []const u8 {
    return line[std.mem.findScalar(u8, line, '=').? + 1..];
  }
};

const Color = enum {
  Green, Yellow,
  
  pub fn opposite(self: Color) Color {
    return switch (self) {
      .Green => .Yellow,
      .Yellow => .Green
    };
  }
};

const Cell = struct {
  color: Color = .Green,
  isolated: bool = false
};

const Pattern = struct {
  cells: utils.Matrix(Cell),
  allocator: std.mem.Allocator,

  pub fn create(horizontalOffsets: []const u8, verticalOffsets: []const u8, allocator: std.mem.Allocator) !Pattern {
    const cells: utils.Matrix(Cell) = try .init(verticalOffsets.len * 2, horizontalOffsets.len * 2, .{}, allocator);
    errdefer cells.deinit(allocator);

    for (0..cells.width) |x|
      for (0..cells.height) |y| {
        const cell = cells.at(x, y);

        const horizontalOffsetTop = horizontalOffsets[y % horizontalOffsets.len] - '0';
        const horizontalOffsetBottom = horizontalOffsets[(y + 1) % horizontalOffsets.len] - '0';
        const verticalOffsetLeft = verticalOffsets[x % verticalOffsets.len] - '0';
        const verticalOffsetRight = verticalOffsets[(x + 1) % verticalOffsets.len] - '0';

        cell.isolated =
          x % 2 == horizontalOffsetTop and
          x % 2 == horizontalOffsetBottom and
          y % 2 == verticalOffsetLeft and
          y % 2 == verticalOffsetRight;

        if (y < cells.height - 1) cells.at(x, y + 1).color = if (x % 2 == horizontalOffsetBottom) cell.color.opposite() else cell.color;
        if (x < cells.width - 1) cells.at(x + 1, y).color = if (y % 2 == verticalOffsetRight) cell.color.opposite() else cell.color;
      };

    return .{ .cells = cells, .allocator = allocator };
  }

  pub fn display(self: Pattern) void {
    for (0..self.cells.height) |y| {
      for (0..self.cells.width) |x| {
        const cell = self.cells.get(x, y);

        std.debug.print("\x1b[{d}m█\x1b[0m", .{
          @as(usize, switch (cell.color) {
            .Green => if (cell.isolated) 92 else 32,
            .Yellow => if (cell.isolated) 93 else 33
          })
        });
      }

      std.debug.print("\n", .{});
    }
  }

  pub fn deinit(self: Pattern) void {
    self.cells.deinit(self.allocator);
  }
};

fn countIsolated(input: Input, allocator: std.mem.Allocator) !utils.EnumMap(Color, usize) {
  const pattern: Pattern = try .create(input.horizontalOffsets, input.verticalOffsets, allocator);
  defer pattern.deinit();

  var isolated: utils.EnumMap(Color, usize) = .init(0);

  const widthRepeats = try std.math.divFloor(usize, input.width, pattern.cells.width);
  const widthRemainder = input.width % pattern.cells.width;

  const heightRepeats = try std.math.divFloor(usize, input.height, pattern.cells.height);
  const heightRemainder = input.height % pattern.cells.height;

  const repeats = widthRepeats * heightRepeats;

  for (pattern.cells.values) |cell| {
    if (cell.isolated) isolated.at(cell.color).* += repeats;
  }

  for (0..widthRemainder) |x|
    for (0..pattern.cells.height) |y| {
      const cell = pattern.cells.get(x, y);
      if (cell.isolated) isolated.at(cell.color).* += heightRepeats;
    };

  for (0..pattern.cells.width) |x|
    for (0..heightRemainder) |y| {
      const cell = pattern.cells.get(x, y);
      if (cell.isolated) isolated.at(cell.color).* += widthRepeats;
    };

  for (0..widthRemainder) |x|
    for (0..heightRemainder) |y| {
      const cell = pattern.cells.get(x, y);
      if (cell.isolated) isolated.at(cell.color).* += 1;
    };

  return isolated;
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const input: Input = try .init(rawInput);
  const isolated = try countIsolated(input, allocator);
  return .{ .usize = isolated.get(.Green) + isolated.get(.Yellow) };
}

fn part2and3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const input: Input = try .init(rawInput);
  const isolated = try countIsolated(input, allocator);
  return .{ .usize = @max(isolated.get(.Green), isolated.get(.Yellow)) };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .story = 4 },
  .quest = 3,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 27 } } },
    .{ .run = &part2and3, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 15 } } },
    .{ .run = &part2and3 }
  }
});
