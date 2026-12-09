const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\A is at 10606,13707
  \\B is +17,-161 from A
  \\C is -91,+60 from D
  \\E is at 10379,13888
  \\G is +0,-0 from H
  \\SHOVEL is between F and C
  \\F is at 9960,13817
  \\D is between E and B
};

const Point = struct {
  x: f64 = 0,
  y: f64 = 0,

  pub fn subtract(self: Point, other: Point) Point {
    return .{ .x = self.x - other.x, .y = self.y - other.y };
  }

  pub fn mul(self: Point, factor: f64) Point {
    return .{ .x = self.x * factor, .y = self.y * factor };
  }
};

const Constraint = union (enum) {
  exact: struct {
    id: usize,
    position: Point
  },
  offset: struct {
    start: usize,
    end: usize,
    delta: Point
  },
  between: struct {
    start: usize,
    midpoint: usize,
    end: usize
  }
};

fn getIdOf(name: []const u8, idMap: *std.StringHashMap(usize)) !usize {
  return (try idMap.getOrPutValue(name, idMap.count())).value_ptr.*;
}

fn parseConstraints(input: []const u8, idMap: *std.StringHashMap(usize), allocator: std.mem.Allocator) ![]const Constraint {
  var lines = std.mem.tokenizeAny(u8, input, "\r\n");

  const constraints = try allocator.alloc(Constraint, utils.countRemainingOfIterator(lines));
  errdefer allocator.free(constraints);

  var i: usize = 0;
  while (lines.next()) |line| : (i += 1) {
    var numbers: utils.SequenceIterator(u8, utils.isBase10DigitOrSign) = .init(line);
    var names: utils.SequenceIterator(u8, std.ascii.isUpper) = .init(line);

    constraints[i] =
      if (std.mem.indexOf(u8, line, " is between ")) |_|
        .{
          .between = .{
            .midpoint = try getIdOf(names.next().?, idMap),
            .start = try getIdOf(names.next().?, idMap),
            .end = try getIdOf(names.next().?, idMap)
          }
        }
      else if (std.mem.indexOf(u8, line, " from ")) |_|
        .{
          .offset = .{
            .end = try getIdOf(names.next().?, idMap),
            .start = try getIdOf(names.next().?, idMap),
            .delta = .{
              .x = try std.fmt.parseFloat(f64, numbers.next().?),
              .y = try std.fmt.parseFloat(f64, numbers.next().?)
            }
          }
        }
      else
        .{
          .exact = .{
            .id = try getIdOf(names.next().?, idMap),
            .position = .{
              .x = try std.fmt.parseFloat(f64, numbers.next().?),
              .y = try std.fmt.parseFloat(f64, numbers.next().?)
            }
          }
        };
  }

  return constraints;
}

fn solveForTarget(comptime target: []const u8) Problem.Func {
  return struct {
    fn solve(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      var idMap: std.StringHashMap(usize) = .init(allocator);
      defer idMap.deinit();

      const constraints = try parseConstraints(input, &idMap, allocator);
      defer allocator.free(constraints);
      
      const nPoints = idMap.count();

      const answers = try allocator.alloc(Point, constraints.len);
      defer allocator.free(answers);

      const coefficients: utils.Matrix(f64) = try .init(nPoints, constraints.len, 0, allocator);
      defer coefficients.deinit(allocator);

      for (constraints, 0..) |constraint, i|
        switch (constraint) {
          .exact => |exact| {
            coefficients.set(exact.id, i, 1);
            answers[i] = exact.position;
          },
          .offset => |offset| {
            coefficients.set(offset.start, i, -1);
            coefficients.set(offset.end, i, 1);
            answers[i] = offset.delta;
          },
          .between => |between| {
            coefficients.set(between.start, i, 0.5);
            coefficients.set(between.end, i, 0.5);
            coefficients.set(between.midpoint, i, -1);
            answers[i] = .{};
          }
        };

      const pivots = try allocator.alloc(?usize, nPoints);
      defer allocator.free(pivots);

      @memset(pivots, null);

      for (0..constraints.len) |i| {
        const coefficientsI = coefficients.row(i);

        const pivot =
          pivot: for (coefficientsI, 0..) |coeff, k| {
            if (coeff == 0 or pivots[k] != null) continue;
            break :pivot k;
          } else continue;

        pivots[pivot] = i;

        const normalizeFactor = 1 / coefficientsI[pivot];
        for (coefficientsI) |*coeff| coeff.* *= normalizeFactor;
        answers[i] = answers[i].mul(normalizeFactor);

        for (0..constraints.len) |j| {
          const coefficientsJ = coefficients.row(j);
          if (i == j or coefficientsJ[pivot] == 0) continue;

          const factor = coefficientsJ[pivot];
          for (coefficientsJ, 0..) |*coeff, k| coeff.* -= coefficientsI[k] * factor;
          answers[j] = answers[j].subtract(answers[i].mul(factor));
        }
      }

      const targetId = idMap.get(target).?;
      const answer = answers[pivots[targetId].?];
      return .{ .string = try allocator.print("{d},{d}", .{ @round(answer.x), @round(answer.y) }) };
    }
  }.solve;
}

pub const Day: AOC.Day = .{
  .day = 7,
  .parts = &.{
    .{ .run = &solveForTarget("SHOVEL"), .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .string = "10185,13797" } } },
    .{ .run = &solveForTarget("X") }
  }
};
