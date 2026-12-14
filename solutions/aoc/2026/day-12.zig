const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT =
  \\Room "T":
  \\
  \\92tt9
  \\2929t
  \\TTt2T
  \\ttt29
  \\99t9t
  \\
  \\##.##
  \\##..#
  \\..#..
  \\#...#
  \\##.##
  \\
  \\
  \\Room "t":
  \\
  \\t9tt9
  \\9t2tt
  \\t9t9t
  \\tt22t
  \\9tt29
  \\
  \\##.##
  \\##..#
  \\..#..
  \\#..##
  \\##.##
  \\
  \\
  \\Room "9":
  \\
  \\92229
  \\ttt9t
  \\t2ttt
  \\t9t29
  \\9tt9t
  \\
  \\##.##
  \\###.#
  \\..#..
  \\#.###
  \\##.##
  \\
  \\
  \\Room "2":
  \\
  \\92299
  \\222t2
  \\222t2
  \\9t222
  \\29229
  \\
  \\##.##
  \\#..##
  \\..#..
  \\##..#
  \\##.##
  ;

const Room = struct {
  name: u8,
  recursive: utils.Matrix(u8),
  mundane: utils.Matrix(bool),

  pub fn deinit(self: Room, allocator: std.mem.Allocator) void {
    self.recursive.deinit(allocator);
    self.mundane.deinit(allocator);
  }

  pub fn parse(lines: *std.mem.SplitIterator(u8, .sequence), allocator: std.mem.Allocator) !Room {
    const name = lines.next().?["Room \"".len];
    _ = lines.next();

    const recursive: utils.Matrix(u8) = try .init(lines.peek().?.len, utils.countUntilEmptyOfIterator(lines.*), 0, allocator);
    errdefer recursive.deinit(allocator);

    for (0..recursive.height) |y| {
      const line = lines.next().?;
      for (line, 0..) |room, x| recursive.set(x, y, room);
    }
    _ = lines.next();

    const mundane: utils.Matrix(bool) = try .init(lines.peek().?.len, utils.countUntilEmptyOfIterator(lines.*), false, allocator);
    errdefer mundane.deinit(allocator);

    for (0..mundane.height) |y| {
      const line = lines.next().?;
      for (line, 0..) |cell, x| mundane.set(x, y, cell == '.');
    }
    _ = lines.next();
    _ = lines.next();

    return .{ .name = name, .recursive = recursive, .mundane = mundane };
  }
};

const Input = struct {
  rooms: []const Room,
  allocator: std.mem.Allocator,

  pub fn init(rawInput: []const u8, allocator: std.mem.Allocator) !Input {
    var rooms: std.ArrayList(Room) = .empty;
    defer rooms.deinit(allocator);

    errdefer for (rooms.items) |room| room.deinit(allocator);

    var lines = utils.splitLines(rawInput);
    while (lines.peek()) |_| try rooms.append(allocator, try .parse(&lines, allocator));

    return .{ .rooms = try rooms.toOwnedSlice(allocator), .allocator = allocator };
  }

  pub fn deinit(self: *Input) void {
    for (self.rooms) |room| room.deinit(self.allocator);
    self.allocator.free(self.rooms);
  }
};

const Distances = struct {
  NW: usize,
  NE: usize,
  NS: usize,
  SE: usize,
  SW: usize,
  EW: usize
};

