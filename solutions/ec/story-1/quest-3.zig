const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\x=1 y=2
  \\x=2 y=3
  \\x=3 y=4
  \\x=4 y=4
  ,
  \\x=3 y=1
  \\x=3 y=9
  \\x=1 y=5
  \\x=4 y=10
  \\x=5 y=3
};

const Point = struct {
  x: usize,
  y: usize,

  pub fn parse(source: []const u8) !Point {
    var it: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(source);

    return .{
      .x = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .y = try std.fmt.parseUnsigned(usize, it.next().?, 10)
    };
  }

  pub fn snail(self: Point) Snail {
    return .{
      .track = self.x + self.y - 1,
      .position = self.x - 1
    };
  }

  pub fn checksum(self: Point) usize {
    return self.x + self.y * 100;
  }
};

const Snail = struct {
  track: usize,
  position: usize,

  pub fn point(self: Snail) Point {
    return .{
      .x = self.position + 1,
      .y = self.track - self.position
    };
  }

  pub fn simulate(self: Snail, days: usize) Snail {
    return .{
      .track = self.track,
      .position = (self.position + days) % self.track
    };
  }

  pub fn isAtGoldLine(self: Snail) bool {
    return self.position + 1 == self.track;
  }
};

fn parsePoints(input: []const u8, allocator: std.mem.Allocator) ![]const Point {
  var lines = std.mem.tokenizeAny(u8, input, "\r\n");

  const points = try allocator.alloc(Point, utils.countRemainingOfIterator(lines));
  errdefer allocator.free(points);

  for (points) |*point| point.* = try .parse(lines.next().?);

  return points;
}

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const points = try parsePoints(input, allocator);
  defer allocator.free(points);
  
  var checksum: usize = 0;
  for (points) |point| checksum += point.snail().simulate(100).point().checksum();
  return .{ .usize = checksum };
}

fn part2and3(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const points = try parsePoints(input, allocator);
  defer allocator.free(points);

  const snails = try allocator.alloc(Snail, points.len);
  defer allocator.free(snails);

  for (snails, points) |*snail, point| snail.* = point.snail();

  var period: usize = 1;
  var days: usize = 0;
  for (snails) |snail| {
    while (!snail.simulate(days).isAtGoldLine()) days += period;
    if (period % snail.track != 0) period *= snail.track;
  }
  
  return .{ .usize = days };
}

pub const Quest: EC.Quest = .{
  .quest = 3,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 1310 } } },
    .{ .run = &part2and3, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 13659 } } },
    .{ .run = &part2and3 }
  }
};
