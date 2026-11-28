const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUT =
  \\1,1,1,1,1
  \\5,1,2,3,4,5,1,2,3,4
  \\2,1,1,2,1,1,2,1,1,2,1,1
  \\5,1,2,1,2,7,1,2,1,2,7,1,2,1,2
  ;

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var visited: std.AutoHashMap(usize, void) = .init(allocator);
  defer visited.deinit();

  var result: usize = 0;

  var lines = std.mem.tokenizeAny(u8, input, "\r\n");
  while (lines.next()) |line| {
    visited.clearRetainingCapacity();
    var position: usize = 0;

    var it = std.mem.splitScalar(u8, line, ',');
    while (it.next()) |jumpStr| {
      const jump = try std.fmt.parseUnsigned(usize, jumpStr, 10);

      if (jump >= position or visited.contains(position - jump)) position += jump
      else position -= jump;

      try visited.put(position, {});
    }

    result += position;
  }

  return .{ .usize = result };
}

fn part2(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var visited: std.AutoHashMap(usize, void) = .init(allocator);
  defer visited.deinit();

  var result: usize = 0;

  var lines = std.mem.tokenizeAny(u8, input, "\r\n");
  while (lines.next()) |line| {
    visited.clearRetainingCapacity();
    var position: usize = 0;

    var it = std.mem.splitScalar(u8, line, ',');
    while (it.next()) |jumpStr| {
      const jump = try std.fmt.parseUnsigned(usize, jumpStr, 10);

      if (jump < position and !visited.contains(position - jump)) position -= jump
      else {
        position += jump;
        while (visited.contains(position)) position += 1;
      }

      try visited.put(position, {});
    }

    result += position;
  }

  return .{ .usize = result };
}

const Arc = struct {
  start: usize,
  end: usize,
  
  pub fn crosses(self: Arc, other: Arc) bool {
    const contain =
      (self.start < other.start and self.end > other.end) or
      (other.start < self.start and other.end > self.end);

    const overlap = self.start < other.end and self.end > other.start;

    return overlap and !contain;
  }
};

fn part3(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var arcs: std.ArrayList(Arc) = .empty;
  defer arcs.deinit(allocator);

  var otherArcs: std.ArrayList(Arc) = .empty;
  defer otherArcs.deinit(allocator);

  var visited: std.AutoHashMap(usize, void) = .init(allocator);
  defer visited.deinit();

  var result: usize = 0;

  var lines = std.mem.tokenizeAny(u8, input, "\r\n");
  while (lines.next()) |line| {
    arcs.clearRetainingCapacity();
    otherArcs.clearRetainingCapacity();
    visited.clearRetainingCapacity();
    var position: usize = 0;

    var it = std.mem.splitScalar(u8, line, ',');
    while (it.next()) |jumpStr| : (try visited.put(position, {})) {
      const jump = try std.fmt.parseUnsigned(usize, jumpStr, 10);

      if (jump < position and !visited.contains(position - jump)) {
        const arc: Arc = .{ .start = position - jump, .end = position };

        for (arcs.items) |other| {
          if (arc.crosses(other)) break;
        } else {
          try arcs.append(allocator, arc);
          position -= jump;
          std.mem.swap(std.ArrayList(Arc), &arcs, &otherArcs);
          continue;
        }
      }

      var maxEnd: usize = std.math.maxInt(usize);
      for (arcs.items) |arc|
        if (position >= arc.start and position < arc.end) {
          maxEnd = @min(maxEnd, arc.end);
        };

      if (position + jump > maxEnd) continue;

      for (position + jump..maxEnd) |end| {
        if (visited.contains(end)) continue;

        const arc: Arc = .{ .start = position, .end = end };

        for (arcs.items) |other| {
          if (arc.crosses(other)) break;
        } else {
          try arcs.append(allocator, arc);
          position = end;
          std.mem.swap(std.ArrayList(Arc), &arcs, &otherArcs);
          break;
        }
      }
    }

    result += position;
  }

  return .{ .usize = result };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .story = 4 },
  .quest = 1,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 34 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 43 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 27 } } }
  }
});
