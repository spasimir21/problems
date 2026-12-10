const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT =
  \\..........
  \\.|.F..|...
  \\..|....-..
  \\...L.F-..J
  \\L...#...-.
  \\.....-...|
  \\..7#L..|..
  \\|.........
  \\..||..-.-.
  \\..........
  ;

const Direction = enum {
  Up,
  Right,
  Down,
  Left,

  pub fn opposite(self: Direction) Direction {
    return switch (self) {
      .Up => .Down,
      .Right => .Left,
      .Down => .Up,
      .Left => .Right
    };
  }

  pub fn stepX(self: Direction, x: usize) usize {
    return switch (self) {
      .Left => x - 1,
      .Right => x + 1,
      else => x
    };
  }

  pub fn stepY(self: Direction, y: usize) usize {
    return switch (self) {
      .Up => y - 1,
      .Down => y + 1,
      else => y
    };
  }
};

const Connections = utils.EnumMap(Direction, ?bool);

const Cell = enum (u8) {
  Unknown = '.',
  Blocked = '#',
  UpDown = '|',
  LeftRight = '-',
  DownRight = 'F',
  DownLeft = '7',
  UpRight = 'L',
  UpLeft = 'J',

  pub fn basePrintTime(self: Cell) usize {
    return switch (self) {
      .Unknown, .Blocked => 0,
      .UpDown => 2,
      .LeftRight => 3,
      .DownRight => 5,
      .DownLeft => 7,
      .UpRight => 11,
      .UpLeft => 13
    };
  }

  pub fn connections(self: Cell) Connections {
    return switch (self) {
      .Unknown => .init(null),
      .Blocked => .init(false),
      .UpDown => .from(null, .{
        .{ .Up, true },
        .{ .Right, false },
        .{ .Down, true },
        .{ .Left, false }
      }),
      .LeftRight => .from(null, .{
        .{ .Up, false },
        .{ .Right, true },
        .{ .Down, false },
        .{ .Left, true }
      }),
      .DownRight => .from(null, .{
        .{ .Up, false },
        .{ .Right, true },
        .{ .Down, true },
        .{ .Left, false }
      }),
      .DownLeft => .from(null, .{
        .{ .Up, false },
        .{ .Right, false },
        .{ .Down, true },
        .{ .Left, true }
      }),
      .UpRight => .from(null, .{
        .{ .Up, true },
        .{ .Right, true },
        .{ .Down, false },
        .{ .Left, false }
      }),
      .UpLeft => .from(null, .{
        .{ .Up, true },
        .{ .Right, false },
        .{ .Down, false },
        .{ .Left, true }
      })
    };
  }

  pub fn directions(self: Cell) [2]Direction {
    return switch (self) {
      .Unknown, .Blocked => unreachable,
      .UpDown => .{ .Up, .Down },
      .LeftRight => .{ .Left, .Right },
      .DownRight => .{ .Down, .Right },
      .DownLeft => .{ .Down, .Left },
      .UpRight => .{ .Up, .Right },
      .UpLeft => .{ .Up, .Left }
    };
  }
};

fn doConnectionsMatch(connections: Connections, pattern: Connections) bool {
  for (utils.valuesOfEnum(Direction)) |direction|
    if (pattern.get(direction) != null and connections.get(direction) != pattern.get(direction)) return false;
  return true;
}

fn getConnectionsPatternAround(x: usize, y: usize, grid: utils.Matrix(Cell)) Connections {
  return .from(null, .{
    .{ .Up, if (y == 0) false else grid.get(x, y - 1).connections().get(.Down) },
    .{ .Right, if (x == grid.width - 1) false else grid.get(x + 1, y).connections().get(.Left) },
    .{ .Down, if (y == grid.height - 1) false else grid.get(x, y + 1).connections().get(.Up) },
    .{ .Left, if (x == 0) false else grid.get(x - 1, y).connections().get(.Right) }
  });
}

