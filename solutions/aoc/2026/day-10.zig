const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT =
  \\###################
  \\#@#...#@....#@....#
  \\#.#.#.#.###.#.#####
  \\#...#.#.#.#.#.#...#
  \\#.#####.#.#.#.#.#.#
  \\#....S#...#S#...#S#
  \\###################
  \\
  \\#########################
  \\#@..#.#@....#@..#.#@....#
  \\#.###.#.#####.#.#.#####.#
  \\#.....#.#...#.#.#.#.#...#
  \\#####.#.#.###.###.#.#.###
  \\#....S#....S#....S#....S#
  \\#########################
  \\
  \\#########################
  \\#@..#...#@....#.#@......#
  \\#.#.#.#.#.#####.#.#.#####
  \\#.#...#.#.#.....#.#.....#
  \\#.#######.#.###.#.#####.#
  \\#...#...#.#...#.#.#...#.#
  \\#.#.#.###.###.#.#.###.#.#
  \\#.#....S#.....#S#...#..S#
  \\#########################
  ;

const Input = struct {
  grids: []const utils.Matrix(u8),
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var grids: std.ArrayList(utils.Matrix(u8)) = .empty;
    defer grids.deinit(allocator);

    errdefer for (grids.items) |grid| grid.deinit(allocator);

    var lines = utils.splitLines(source);
    while (true) {
      const width = (lines.peek() orelse break).len;
      var height: usize = 0;

      const initialIndex = lines.index;
      while (lines.next()) |line| : (height += 1) if (line.len == 0) break;
      lines.index = initialIndex;

      const grid: utils.Matrix(u8) = try .init(width, height, '.', allocator);
      errdefer grid.deinit(allocator);

      for (0..grid.height) |y| {
        const line = lines.next().?;
        for (0..grid.width) |x| grid.set(x, y, line[x]);
      }

      _ = lines.next();
      try grids.append(allocator, grid);
    }

    return .{ .grids = try grids.toOwnedSlice(allocator), .allocator = allocator };
  }

  pub fn deinit(self: *Input) void {
    for (self.grids) |grid| grid.deinit(self.allocator);
    self.allocator.free(self.grids);
  }
};

fn updateDistanceFromSource(x: usize, y: usize, distance: usize, grid: utils.Matrix(u8), distances: utils.Matrix(usize)) void {
  if (distances.get(x, y) <= distance) return;
  distances.set(x, y, distance);

  if (x > 0 and grid.get(x - 1, y) != '#') updateDistanceFromSource(x - 1, y, distance + 1, grid, distances);
  if (x < grid.width - 1 and grid.get(x + 1, y) != '#') updateDistanceFromSource(x + 1, y, distance + 1, grid, distances);
  if (y > 0 and grid.get(x, y - 1) != '#') updateDistanceFromSource(x, y - 1, distance + 1, grid, distances);
  if (y < grid.height - 1 and grid.get(x, y + 1) != '#') updateDistanceFromSource(x, y + 1, distance + 1, grid, distances);
}

fn getDistancesMatrix(grid: utils.Matrix(u8), allocator: std.mem.Allocator) !utils.Matrix(usize) {
  const distances: utils.Matrix(usize) = try .init(grid.width, grid.height, std.math.maxInt(usize), allocator);
  errdefer distances.deinit(allocator);

  for (grid.values, 0..) |cell, i|
    if (cell == 'S') updateDistanceFromSource(i % grid.width, i / grid.width, 0, grid, distances);

  return distances;
}

fn findShortestForGrid(grid: utils.Matrix(u8), allocator: std.mem.Allocator) !usize {
  const distances = try getDistancesMatrix(grid, allocator);
  defer distances.deinit(allocator);

  var distance: usize = 0;
  for (grid.values, 0..) |cell, i| {
    if (cell == '@') distance += distances.values[i];
  }
  return distance;
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var result: usize = 1;
  for (input.grids) |grid| result *= try findShortestForGrid(grid, allocator);
  
  return .{ .usize = result };
}

const MAX_ROBOTS_PER_GRID = 12;

fn findShortestForGridWithBroadcast(grid: utils.Matrix(u8), allocator: std.mem.Allocator) !usize {
  const distances = try getDistancesMatrix(grid, allocator);
  defer distances.deinit(allocator);

  var initialState: [MAX_ROBOTS_PER_GRID]usize = @splat(0);
  var nRobots: usize = 0;
  for (grid.values, 0..) |cell, i|
    if (cell == '@') {
      initialState[nRobots] = i;
      nRobots += 1;
    };

  return utils.dijkstra(struct {
    pub const Context = struct {
      nRobots: usize,
      grid: utils.Matrix(u8),
      distances: utils.Matrix(usize)
    };

    pub const State = [MAX_ROBOTS_PER_GRID]usize;

    pub fn isEndState(ctx: Context, state: State) bool {
      for (state[0..ctx.nRobots]) |i| if (ctx.grid.values[i] != 'S') return false;
      return true;
    }

    pub fn getHeuristicOfState(ctx: Context, state: State) usize {
      var heuristic: usize = 0;
      for (state[0..ctx.nRobots]) |i| heuristic = @max(heuristic, ctx.distances.values[i]);
      return heuristic;
    }

    fn getNextState(ctx: Context, state: State, xDelta: isize, yDelta: isize) ?State {
      var nextState: State = @splat(0);
      var didMove: bool = false;

      for (state[0..ctx.nRobots], 0..) |index, i| {
        nextState[i] = index;

        const x: isize = utils.asSigned(index % ctx.grid.width) + xDelta;
        const y: isize = utils.asSigned(index / ctx.grid.width) + yDelta;
        if (
          x < 0 or
          y < 0 or
          x >= ctx.grid.width or
          y >= ctx.grid.height or
          ctx.grid.get(@intCast(x), @intCast(y)) == '#'
        )
          continue;

        nextState[i] = ctx.grid.index(@intCast(x), @intCast(y));
        didMove = true;
      }

      return if (didMove) nextState else null;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      if (getNextState(ctx, state, -1, 0)) |nextState| try dijkstraCtx.enqueue(nextState, distance + 1);
      if (getNextState(ctx, state, 1, 0)) |nextState| try dijkstraCtx.enqueue(nextState, distance + 1);
      if (getNextState(ctx, state, 0, -1)) |nextState| try dijkstraCtx.enqueue(nextState, distance + 1);
      if (getNextState(ctx, state, 0, 1)) |nextState| try dijkstraCtx.enqueue(nextState, distance + 1);
    }
  }, initialState, .{ .nRobots = nRobots, .grid = grid, .distances = distances }, allocator);
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var result: usize = 1;
  for (input.grids) |grid| result *= try findShortestForGridWithBroadcast(grid, allocator);
  
  return .{ .usize = result };
}

pub const Day: AOC.Day = .{
  .day = 10,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 48384 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 11424 } } }
  }
};