fn getDistanceBetweenInMundane(s: usize, t: usize, mundane: utils.Matrix(bool), allocator: std.mem.Allocator) !usize {
  const sx = s % mundane.width;
  const sy = s / mundane.width;
  const tx = t % mundane.width;
  const ty = t / mundane.width;
  
  return utils.dijkstra(struct {
    pub const Context = struct {
      tx: usize,
      ty: usize,
      mundane: utils.Matrix(bool)
    };

    pub const State = struct { x: usize, y: usize };

    pub fn isEndState(ctx: Context, state: State) bool {
      return state.x == ctx.tx and state.y == ctx.ty;
    }

    pub fn enqueueConnectedStates(ctx: Context, state: State, distance: usize, dijkstraCtx: anytype) !void {
      if (state.x > 0 and ctx.mundane.get(state.x - 1, state.y))
        try dijkstraCtx.enqueue(.{ .x = state.x - 1, .y = state.y }, distance + 1);

      if (state.x < ctx.mundane.width - 1 and ctx.mundane.get(state.x + 1, state.y))
        try dijkstraCtx.enqueue(.{ .x = state.x + 1, .y = state.y }, distance + 1);

      if (state.y > 0 and ctx.mundane.get(state.x, state.y - 1))
        try dijkstraCtx.enqueue(.{ .x = state.x, .y = state.y - 1 }, distance + 1);

      if (state.y < ctx.mundane.height - 1 and ctx.mundane.get(state.x, state.y + 1))
        try dijkstraCtx.enqueue(.{ .x = state.x, .y = state.y + 1 }, distance + 1);
    }
  }, .{ .x = sx, .y = sy }, .{ .tx = tx, .ty = ty, .mundane = mundane }, allocator) catch |err| switch (err) {
    error.NoPathFound => std.math.maxInt(usize),
    else => err
  };
}

fn getDistancesOfMundaneRoom(mundane: utils.Matrix(bool), allocator: std.mem.Allocator) !Distances {
  const N = mundane.index(mundane.width / 2, 0);
  const S = mundane.index(mundane.width / 2, mundane.height - 1);
  const W = mundane.index(0, mundane.height / 2);
  const E = mundane.index(mundane.width - 1, mundane.height / 2);

  return .{
    .NW = try getDistanceBetweenInMundane(N, W, mundane, allocator),
    .NE = try getDistanceBetweenInMundane(N, E, mundane, allocator),
    .NS = try getDistanceBetweenInMundane(N, S, mundane, allocator),
    .SE = try getDistanceBetweenInMundane(S, E, mundane, allocator),
    .SW = try getDistanceBetweenInMundane(S, W, mundane, allocator),
    .EW = try getDistanceBetweenInMundane(E, W, mundane, allocator)
  };
}

const Edge = struct {
  x: usize,
  y: usize,
  side: enum { North, West },

  pub fn eql(self: Edge, other: Edge) bool {
    return std.meta.eql(self, other);
  }
};

