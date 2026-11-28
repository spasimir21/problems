const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUT =
  \\#####################################################
  \\#.@.........#................#.....................##
  \\#.#########@#.##############.#.###################.##
  \\#.#.......#.#.##..........##.#.###..@..@......@###.##
  \\#.#.#####.#.#.##.########.##.#.###@###########.###.##
  \\#.#.#@@@#.#.#.##.##....##.##@#.###.###.....###.###.##
  \\#.#.#.#.#.#.#.##.##.##.##.##.#.###.###.###.###.###.##
  \\S...................................................E
  \\#.#.#.#.#.#.#.##.##.##.##.##.#.###.###.###.###.###@##
  \\#.#.#...#.#.#.##@##.@..##.##.#.###.###@....###.###.##
  \\#.#.#####.#.#.##.########.##.#.###.###########.###.##
  \\#.#.......#.#.##..@.......##.#.###.............###.##
  \\#.#########.#.##############.#.###################.##
  \\#...........#................#................@....##
  \\#####################################################
  ;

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

const Corridor = struct {
  index: usize,
  entrance: usize,
  exit: usize,
  seconds: usize,
  deposits: usize
};

const Map = struct {
  mainCorridorLength: usize,
  corridors: []const Corridor,
  allocator: std.mem.Allocator,

  pub fn create(grid: []const []const u8, allocator: std.mem.Allocator) !Map {
    var corridors: std.ArrayList(Corridor) = .empty;
    defer corridors.deinit(allocator);

    for (0..grid.len) |y| {
      const row = grid[y];
      if (row[0] != 'S') continue;

      var corridorIndex: usize = 0;
      mainCorridorWalk: for (1..row.len - 1) |x| {
        if (grid[y - 1][x] == '#' and grid[y + 1][x] == '#') continue;

        for (corridors.items) |corridor|
          if (corridor.entrance == x or corridor.exit == x)
            continue :mainCorridorWalk;

        if (grid[y - 1][x] != '#') {
          try traceCorridor(x, y - 1, y, corridorIndex, grid, &corridors, allocator);
          corridorIndex += 1;
        }

        if (grid[y + 1][x] != '#') {
          try traceCorridor(x, y + 1, y, corridorIndex, grid, &corridors, allocator);
          corridorIndex += 1;
        }
      }

      break;
    }

    return .{
      .mainCorridorLength = grid[0].len,
      .corridors = try corridors.toOwnedSlice(allocator),
      .allocator = allocator
    };
  }

  fn traceCorridor(
    startX: usize,
    startY: usize,
    mainCorridorY: usize,
    index: usize,
    grid: []const []const u8,
    corridors: *std.ArrayList(Corridor),
    allocator: std.mem.Allocator
  ) !void {
    var deposits: usize = 0;
    var seconds: usize = 1;

    var direction: enum { Up, Down } = if (mainCorridorY < startY) .Down else .Up;
    var x = startX;
    var y = startY;
    while (y != mainCorridorY) : (seconds += 1) {
      if (grid[y][x] == '@') deposits += 1;

      if (grid[y][x + 1] != '#') {
        x += 1;
        continue;
      }
      
      if (grid[y][x - 1] != '#') direction = if (direction == .Up) .Down else .Up;

      switch (direction) {
        .Down => y += 1,
        .Up => y -= 1
      }
    }

    try corridors.append(allocator, .{
      .index = index,
      .entrance = startX,
      .exit = x,
      .seconds = seconds,
      .deposits = deposits
    });

    try corridors.append(allocator, .{
      .index = index,
      .entrance = x,
      .exit = startX,
      .seconds = seconds,
      .deposits = deposits
    });
  }

  pub fn deinit(self: Map) void {
    self.allocator.free(self.corridors);
  }
};

