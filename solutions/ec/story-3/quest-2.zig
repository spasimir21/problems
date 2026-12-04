const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\.......
  \\.......
  \\.......
  \\.#.@...
  \\.......
  \\.......
  \\.......
  ,
  \\................................................................
  \\.........................###.........###........................
  \\....................##...###########.#####......#.......###.....
  \\.........##.............############....####.............##.....
  \\.......######..............#############.###....................
  \\.........##................#############.###.......##...........
  \\...............##...........########....####....................
  \\...............................####.#######...........##........
  \\........................##################...........####.......
  \\....#.........#########################.....##......######......
  \\..............#.##......##....##..##.##...............##........
  \\..............................##....##..........##..............
  \\........####....#################..######...................##..
  \\........###.....###...####..###..##...##.########...............
  \\.................####....###..##.##.##..###....##.....##........
  \\....##...........#######.....##..##..##......#####..........#...
  \\...........##......#########......#....##.######..........#####.
  \\...........##........###########################....#.......#...
  \\.........######............##################.......#...........
  \\...........##.............#########.............................
  \\............#.........#############....................#........
  \\.....#...........##..####......###......##........#.............
  \\.............##................###..........#.....#.............
  \\..................##...........##...................##..........
  \\..........................###.####.####.........................
  \\................#.###########..###.############.#...............
  \\.....#####....###...............................###.............
  \\.....#####...#############......@......#############............
  \\.....#########.###################################.#............
  \\...###########..##.....###################.....##..##...........
  \\...######...#######.##...###.........##...##...###.##...........
  \\.....##.########........#####..###..####.......#.########.......
  \\............#########################################...........
  \\..............#####################################.............
  \\...............................###..............................
  \\................................................................
};

const Direction = enum { Up, Down, Left, Right };

const Point = struct {
  x: usize,
  y: usize,

  pub fn eql(self: Point, other: Point) bool {
    return self.x == other.x and self.y == other.y;
  }

  pub fn stepInDirection(self: Point, direction: Direction) Point {
    return switch (direction) {
      .Up => .{ .x = self.x, .y = self.y - 1 },
      .Down => .{ .x = self.x, .y = self.y + 1 },
      .Left => .{ .x = self.x - 1, .y = self.y },
      .Right => .{ .x = self.x + 1, .y = self.y }
    };
  }
};

pub const Input = struct {
  stream: Point,
  width: usize,
  height: usize,
  bones: []const Point,
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, padding: usize, allocator: std.mem.Allocator) !Input {
    var self: Input = undefined;

    var bones: std.ArrayList(Point) = .empty;
    defer bones.deinit(allocator);

    var lineIt = std.mem.tokenizeAny(u8, source, "\r\n");
    var y: usize = padding;
    while (lineIt.next()) |line| : (y += 1) {
      self.width = padding + line.len + padding;

      for (line, padding..) |symbol, x|
        switch (symbol) {
          '@' => self.stream = .{ .x = x, .y = y },
          '#' => try bones.append(allocator, .{ .x = x, .y = y }),
          else => {}
        };
    }

    self.height = y + padding;

    self.bones = try bones.toOwnedSlice(allocator);
    self.allocator = allocator;

    return self;
  }

  pub fn deinit(self: Input) void {
    self.allocator.free(self.bones);
  }
};

const PADDING = 20;

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const input: Input = try .init(rawInput, PADDING, allocator);
  defer input.deinit();

  var visited: utils.Matrix(bool) = try .init(input.width, input.height, false, allocator);
  defer visited.deinit(allocator);

  var point: Point = input.stream;
  visited.set(point.x, point.y, true);

  const MOVES = [_]Direction { .Up, .Right, .Down, .Left };
  var moves: usize = 0;
  for (0..std.math.maxInt(usize)) |i| {
    const nextPoint = point.stepInDirection(MOVES[i % MOVES.len]);

    if (!visited.get(nextPoint.x, nextPoint.y)) {
      visited.set(nextPoint.x, nextPoint.y, true);
      point = nextPoint;
      moves += 1;

      if (nextPoint.eql(input.bones[0])) break;
    }
  }
  
  return .{ .usize = moves };
}

const Bounds = struct {
  min: Point,
  max: Point,

  pub fn from(point: Point) Bounds {
    return .{ .min = point, .max = point };
  }

  pub fn fitsIn(self: *const Bounds, point: Point) bool {
    return
      point.x >= self.min.x and point.x <= self.max.x and
      point.y >= self.min.y and point.y <= self.max.y;
  }

  pub fn update(self: *Bounds, point: Point) void {
    if (point.x < self.min.x) self.min.x = point.x
    else if (point.x > self.max.x) self.max.x = point.x;
    if (point.y < self.min.y) self.min.y = point.y
    else if (point.y > self.max.y) self.max.y = point.y;
  }
};

const FILLED = std.math.maxInt(usize);