fn parseGrid(input: []const u8, allocator: std.mem.Allocator) !utils.Matrix(Cell) {
  var lines = std.mem.tokenizeAny(u8, input, "\r\n");

  const grid: utils.Matrix(Cell) = try .init(lines.peek().?.len, utils.countRemainingOfIterator(lines), .Unknown, allocator);
  errdefer grid.deinit(allocator);

  var y: usize = 0;
  while (lines.next()) |line| : (y += 1)
    for (line, 0..) |cell, x|
      grid.set(x, y, @fromBackingInt(cell));

  return grid;
}

fn getPrintTime(grid: utils.Matrix(Cell)) usize {
  var time: usize = 0;

  for (0..grid.width) |x|
    for (0..grid.height) |y| {
      time += grid.get(x, y).basePrintTime() * (1 + y + 1000 * x);
    };

  return time;
}

fn fillTrivialCells(grid: utils.Matrix(Cell)) void {
  while (true) {
    var didUpdate: bool = false;

    for (0..grid.width) |x|
      outer: for (0..grid.height) |y| {
        if (grid.get(x, y) != .Unknown) continue;
        const pattern = getConnectionsPatternAround(x, y, grid);

        var candidate: Cell = .Unknown;
        inline for (utils.valuesOfEnum(Cell)) |cell|
          if (cell != .Unknown and cell != .Blocked and doConnectionsMatch(cell.connections(), pattern)) {
            if (candidate != .Unknown) continue :outer;
            candidate = cell;
          };

        if (candidate == .Unknown) continue;
        grid.set(x, y, candidate);
        didUpdate = true;
      };

    if (!didUpdate) break;
  }
}

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const grid = try parseGrid(input, allocator);
  defer grid.deinit(allocator);

  fillTrivialCells(grid);
  return .{ .usize = getPrintTime(grid) };
}

fn fillCellsWithDUS(grid: utils.Matrix(Cell), dus: *utils.DisjointUnionSet) void {
  while (true) {
    var didUpdate: bool = false;

    for (0..grid.width) |x|
      outer: for (0..grid.height) |y| {
        if (grid.get(x, y) != .Unknown) continue;
        var pattern = getConnectionsPatternAround(x, y, grid);
        const i = grid.index(x, y);

        if (pattern.get(.Up) == null and dus.areJoined(i, grid.index(x, y - 1))) pattern.set(.Up, false);
        if (pattern.get(.Down) == null and dus.areJoined(i, grid.index(x, y + 1))) pattern.set(.Down, false);
        if (pattern.get(.Left) == null and dus.areJoined(i, grid.index(x - 1, y))) pattern.set(.Left, false);
        if (pattern.get(.Right) == null and dus.areJoined(i, grid.index(x + 1, y))) pattern.set(.Right, false);

        var candidate: Cell = .Unknown;
        inline for (utils.valuesOfEnum(Cell)) |cell|
          if (cell != .Unknown and cell != .Blocked and doConnectionsMatch(cell.connections(), pattern)) {
            if (candidate != .Unknown) continue :outer;
            candidate = cell;
          };

        if (candidate == .Unknown) continue;

        grid.set(x, y, candidate);
        didUpdate = true;

        for (candidate.directions()) |direction|
          _ = dus.join(i, grid.index(direction.stepX(x), direction.stepY(y)));
      };

    if (!didUpdate) break;
  }
}

fn part2(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const grid = try parseGrid(input, allocator);
  defer grid.deinit(allocator);

  var dus: utils.DisjointUnionSet = try .init(grid.values.len, allocator);
  defer dus.deinit();

  for (0..grid.width) |x|
    for (0..grid.height) |y| {
      const cell = grid.get(x, y);
      if (cell == .Blocked or cell == .Unknown) continue;

      for (cell.directions()) |direction|
        _ = dus.join(grid.index(x, y), grid.index(direction.stepX(x), direction.stepY(y)));
    };

  fillCellsWithDUS(grid, &dus);
  fillTrivialCells(grid);

  return .{ .usize = getPrintTime(grid) };
}

pub const Day: AOC.Day = .{
  .day = 9,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 1853455 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 2663193 } } }
  }
};