const Vertex = union (enum) {
  start,
  end,
  corridor: usize,

  pub fn position(self: Vertex, map: Map) usize {
    return switch (self) {
      .start => 0,
      .end => map.mainCorridorLength - 1,
      .corridor => |i| map.corridors[i].entrance
    };
  }
};

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const map: Map = try .create(input.grid, allocator);
  defer map.deinit();

  var allCorridorsBitmask: u64 = 0;
  for (map.corridors) |corridor| {
    if (corridor.deposits > 0) allCorridorsBitmask |= @as(u64, 1) <<| corridor.index;
  }

  return .{ .usize = try utils.dijkstra(struct {
    pub const Context = struct { map: Map, allCorridorsBitmask: u64 };

    pub const State = struct { vertex: Vertex, corridorsBitmask: u64 };

    pub fn isEndState(ctx: Context, state: State) bool {
      return state.vertex == .end and state.corridorsBitmask == ctx.allCorridorsBitmask;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      if (state.corridorsBitmask == ctx.allCorridorsBitmask) {
        try dijkstraCtx.enqueue(
          .{ .vertex = .end, .corridorsBitmask = state.corridorsBitmask },
          distance + utils.absDiff(usize, state.vertex.position(ctx.map), ctx.map.mainCorridorLength - 1)
        );

        return;
      }

      if (state.vertex == .start) {
        for (ctx.map.corridors, 0..) |corridor, i|
          try dijkstraCtx.enqueue(
            .{ .vertex = .{ .corridor = i }, .corridorsBitmask = state.corridorsBitmask },
            distance + corridor.entrance
          );

        return;
      }

      const corridor = ctx.map.corridors[state.vertex.corridor];
      for (ctx.map.corridors, 0..) |nextCorridor, i| {
        if (
          nextCorridor.index == corridor.index and
          nextCorridor.entrance == corridor.exit
        )
          continue;

        try dijkstraCtx.enqueue(
          .{
            .vertex = .{ .corridor = i },
            .corridorsBitmask = if (corridor.deposits > 0) state.corridorsBitmask | (@as(u64, 1) <<| corridor.index) else state.corridorsBitmask
          },
          distance + corridor.seconds + utils.absDiff(usize, corridor.exit, nextCorridor.entrance)
        );
      }
    }
  }, .{ .vertex = .start, .corridorsBitmask = 0 }, .{ .map = map, .allCorridorsBitmask = allCorridorsBitmask }, allocator) };
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const map: Map = try .create(input.grid, allocator);
  defer map.deinit();

  const SULPHUR_THRESHOLD = 2026;

  return .{ .usize = try utils.dijkstra(struct {
    pub const Context = struct { map: Map };

    pub const State = struct { vertex: Vertex, sulphur: usize };

    pub fn isEndState(_: Context, state: State) bool {
      return state.vertex == .end and state.sulphur >= SULPHUR_THRESHOLD;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      if (state.sulphur >= SULPHUR_THRESHOLD) {
        try dijkstraCtx.enqueue(
          .{ .vertex = .end, .sulphur = state.sulphur },
          distance + utils.absDiff(usize, state.vertex.position(ctx.map), ctx.map.mainCorridorLength - 1)
        );

        return;
      }

      if (state.vertex == .start) {
        for (ctx.map.corridors, 0..) |corridor, i|
          try dijkstraCtx.enqueue(
            .{ .vertex = .{ .corridor = i }, .sulphur = state.sulphur },
            distance + corridor.entrance
          );

        return;
      }

      const corridor = ctx.map.corridors[state.vertex.corridor];
      for (ctx.map.corridors, 0..) |nextCorridor, i| {
        if (
          nextCorridor.index == corridor.index and
          nextCorridor.entrance == corridor.exit
        )
          continue;

        try dijkstraCtx.enqueue(
          .{ .vertex = .{ .corridor = i }, .sulphur = @min(SULPHUR_THRESHOLD, state.sulphur + corridor.deposits) },
          distance + corridor.seconds + utils.absDiff(usize, corridor.exit, nextCorridor.entrance)
        );
      }
    }
  }, .{ .vertex = .start, .sulphur = 0 }, .{ .map = map }, allocator) };
}

const Cycle = struct {
  seconds: usize = 0,
  sulphur: usize = 0,
  corridors: [2]?usize = @splat(null),

  pub fn efficiency(self: Cycle) f64 {
    return utils.asF64(self.sulphur) / utils.asF64(self.seconds);
  }
};

