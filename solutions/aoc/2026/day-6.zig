const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT =
  \\7-8
  \\6-9,8
  \\1-4,6
  \\5-7,6,2
  \\9-2,4
  \\3-1
  \\8-3
  ;

const Connections = [4]?u16;

const Input = struct {
  connections: []const Connections,
  allocator: std.mem.Allocator,
  
  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    const connections = try allocator.alloc(Connections, try getMaxId(source));
    errdefer allocator.free(connections);

    @memset(connections, @splat(null));

    var lines = std.mem.tokenizeAny(u8, source, "\r\n");
    while (lines.next()) |line| {
      var it: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(line);
      const id = (try std.fmt.parseUnsigned(u16, it.next().?, 10)) - 1;
      while (it.next()) |nSource| {
        const n = (try std.fmt.parseUnsigned(u16, nSource, 10)) - 1;
        addConnection(id, n, connections);
        addConnection(n, id, connections);
      }
    }

    return .{ .connections = connections, .allocator = allocator };
  }

  fn getMaxId(source: []const u8) !usize {
    var it: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(source);
    var max: usize = 0;
    while (it.next()) |n| max = @max(max, try std.fmt.parseUnsigned(usize, n, 10));
    return max;
  }

  fn addConnection(from: u16, to: u16, connections: []Connections) void {
    for (&connections[from]) |*conn| {
      if (conn.* == to) break;
      if (conn.* == null) {
        conn.* = to;
        break;
      }
    } else unreachable;
  }

  pub fn deinit(self: *Input) void {
    self.allocator.free(self.connections);
  }
};

fn findUnplacedNeighbour(current: u16, nMissing: usize, connections: []const Connections, placed: []const bool) ?u16 {
  for (connections[current]) |id| {
    if (id == null) return null;
    if (placed[id.?] or std.mem.countScalar(?u16, &connections[id.?], null) != nMissing) continue;
    return id;
  }

  return null;
}

fn buildOuterRing(lights: utils.Matrix(u16), connections: []const Connections, placed: []bool) void {
  var current: u16 = undefined;
  for (connections, 0..) |conns, id|
    if (std.mem.countScalar(?u16, &conns, null) == 2) {
      current = @intCast(id);
      break;
    };

  lights.set(0, 0, current);
  placed[current] = true;

  for (1..lights.width - 1) |x| {
    current = findUnplacedNeighbour(current, 1, connections, placed).?;
    lights.set(x, 0, current);
    placed[current] = true;
  }

  current = findUnplacedNeighbour(current, 2, connections, placed).?;
  lights.set(lights.width - 1, 0, current);
  placed[current] = true;

  for (1..lights.height - 1) |y| {
    current = findUnplacedNeighbour(current, 1, connections, placed).?;
    lights.set(lights.width - 1, y, current);
    placed[current] = true;
  }

  current = findUnplacedNeighbour(current, 2, connections, placed).?;
  lights.set(lights.width - 1, lights.height - 1, current);
  placed[current] = true;

  var x = lights.width - 2;
  while (x > 0) : (x -= 1) {
    current = findUnplacedNeighbour(current, 1, connections, placed).?;
    lights.set(x, lights.height - 1, current);
    placed[current] = true;
  }

  current = findUnplacedNeighbour(current, 2, connections, placed).?;
  lights.set(0, lights.height - 1, current);
  placed[current] = true;

  var y = lights.height - 2;
  while (y > 0) : (y -= 1) {
    current = findUnplacedNeighbour(current, 1, connections, placed).?;
    lights.set(0, y, current);
    placed[current] = true;
  }
}

fn buildRing(n: usize, lights: utils.Matrix(u16), connections: []const Connections, placed: []bool) void {
  for (n..lights.width - n) |x| {
    var neighbour = findUnplacedNeighbour(lights.get(x, n - 1), 0, connections, placed).?;
    lights.set(x, n, neighbour);
    placed[neighbour] = true;

    neighbour = findUnplacedNeighbour(lights.get(x, lights.height - n), 0, connections, placed).?;
    lights.set(x, lights.height - n - 1, neighbour);
    placed[neighbour] = true;
  }

  for (n + 1..lights.height - n - 1) |y| {
    var neighbour = findUnplacedNeighbour(lights.get(n - 1, y), 0, connections, placed).?;
    lights.set(n, y, neighbour);
    placed[neighbour] = true;

    neighbour = findUnplacedNeighbour(lights.get(lights.width - n, y), 0, connections, placed).?;
    lights.set(lights.width - n - 1, y, neighbour);
    placed[neighbour] = true;
  }
}