fn getDistanceBetweenInRecursive(
  start: Edge,
  target: Edge,
  recursive: utils.Matrix(u8),
  distances: *const std.AutoHashMap(u8, Distances),
  allocator: std.mem.Allocator
) !usize {
  return (utils.dijkstra(struct {
    pub const Context = struct {
      target: Edge,
      recursive: utils.Matrix(u8),
      distances: *const std.AutoHashMap(u8, Distances),

      pub fn distancesAt(self: *const Context, x: usize, y: usize) Distances {
        return self.distances.get(self.recursive.get(x, y)).?;
      }
    };

    pub const State = Edge;

    pub fn isEndState(ctx: Context, state: State) bool {
      return state.eql(ctx.target);
    }

    fn enqueue(
      dijkstraCtx: anytype,
      state: State,
      distance: usize,
      edge: usize
    ) !void {
      if (edge == std.math.maxInt(usize)) return;
      try dijkstraCtx.enqueue(state, distance + edge + 1);
    }

    pub fn enqueueConnectedStates(
      ctx: Context,
      state: State,
      distance: usize,
      dijkstraCtx: anytype
    ) !void {
      switch (state.side) {
        .North => {
          if (state.y < ctx.recursive.height) {
            const d = ctx.distancesAt(state.x, state.y);

            if (d.NW < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x, .y = state.y, .side = .West },
                distance + d.NW + 1
              );

            if (d.NS < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x, .y = state.y + 1, .side = .North },
                distance + d.NS + 1
              );

            if (state.x < ctx.recursive.width and d.NE < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x + 1, .y = state.y, .side = .West },
                distance + d.NE + 1
              );
          }

          if (state.y > 0) {
            const d = ctx.distancesAt(state.x, state.y - 1);

            if (d.SW < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x, .y = state.y - 1, .side = .West },
                distance + d.SW + 1
              );

            if (d.NS < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x, .y = state.y - 1, .side = .North },
                distance + d.NS + 1
              );

            if (state.x < ctx.recursive.width and d.SE < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x + 1, .y = state.y - 1, .side = .West },
                distance + d.SE + 1
              );
          }
        },
        .West => {
          if (state.x < ctx.recursive.width) {
            const d = ctx.distancesAt(state.x, state.y);

            if (d.NW < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x, .y = state.y, .side = .North },
                distance + d.NW + 1
              );

            if (state.y < ctx.recursive.height and d.SW < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x, .y = state.y + 1, .side = .North },
                distance + d.SW + 1
              );

            if (d.EW < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x + 1, .y = state.y, .side = .West },
                distance + d.EW + 1
              );
          }

          if (state.x > 0) {
            const d = ctx.distancesAt(state.x - 1, state.y);

            if (d.EW < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x - 1, .y = state.y, .side = .West },
                distance + d.EW + 1
              );

            if (d.NE < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x - 1, .y = state.y, .side = .North },
                distance + d.NE + 1
              );

            if (state.y < ctx.recursive.height and d.SE < std.math.maxInt(usize))
              try dijkstraCtx.enqueue(
                .{ .x = state.x - 1, .y = state.y + 1, .side = .North },
                distance + d.SE + 1
              );
          }
        }
      }
    }
  }, start, .{ .target = target, .recursive = recursive, .distances = distances }, allocator) catch |err| return switch (err) {
    error.NoPathFound => std.math.maxInt(usize),
    else => err
  }) - 1;
}

fn getDistancesOfRecursiveRoom(recursive: utils.Matrix(u8), distances: *const std.AutoHashMap(u8, Distances), allocator: std.mem.Allocator) !Distances {
  const N: Edge = .{ .x = recursive.width / 2, .y = 0, .side = .North };
  const S: Edge = .{ .x = recursive.width / 2, .y = recursive.height, .side = .North };
  const W: Edge = .{ .x = 0, .y = recursive.height / 2, .side = .West };
  const E: Edge = .{ .x = recursive.width, .y = recursive.height / 2, .side = .West };

  return .{
    .NW = try getDistanceBetweenInRecursive(N, W, recursive, distances, allocator),
    .NE = try getDistanceBetweenInRecursive(N, E, recursive, distances, allocator),
    .NS = try getDistanceBetweenInRecursive(N, S, recursive, distances, allocator),
    .SE = try getDistanceBetweenInRecursive(S, E, recursive, distances, allocator),
    .SW = try getDistanceBetweenInRecursive(S, W, recursive, distances, allocator),
    .EW = try getDistanceBetweenInRecursive(E, W, recursive, distances, allocator)
  };
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();
  
  var distances: std.AutoHashMap(u8, Distances) = .init(allocator);
  defer distances.deinit();

  var nextDistances: std.AutoHashMap(u8, Distances) = .init(allocator);
  defer nextDistances.deinit();

  for (input.rooms) |room|
    try distances.put(room.name, try getDistancesOfMundaneRoom(room.mundane, allocator));

  for (0..9) |_| {
    for (input.rooms) |room|
      try nextDistances.put(room.name, try getDistancesOfRecursiveRoom(room.recursive, &distances, allocator));

    std.mem.swap(std.AutoHashMap(u8, Distances), &distances, &nextDistances);
    nextDistances.clearRetainingCapacity();
  }

  return .{ .usize = distances.get('T').?.EW };
}

pub const Day: AOC.Day = .{
  .day = 12,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 19472200 } } }
  }
};
