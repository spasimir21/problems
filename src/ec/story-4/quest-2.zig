const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUT =
  \\START=[5,0]
  \\A=[0,0]
  \\B=[10,0]
  \\C=[5,10]
  \\MOVES=ABCCBABCA
  ;

const Point = struct {
  x: isize,
  y: isize,

  pub fn midpoint(self: Point, other: Point) Point {
    return .{ .x = @divFloor(self.x + other.x, 2), .y = @divFloor(self.y + other.y, 2) };
  }
};

const Input = struct {
  points: std.AutoHashMap(u8, Point),
  moves: ?[]const u8,
  start: Point,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var points: std.AutoHashMap(u8, Point) = .init(allocator);
    errdefer points.deinit();

    var lineIt = std.mem.tokenizeAny(u8, source, "\r\n");
    var moves: ?[]const u8 = null;
    var start: ?Point = null;
    while (lineIt.next()) |line| {
      if (std.mem.startsWith(u8, line, "MOVES=")) {
        moves = line[6..];
        break;
      }

      var it: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(line);
      const point: Point = .{
        .x = try std.fmt.parseUnsigned(isize, it.next().?, 10),
        .y = try std.fmt.parseUnsigned(isize, it.next().?, 10)
      };
    
      if (std.mem.startsWith(u8, line, "START=")) start = point
      else try points.put(line[0], point);
    }

    return .{
      .points = points,
      .moves = moves,
      .start = start orelse return error.InvalidInput
    };
  }

  pub fn deinit(self: *Input) void {
    self.points.deinit();
  }
};

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var illuminated: std.AutoHashMap(Point, void) = .init(allocator);
  defer illuminated.deinit();

  try illuminated.put(input.start, {});

  var position = input.start;
  for (input.moves orelse return error.InvalidInput) |move| {
    position = position.midpoint(input.points.get(move).?);
    try illuminated.put(position, {});
  }

  return .{ .usize = illuminated.count() };
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var illuminated: std.AutoHashMap(Point, void) = .init(allocator);
  defer illuminated.deinit();

  try illuminated.put(input.start, {});

  var position = input.start;
  for (input.moves orelse return error.InvalidInput) |move| {
    position = position.midpoint(input.points.get(move).?);
    try illuminated.put(position, {});
  }

  var firefly: std.AutoHashMap(Point, void) = .init(allocator);
  defer firefly.deinit();

  var it = illuminated.keyIterator();
  while (it.next()) |point| {
    try firefly.put(.{ .x = point.x - 1, .y = point.y }, {});
    try firefly.put(.{ .x = point.x + 1, .y = point.y }, {});
    try firefly.put(.{ .x = point.x, .y = point.y - 1 }, {});
    try firefly.put(.{ .x = point.x, .y = point.y + 1 }, {});
  }

  it = illuminated.keyIterator();
  while (it.next()) |point| _ = firefly.remove(point.*);

  return .{ .usize = firefly.count() };
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var illuminated: std.AutoHashMap(Point, void) = .init(allocator);
  defer illuminated.deinit();

  try illuminated.put(input.start, {});

  var points: std.ArrayList(Point) = .empty;
  defer points.deinit(allocator);

  try points.append(allocator, input.start);

  var nextPoints: std.ArrayList(Point) = .empty;
  defer nextPoints.deinit(allocator);

  while (true) {
    for (points.items) |point| {
      var pois = input.points.valueIterator();
      while (pois.next()) |poi| {
        const entry = try illuminated.getOrPut(point.midpoint(poi.*));
        if (!entry.found_existing) try nextPoints.append(allocator, entry.key_ptr.*);
      }
    }

    if (nextPoints.items.len == 0) break;
    std.mem.swap(std.ArrayList(Point), &points, &nextPoints);
    nextPoints.clearRetainingCapacity();
  }

  var firefly: std.AutoHashMap(Point, void) = .init(allocator);
  defer firefly.deinit();

  var it = illuminated.keyIterator();
  while (it.next()) |point| {
    try firefly.put(.{ .x = point.x - 1, .y = point.y }, {});
    try firefly.put(.{ .x = point.x + 1, .y = point.y }, {});
    try firefly.put(.{ .x = point.x, .y = point.y - 1 }, {});
    try firefly.put(.{ .x = point.x, .y = point.y + 1 }, {});
  }

  it = illuminated.keyIterator();
  while (it.next()) |point| _ = firefly.remove(point.*);

  return .{ .usize = firefly.count() };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .story = 4 },
  .quest = 2,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 8 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 25 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 42 } } }
  }
});
