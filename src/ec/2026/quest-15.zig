const common = @import("common");
const std = @import("std");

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

const MAX_DEPOSITS = 512;
const DepositsMask = @Int(.unsigned, MAX_DEPOSITS);

const Direction = enum {
  L,
  R,
  T,
  B,

  pub fn opposite(self: Direction) Direction {
    return switch (self) {
      .L => .R,
      .R => .L,
      .T => .B,
      .B => .T
    };
  }
};

const Connection = struct {
  to: usize,
  toDirection: Direction,
  seconds: usize,
  depositsMask: DepositsMask
};

const Node = utils.EnumMap(Direction, ?Connection);

const Point = struct {
  x: usize,
  y: usize,

  pub fn nextInDirection(self: Point, direction: Direction) ?Point {
    return switch (direction) {
      .L => if (self.x > 0) .{ .x = self.x - 1, .y = self.y } else null,
      .R => .{ .x = self.x + 1, .y = self.y },
      .T => if (self.y > 0) .{ .x = self.x, .y = self.y - 1 } else null,
      .B => .{ .x = self.x, .y = self.y + 1 }
    };
  }

  pub fn get(self: Point, comptime T: type, grid: []const []const T) ?T {
    if (self.y >= grid.len or self.x >= grid[0].len) return null;
    return grid[self.y][self.x];
  }
};

