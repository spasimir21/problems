const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUT =
  \\####.######
  \\#.#.##..#..
  \\##.##.##..#
  \\#.#.###.###
  \\#.###.###.#
  \\###.##.#.##
  ;

const Direction = enum {
  L,
  R,
  T,
  B,
  TL,
  TR,
  BL,
  BR,

  pub fn isDiagonal(self: Direction) bool {
    return switch (self) {
      .TL, .TR, .BL, .BR => true,
      else => false
    };
  }
};

const Point = struct {
  x: usize,
  y: usize,

  pub fn nextInDirection(self: Point, direction: Direction) ?Point {
    return switch (direction) {
      .L => if (self.x > 0) .{ .x = self.x - 1, .y = self.y } else null,
      .R => .{ .x = self.x + 1, .y = self.y },
      .T => if (self.y > 0) .{ .x = self.x, .y = self.y - 1 } else null,
      .B => .{ .x = self.x, .y = self.y + 1 },
      .TL => if (self.x > 0 and self.y > 0) .{ .x = self.x - 1, .y = self.y - 1 } else null,
      .TR => if (self.y > 0) .{ .x = self.x + 1, .y = self.y - 1 } else null,
      .BL => if (self.x > 0) .{ .x = self.x - 1, .y = self.y + 1 } else null,
      .BR => .{ .x = self.x + 1, .y = self.y + 1 }
    };
  }

  pub fn get(self: Point, comptime T: type, grid: []const []const T) ?T {
    if (self.y >= grid.len or self.x >= grid[0].len) return null;
    return grid[self.y][self.x];
  }
};

const Input = struct {
  grid: []const []const u8,
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var it = std.mem.tokenizeAny(u8, source, "\r\n");
    
    var nRows: usize = 0;
    while (it.next()) |_| nRows += 1;
    it.reset();

    const grid = try allocator.alloc([]const u8, nRows);

    var index: usize = 0;
    while (it.next()) |line| : (index += 1) grid[index] = line;

    return .{ .grid = grid, .allocator = allocator };
  }

  pub fn deinit(self: Input) void {
    self.allocator.free(self.grid);
  }
};

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const grid = input.grid;

  return .{ .usize = try utils.dijkstra(struct {
    pub const Context = struct { grid: []const []const u8 };

    pub const State = Point;

    pub fn isEndState(ctx: Context, state: State) bool {
      return state.x == ctx.grid[0].len - 1 and state.y == ctx.grid.len - 1;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      for (utils.valuesOfEnum(Direction)) |direction|
        if (!direction.isDiagonal())
          if (state.nextInDirection(direction)) |point|
            if (point.get(u8, ctx.grid) == '#')
              try dijkstraCtx.enqueue(point, distance + 1);
    }
  }, .{ .x = 0, .y = 0 }, .{ .grid = grid }, allocator) };
}

const HoleTestResult = struct { walls: usize, edge: ?Direction };

fn testHole(point: Point, grid: []const []const u8, seen: utils.Matrix(bool)) !HoleTestResult {
  if (seen.get(point.x, point.y)) return .{ .walls = 0, .edge = null };
  seen.set(point.x, point.y, true);

  var edge: ?Direction = null;
  var walls: usize = 0;

  if (point.x == 0 or point.y == grid.len - 1) edge = .BL
  else if (point.x == grid[0].len - 1 or point.y == 0) edge = .TR;

  for (utils.valuesOfEnum(Direction)) |direction|
    if (point.nextInDirection(direction)) |nextPoint|
      if (nextPoint.get(u8, grid)) |symbol| {
        if (!direction.isDiagonal() and symbol == '#') walls += 1;
        if (symbol != '.') continue;

        const result = try testHole(nextPoint, grid, seen);
        if (result.edge) |e| edge = e;
        walls += result.walls;
      };

  return .{ .walls = walls, .edge = edge };
}

const Walls = struct { tr: usize = 0, bl: usize = 0 };

fn countWalls(grid: []const []const u8, allocator: std.mem.Allocator) !Walls {
  const width = grid[0].len;
  const height = grid.len;

  var walls: Walls = .{};

  for (0..grid[0].len) |x| {
    if (grid[0][x] == '#') walls.tr += 1;
    if (grid[height - 1][x] == '#') walls.bl += 1;
  }

  for (0..grid.len) |y| {
    if (grid[y][0] == '#') walls.bl += 1;
    if (grid[y][width - 1] == '#') walls.tr += 1;
  }

  const seen: utils.Matrix(bool) = try .init(grid[0].len, grid.len, false, allocator);
  defer seen.deinit(allocator);

  for (0..grid.len) |y|
    for (0..grid[y].len) |x| {
      const point: Point = .{ .x = x, .y = y };
      if (point.get(u8, grid) != '.') continue;

      const result = try testHole(point, grid, seen);
      if (result.edge) |edge| switch (edge) {
        .BL => walls.bl += result.walls,
        .TR => walls.tr += result.walls,
        else => unreachable
      };
    };

  return walls;
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const walls = try countWalls(input.grid, allocator);
  return .{ .usize = walls.tr + walls.bl };
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const walls = try countWalls(input.grid, allocator);
  return .{ .usize = @min(walls.tr, walls.bl) };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 17,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 21 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 94 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 31 } } }
  }
});