fn findMostEfficientCycles(map: Map, allocator: std.mem.Allocator) ![]const Cycle {
  var bestEfficiency: f64 = 0;

  var cycles: std.ArrayList(Cycle) = .empty;
  defer cycles.deinit(allocator);

  for (map.corridors, 0..) |a, i|
    for (map.corridors[i..], i..) |b, j| {
      if (
        b.index == a.index and
        b.entrance == a.exit
      )
        continue;

      var cycle: Cycle = .{};

      cycle.seconds += b.seconds + utils.absDiff(usize, b.exit, a.entrance);
      cycle.sulphur += b.deposits;
      cycle.corridors[0] = j;

      if (i != j) {
        cycle.seconds += a.seconds + utils.absDiff(usize, a.exit, b.entrance);
        cycle.sulphur += a.deposits;
        cycle.corridors[1] = i;
      }

      if (cycle.efficiency() < bestEfficiency) continue;

      if (cycle.efficiency() > bestEfficiency) {
        cycles.clearRetainingCapacity();
        bestEfficiency = cycle.efficiency();
      }

      try cycles.append(allocator, cycle);
    };

  return cycles.toOwnedSlice(allocator);
}

fn getMinimumSecondsUsingCycle(
  map: Map,
  cycle: Cycle,
  targetSulphur: usize,
  allocator: std.mem.Allocator
) !usize {
  const repeats = (try std.math.divFloor(usize, targetSulphur, cycle.sulphur)) -| 3;

  return repeats * cycle.seconds +| try utils.dijkstra(struct {
    pub const Context = struct { map: Map, sulphur: usize, cycle: Cycle };

    pub const State = struct { vertex: Vertex, sulphur: usize, visitedCycle: bool };

    pub fn isEndState(ctx: Context, state: State) bool {
      return state.vertex == .end and state.sulphur == ctx.sulphur and state.visitedCycle;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      const visitedCycle = state.visitedCycle or (
        state.vertex == .corridor and
        std.mem.findScalar(?usize, &ctx.cycle.corridors, state.vertex.corridor) != null
      );

      if (state.sulphur == ctx.sulphur and visitedCycle) {
        try dijkstraCtx.enqueue(
          .{ .vertex = .end, .sulphur = state.sulphur, .visitedCycle = visitedCycle },
          distance + utils.absDiff(usize, state.vertex.position(ctx.map), ctx.map.mainCorridorLength - 1)
        );

        return;
      }

      if (state.vertex == .start) {
        for (ctx.map.corridors, 0..) |corridor, i|
          try dijkstraCtx.enqueue(
            .{ .vertex = .{ .corridor = i }, .sulphur = state.sulphur, .visitedCycle = visitedCycle },
            distance + corridor.entrance
          );

        return;
      }

      const corridor = ctx.map.corridors[state.vertex.corridor];
      if (state.sulphur + corridor.deposits > ctx.sulphur) return;

      for (ctx.map.corridors, 0..) |nextCorridor, i| {
        if (
          nextCorridor.index == corridor.index and
          nextCorridor.entrance == corridor.exit
        )
          continue;

        try dijkstraCtx.enqueue(
          .{ .vertex = .{ .corridor = i }, .sulphur = state.sulphur + corridor.deposits, .visitedCycle = visitedCycle },
          distance + corridor.seconds + utils.absDiff(usize, corridor.exit, nextCorridor.entrance)
        );
      }
    }
  }, .{ .vertex = .start, .sulphur = 0, .visitedCycle = false }, .{ .map = map, .sulphur = targetSulphur - repeats * cycle.sulphur, .cycle = cycle }, allocator);
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const map: Map = try .create(input.grid, allocator);
  defer map.deinit();

  const cycles = try findMostEfficientCycles(map, allocator);
  defer allocator.free(cycles);

  var minSeconds: usize = std.math.maxInt(usize);
  for (cycles) |cycle|
    minSeconds = @min(
      minSeconds,
      try getMinimumSecondsUsingCycle(map, cycle, 202620262026, allocator)
    );

  return .{ .usize = minSeconds };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 15,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 184 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 5448 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 540320698784 } } }
  }
});