const Graph = struct {
  nodes: []const Node,
  start: usize,
  end: usize,
  allDepositsMask: DepositsMask,

  allocator: std.mem.Allocator,

  pub fn create(grid: []const []const u8, allocator: std.mem.Allocator) !Graph {
    var nodes: std.ArrayList(Node) = .empty;
    defer nodes.deinit(allocator);

    var nodesMap: std.AutoHashMap(Point, usize) = .init(allocator);
    defer nodesMap.deinit();

    var depositsMap: std.AutoHashMap(Point, usize) = .init(allocator);
    defer depositsMap.deinit();

    const startPoint = findPointOfScalar('S', grid).?;
    const endPoint = findPointOfScalar('E', grid).?;

    _ = try getConnectionFrom(startPoint, .L, grid, &nodes, &nodesMap, &depositsMap, allocator);

    std.debug.assert(depositsMap.count() <= MAX_DEPOSITS);

    return .{
      .nodes = try nodes.toOwnedSlice(allocator),
      .start = nodesMap.get(startPoint).?,
      .end = nodesMap.get(endPoint).?,
      .allDepositsMask = @intCast((@as(@Int(.unsigned, MAX_DEPOSITS + 1), 1) <<| depositsMap.count()) - 1),
      .allocator = allocator
    };
  }

  fn findPointOfScalar(value: u8, grid: []const []const u8) ?Point {
    for (grid, 0..grid.len) |row, y|
      if (std.mem.findScalar(u8, row, value)) |x|
        return .{ .x = x, .y = y };

    return null;
  }

  fn getConnectionFrom(
    point: Point,
    direction: Direction,
    grid: []const []const u8,
    nodes: *std.ArrayList(Node),
    nodesMap: *std.AutoHashMap(Point, usize),
    depositsMap: *std.AutoHashMap(Point, usize),
    allocator: std.mem.Allocator
  ) !Connection {
    const symbol = point.get(u8, grid).?;

    const depositsMask: DepositsMask = if (symbol != '@') 0 else mask: {
      const index = (try depositsMap.getOrPutValue(point, depositsMap.count())).value_ptr.*;
      break :mask @as(DepositsMask, 1) <<| index;
    };

    const node = nodesMap.get(point) orelse node: {
      var openDirections: utils.EnumMap(Direction, bool) = .init(false);
      for (utils.valuesOfEnum(Direction)) |connectionDirection|
        if (point.nextInDirection(connectionDirection)) |nextPoint|
          if (nextPoint.get(u8, grid)) |connectionSymbol|
            if (connectionSymbol != '#')
              openDirections.set(connectionDirection, true);

      if (symbol != 'S' and symbol != 'E' and std.mem.countScalar(bool, &openDirections.values, true) < 3) {
        for (utils.valuesOfEnum(Direction)) |connectionDirection|
          if (connectionDirection != direction and openDirections.get(connectionDirection)) {
            var connection = try getConnectionFrom(point.nextInDirection(connectionDirection).?, connectionDirection.opposite(), grid, nodes, nodesMap, depositsMap, allocator);
            connection.seconds += 1;
            connection.depositsMask |= depositsMask;
            return connection;
          };

        unreachable;
      }

      const nodeIndex = nodes.items.len;
      try nodes.append(allocator, .init(null));

      try nodesMap.put(point, nodeIndex);

      var tempNode: Node = .init(null);
      for (utils.valuesOfEnum(Direction)) |connectionDirection|
        if (openDirections.get(connectionDirection))
          tempNode.set(
            connectionDirection,
            try getConnectionFrom(point.nextInDirection(connectionDirection).?, connectionDirection.opposite(), grid, nodes, nodesMap, depositsMap, allocator)
          );

      nodes.items[nodeIndex] = tempNode;

      break :node nodeIndex;
    };

    return .{
      .to = node,
      .toDirection = direction,
      .seconds = 1,
      .depositsMask = depositsMask
    };
  }

  pub fn print(self: Graph) void {
    std.debug.print("Nodes ({d}):\n", .{ self.nodes.len });

    for (self.nodes, 0..self.nodes.len) |node, i| {
      std.debug.print("  {d}.\n", .{ i });
      for (utils.valuesOfEnum(Direction)) |direction|
        if (node.get(direction)) |connection|
          std.debug.print(
            "    -> {t}: {d}, {t}, {d} seconds, {b}\n",
            .{ direction, connection.to, connection.toDirection, connection.seconds, connection.depositsMask }
          );
    }

    std.debug.print(
      "\nStart: {d}, End: {d}, Deposits: {d}\n",
      .{ self.start, self.end, @popCount(self.allDepositsMask) }
    );
  }

  pub fn deinit(self: Graph) void {
    self.allocator.free(self.nodes);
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

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !usize {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const graph: Graph = try .create(input.grid, allocator);
  defer graph.deinit();

  return utils.dijkstra(struct {
    pub const Context = struct { graph: Graph };

    pub const State = struct { node: usize, direction: Direction, depositsMask: DepositsMask };

    pub fn getInitialState(ctx: Context) State {
      return .{ .node = ctx.graph.start, .direction = .L, .depositsMask = 0 };
    }

    pub fn isFinalState(ctx: Context, state: State) bool {
      return state.node == ctx.graph.end and state.depositsMask == ctx.graph.allDepositsMask;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      const connections = ctx.graph.nodes[state.node];

      for (utils.valuesOfEnum(Direction)) |direction|
        if (direction != state.direction)
          if (connections.get(direction)) |connection|
            try dijkstraCtx.enqueue(
              .{
                .node = connection.to,
                .direction = connection.toDirection,
                .depositsMask = state.depositsMask | connection.depositsMask
              },
              distance + connection.seconds
            );
    }
  }, .{ .graph = graph }, allocator);
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !usize {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const graph: Graph = try .create(input.grid, allocator);
  defer graph.deinit();

  const NEEDED_SULPHUR = 2026;

  return utils.dijkstra(struct {
    pub const Context = struct { graph: Graph };

    pub const State = struct { node: usize, direction: Direction, sulphur: usize };

    pub fn getInitialState(ctx: Context) State {
      return .{ .node = ctx.graph.start, .direction = .L, .sulphur = 0 };
    }

    pub fn isFinalState(ctx: Context, state: State) bool {
      return state.node == ctx.graph.end and state.sulphur == NEEDED_SULPHUR;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      const connections = ctx.graph.nodes[state.node];

      for (utils.valuesOfEnum(Direction)) |direction|
        if (direction != state.direction)
          if (connections.get(direction)) |connection|
            try dijkstraCtx.enqueue(
              .{
                .node = connection.to,
                .direction = connection.toDirection,
                .sulphur = @min(NEEDED_SULPHUR, state.sulphur + @popCount(connection.depositsMask))
              },
              distance + connection.seconds
            );
    }
  }, .{ .graph = graph }, allocator);
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !usize {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const graph: Graph = try .create(input.grid, allocator);
  defer graph.deinit();

  const NEEDED_SULPHUR = 2026;

  return utils.dijkstra(struct {
    pub const Context = struct { graph: Graph };

    pub const State = struct { node: usize, direction: Direction, sulphur: usize };

    pub fn getInitialState(ctx: Context) State {
      return .{ .node = ctx.graph.start, .direction = .L, .sulphur = 0 };
    }

    pub fn isFinalState(ctx: Context, state: State) bool {
      return state.node == ctx.graph.end and state.sulphur == NEEDED_SULPHUR;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      const connections = ctx.graph.nodes[state.node];

      for (utils.valuesOfEnum(Direction)) |direction|
        if (direction != state.direction)
          if (connections.get(direction)) |connection|
            try dijkstraCtx.enqueue(
              .{
                .node = connection.to,
                .direction = connection.toDirection,
                .sulphur = @min(NEEDED_SULPHUR, state.sulphur + @popCount(connection.depositsMask))
              },
              distance + connection.seconds
            );
    }
  }, .{ .graph = graph }, allocator);
}

pub const problems = EC.problemsForQuest(.{
  .year = 2026,
  .quest = 15,
  .parts = &.{
    .{ .run = &part1, .expected = 281, .@"test" = .{ .input = TEST_INPUT, .expected = 184 } },
    .{ .run = &part2, .expected = 12233, .@"test" = .{ .input = TEST_INPUT, .expected = 5448 } },
    .{ .run = &part3, .expected = null, .@"test" = .{ .input = TEST_INPUT, .expected = 540320698784 } }
  }
});