fn isSurrounded(point: Point, generation: usize, bounds: Bounds, states: utils.Matrix(usize)) bool {
  if (!bounds.fitsIn(point)) return false;

  const state = states.at(point.x, point.y);
  if (state.* == FILLED or state.* == generation) return true;
  state.* = generation;

  for (utils.valuesOfEnum(Direction)) |direction|
    if (!isSurrounded(point.stepInDirection(direction), generation, bounds, states))
      return false;

  return true;
}

fn fillSurrounded(point: Point, generation: usize, bounds: Bounds, states: utils.Matrix(usize)) void {
  if (states.get(point.x, point.y) == FILLED) return;
  if (!isSurrounded(point, generation, bounds, states)) return;

  for (states.values) |*value| {
    if (value.* == generation) value.* = FILLED;
  }
}

fn countNeighbours(grid: utils.Matrix(usize), x: usize, y: usize) usize {
var neighbours: usize = 0;

  if (y > 0) {
    if (x > 0 and grid.get(x - 1, y - 1) == FILLED) neighbours += 1;
    if (grid.get(x, y - 1) == FILLED) neighbours += 1;
    if (x < grid.width - 1 and grid.get(x + 1, y - 1) == FILLED) neighbours += 1;
  }

  if (x > 0 and grid.get(x - 1, y) == FILLED) neighbours += 1;
  if (x < grid.width - 1 and grid.get(x + 1, y) == FILLED) neighbours += 1;

  if (y < grid.height - 1) {
    if (x > 0 and grid.get(x - 1, y + 1) == FILLED) neighbours += 1;
    if (grid.get(x, y + 1) == FILLED) neighbours += 1;
    if (x < grid.width - 1 and grid.get(x + 1, y + 1) == FILLED) neighbours += 1;
  }

  return neighbours;
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const input: Input = try .init(rawInput, PADDING, allocator);
  defer input.deinit();

  const bone = input.bones[0];

  var states: utils.Matrix(usize) = try .init(input.width, input.height, 0, allocator);
  defer states.deinit(allocator);

  var point: Point = input.stream;
  states.set(point.x, point.y, FILLED);
  states.set(bone.x, bone.y, FILLED);

  var bounds: Bounds = .from(point);
  bounds.update(bone);

  const MOVES = [_]Direction { .Up, .Right, .Down, .Left };

  var generation: usize = 1;
  var moves: usize = 0;
  for (0..std.math.maxInt(usize)) |i| {
    const nextPoint = point.stepInDirection(MOVES[i % MOVES.len]);

    if (states.get(nextPoint.x, nextPoint.y) != FILLED) {
      states.set(nextPoint.x, nextPoint.y, FILLED);
      bounds.update(nextPoint);
      point = nextPoint;
      moves += 1;

      if (countNeighbours(states, point.x, point.y) <= 1) continue;

      for (utils.valuesOfEnum(Direction)) |direction| {
        fillSurrounded(point.stepInDirection(direction), generation, bounds, states);
        generation += 1;
      }

      for (utils.valuesOfEnum(Direction)) |direction| {
        const neighbour = bone.stepInDirection(direction);
        if (states.get(neighbour.x, neighbour.y) != FILLED) break;
      } else break;
    }
  }
  
  return .{ .usize = moves };
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const input: Input = try .init(rawInput, PADDING, allocator);
  defer input.deinit();

  var states: utils.Matrix(usize) = try .init(input.width, input.height, 0, allocator);
  defer states.deinit(allocator);

  var point: Point = input.stream;
  states.set(point.x, point.y, FILLED);
  for (input.bones) |bone| states.set(bone.x, bone.y, FILLED);

  var bounds: Bounds = .from(point);
  for (input.bones) |bone| bounds.update(bone);

  var generation: usize = 1;

  for (input.bones) |bone| {
    for (utils.valuesOfEnum(Direction)) |direction| {
      fillSurrounded(bone.stepInDirection(direction), generation, bounds, states);
      generation += 1;
    }
  }

  const MOVES = [_]Direction { .Up, .Up, .Up, .Right, .Right, .Right, .Down, .Down, .Down, .Left, .Left, .Left };

  var moves: usize = 0;
  for (0..std.math.maxInt(usize)) |i| {
    const nextPoint = point.stepInDirection(MOVES[i % MOVES.len]);

    if (states.get(nextPoint.x, nextPoint.y) != FILLED) {
      states.set(nextPoint.x, nextPoint.y, FILLED);
      bounds.update(nextPoint);
      point = nextPoint;
      moves += 1;

      if (countNeighbours(states, point.x, point.y) <= 1) continue;

      for (utils.valuesOfEnum(Direction)) |direction| {
        fillSurrounded(point.stepInDirection(direction), generation, bounds, states);
        generation += 1;
      }

      for (input.bones) |bone| {
        for (utils.valuesOfEnum(Direction)) |direction| {
          const neighbour = bone.stepInDirection(direction);
          if (states.get(neighbour.x, neighbour.y) != FILLED) break;
        } else continue;

        break;
      } else break;
    }
  }
  
  return .{ .usize = moves };
}

pub const Quest: EC.Quest = .{
  .quest = 2,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 12 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 47 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 1539 } } }
  }
};