fn buildGrid(connections: []const Connections, allocator: std.mem.Allocator) !utils.Matrix(u16) {
  const placed = try allocator.alloc(bool, connections.len);
  defer allocator.free(placed);

  @memset(placed, false);
  
  var missing: usize = 0;
  for (connections, 0..) |conns, id|
    if (std.mem.countScalar(?u16, &conns, null) == conns.len) {
      placed[id] = true;
      missing += 1;
    };

  const size = std.math.sqrt(connections.len - missing);

  const lights: utils.Matrix(u16) = try .init(size, size, 0, allocator);
  errdefer lights.deinit(allocator);

  buildOuterRing(lights, connections, placed);
  for (1..size / 2) |n| buildRing(n, lights, connections, placed);

  lights.set(size / 2, size / 2, @intCast(std.mem.indexOfScalar(bool, placed, false).?));

  return lights;
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const grid = try buildGrid(input.connections, allocator);
  defer grid.deinit(allocator);

  return .{ .usize = grid.get(grid.width / 2, grid.height / 2) + 1 };
}

const Point = struct { x: isize, y: isize };

fn getPointOfLight(id: u16, lights: utils.Matrix(u16)) Point {
  const index = std.mem.indexOfScalar(u16, lights.values, id).?;
  return .{
    .x = @intCast(index % lights.width),
    .y = @intCast(index / lights.width)
  };
}

fn getCommonTranslationBetweenSets(a: []const Point, b: []const Point) ?Point {
  std.debug.assert(a.len == b.len and a.len > 0);

  const translation: Point = .{ .x = b[0].x - a[0].x, .y = b[0].y - a[0].y };
  for (a, b) |pa, pb| {
    if (
      pa.x + translation.x != pb.x or
      pa.y + translation.y != pb.y
    ) return null;
  }
  return translation;
}

pub fn applyTransform(initialPoint: Point, rotations: usize, flip: bool, size: usize) Point {
  var point = initialPoint;

  for (0..rotations) |_| {
    const y = utils.asSigned(size) - point.x;
    point = .{ .x = point.y, .y = y };
  }

  if (flip) point.x = utils.asSigned(size - 1) - point.x;

  return point;
}

fn part2(target: u16, comptime referencePoints: []const Point) Problem.Func {
  return struct {
    fn solve(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      var input: Input = try .init(rawInput, allocator);
      defer input.deinit();

      const grid = try buildGrid(input.connections, allocator);
      defer grid.deinit(allocator);

      var points: [referencePoints.len]Point = undefined;
      for (0..referencePoints.len) |id| points[id] = getPointOfLight(@intCast(id), grid);

      const targetPoint = getPointOfLight(target - 1, grid);

      for (0..4) |rotations|
        for ([_]bool { false, true }) |flip| {
          var transformedPoints: [referencePoints.len]Point = undefined;
          for (0..points.len) |i| transformedPoints[i] = applyTransform(points[i], rotations, flip, grid.width);

          const translation = getCommonTranslationBetweenSets(&transformedPoints, referencePoints) orelse continue;
          var transformedTarget = applyTransform(targetPoint, rotations, flip, grid.width);
          transformedTarget.x += translation.x;
          transformedTarget.y += translation.y;

          return .{ .string = try allocator.print("{d},{d}", .{ transformedTarget.x, transformedTarget.y }) };
        };

      unreachable;
    }
  }.solve;
}

pub const Day: AOC.Day = .{
  .day = 6,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 6 } } },
    .{
      .run = &part2(2026, &.{
        .{ .x = 47, .y = 30 },
        .{ .x = 29, .y = 59 },
        .{ .x = 56, .y = 35 }
      }),
      .@"test" = .{
        .input = TEST_INPUT,
        .run = &part2(7, &.{
          .{ .x = 11, .y = 20 },
          .{ .x = 10, .y = 22 },
          .{ .x = 12, .y = 20 }
        }),
        .expected = .{ .string = "12,22" }
      }
    }
  }
};
