const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUTS = .{
  \\hands 6:8:12
  \\direction CW:CCW:CW
  \\current 1:2:2
  \\move 10:12:20
  ,
  \\hands 6:8:12
  \\direction CW:CCW:CW
  \\current 2:4:8
  \\move 9:7:4
  \\
  \\hands 6:8:12
  \\direction CW:CCW:CW
  \\current 1:2:2
  \\move 10:12:15
  \\
  \\hands 6:8:12
  \\direction CW:CCW:CW
  \\current 1:2:2
  \\move 10:12:20
};

const Direction = enum { CW, CCW };

const Hand = struct {
  hands: usize,
  direction: Direction,
  current: usize,
  move: usize
};

const Clock = []const Hand;

const Input = struct {
  lineIt: std.mem.TokenIterator(u8, .any),

  hands: std.ArrayList(Hand) = .empty,
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    return .{ .lineIt = std.mem.tokenizeAny(u8, source, "\r\n"), .allocator = allocator };
  }

  fn parseLine(comptime field: []const u8, line: []const u8, hands: []Hand, comptime parse: fn ([]const u8) anyerror!@FieldType(Hand, field)) !void {
    const prefix = field ++ " ";
    std.debug.assert(std.mem.startsWith(u8, line, prefix));

    var it = std.mem.splitScalar(u8, line[prefix.len..], ':');
    var index: usize = 0;
    while (it.next()) |property| : (index += 1) @field(hands[index], field) = try parse(property);
  }

  fn parseUnsigned(source: []const u8) !usize {
    return std.fmt.parseUnsigned(usize, source, 10);
  }

  fn parseDirection(source: []const u8) !Direction {
    return std.meta.stringToEnum(Direction, source) orelse error.InvalidInput;
  }

  fn next(self: *Input) !?Clock {
    const firstLine = self.lineIt.next() orelse return null;

    const nHands = std.mem.countScalar(u8, firstLine, ':') + 1;
    self.hands.clearRetainingCapacity();
    for (0..nHands) |_| try self.hands.append(self.allocator, undefined);

    const hands = self.hands.items;

    try parseLine("hands", firstLine, hands, parseUnsigned);
    try parseLine("direction", self.lineIt.next().?, hands, parseDirection);
    try parseLine("current", self.lineIt.next().?, hands, parseUnsigned);
    try parseLine("move", self.lineIt.next().?, hands, parseUnsigned);

    return hands;
  }

  pub fn deinit(self: *Input) void {
    self.hands.deinit(self.allocator);
  }
};

fn getPositions(clock: Clock) usize {
  var positions: usize = 1;
  for (clock) |hand| positions = std.math.lcm(positions, hand.hands);
  return positions;
}

fn getAngleAt(hand: Hand, positions: usize, t: usize) isize {
  return
    (
      utils.asSigned(hand.current) +
      utils.asSigned(@min(t, hand.move)) * @as(isize, if (hand.direction == .CW) 1 else -1)
    )
      * utils.asSigned(positions / hand.hands);
}

fn getRelativeAngleAt(a: Hand, b: Hand, positions: usize, t: usize) isize {
  return getAngleAt(a, positions, t) - getAngleAt(b, positions, t);
}

fn getHitsInRange(start: isize, end: isize, positions: usize) !usize {
  var a = start;
  var b = end;
  if (a == b) return 0;

  if (a > b) {
    a -= 1;
    std.mem.swap(isize, &a, &b);
  } else a += 1;

  return utils.asUnsigned(try std.math.divFloor(isize, b, @intCast(positions)) - try std.math.divCeil(isize, a, @intCast(positions)) + 1);
}

fn getHitsOfPair(a: Hand, b: Hand, positions: usize) !usize {
  return
    try getHitsInRange(
      getRelativeAngleAt(a, b, positions, 0),
      getRelativeAngleAt(a, b, positions, @min(a.move, b.move)),
      positions
    ) +
    try getHitsInRange(
      getRelativeAngleAt(a, b, positions, @min(a.move, b.move)),
      getRelativeAngleAt(a, b, positions, @max(a.move, b.move)),
      positions
    );
}

fn getCalibration(clock: Clock) !usize {
  const positions = getPositions(clock);

  var hits: usize = 0;
  for (0..clock.len) |i|
    for (i + 1..clock.len) |j| {
      hits += try getHitsOfPair(clock[i], clock[j], positions);
    };

  return hits;
}

fn solve(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var hits: usize = 0;
  while (try input.next()) |clock| hits += try getCalibration(clock);
  return .{ .usize = hits };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 13,
  .parts = &.{
    .{ .run = &solve, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 9 } } },
    .{ .run = &solve, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 21 } } },
    .{ .run = &solve }
  }
});
