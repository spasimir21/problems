const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\A=4 B=4 C=6 X=3 Y=4 Z=5 M=11
  \\A=8 B=4 C=7 X=8 Y=4 Z=6 M=12
  \\A=2 B=8 C=6 X=2 Y=4 Z=5 M=13
  \\A=5 B=9 C=6 X=8 Y=6 Z=8 M=14
  \\A=5 B=9 C=7 X=6 Y=6 Z=8 M=15
  \\A=8 B=8 C=8 X=6 Y=9 Z=6 M=16
  ,
  \\A=3657 B=3583 C=9716 X=903056852 Y=9283895500 Z=85920867478 M=188
  \\A=6061 B=4425 C=5082 X=731145782 Y=1550090416 Z=87586428967 M=107
  \\A=7818 B=5395 C=9975 X=122388873 Y=4093041057 Z=58606045432 M=102
  \\A=7681 B=9603 C=5681 X=716116871 Y=6421884967 Z=66298999264 M=196
  \\A=7334 B=9016 C=8524 X=297284338 Y=1565962337 Z=86750102612 M=145
};

const Equation = struct {
  A: usize,
  B: usize,
  C: usize,
  X: usize,
  Y: usize,
  Z: usize,
  M: usize,

  pub fn parse(source: []const u8) !Equation {
    var it: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(source);

    return .{
      .A = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .B = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .C = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .X = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .Y = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .Z = try std.fmt.parseUnsigned(usize, it.next().?, 10),
      .M = try std.fmt.parseUnsigned(usize, it.next().?, 10)
    };
  }

  pub fn calculate(self: *const Equation, comptime eni: fn (usize, usize, usize) usize) usize {
    return eni(self.A, self.X, self.M) + eni(self.B, self.Y, self.M) + eni(self.C, self.Z, self.M);
  }
};

fn parseEquations(input: []const u8, allocator: std.mem.Allocator) ![]const Equation {
  var lines = std.mem.tokenizeAny(u8, input, "\r\n");

  const equations = try allocator.alloc(Equation, utils.countRemainingOfIterator(lines));
  errdefer allocator.free(equations);

  for (equations) |*equation| equation.* = try .parse(lines.next().?);

  return equations;
}

fn solveWithEni(comptime eni: fn (usize, usize, usize) usize) Problem.Func {
  return struct {
    fn solve(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      const equations = try parseEquations(input, allocator);
      defer allocator.free(equations);
      
      var result: usize = 0;
      for (equations) |*equation| result = @max(result, equation.calculate(eni));
      return .{ .usize = result };
    }
  }.solve;
}

fn simpleEni(n: usize, exp: usize, mod: usize) usize {
  var result: usize = 0;
  var score: usize = 1;

  for (0..exp) |_| {
    score = (score * n) % mod;
    if (result == 0) result = score
    else result += score * std.math.pow(usize, 10, std.math.log10_int(result) + 1);
  }

  return result;
}

fn powModSM(base: usize, exp: usize, mod: usize) usize {
  const bits = @typeInfo(usize).int.bits - @clz(exp);
  var result: usize = 1;

  var i = bits;
  while (i > 0) {
    i -= 1;
    result *= result;
    if (exp & (@as(usize, 1) <<| i) != 0) result *= base;
    result %= mod;
  }

  return result;
}

fn last5Eni(n: usize, exp: usize, mod: usize) usize {
  var score: usize = powModSM(n, exp - 5, mod);
  var result: usize = 0;

  for (0..5) |_| {
    score = (score * n) % mod;
    if (result == 0) result = score
    else result += score * std.math.pow(usize, 10, std.math.log10_int(result) + 1);
  }

  return result;
}

const MAX_SCORE = 10_000;

const State = struct {
  iteration: usize,
  result: usize
};

const Loop = struct {
  start: usize,
  iterations: usize,
  remainders: usize
};

var stateAtScore: [MAX_SCORE]?State = undefined;

fn remainderSumEni(n: usize, exp: usize, mod: usize) usize {
  @memset(&stateAtScore, null);

  var result: usize = 0;
  var score: usize = 1;

  const loop: Loop = for (0..exp) |i| {
    score = (score * n) % mod;
    result += score;
    
    if (stateAtScore[score]) |state|
      break .{ .start = i, .iterations = i - state.iteration, .remainders = result - state.result }
    else 
      stateAtScore[score] = .{ .iteration = i, .result = result };
  } else return result;

  const remaining: usize = exp - loop.start - 1;

  result += loop.remainders * (remaining / loop.iterations);

  for (0..remaining % loop.iterations) |_| {
    score = (score * n) % mod;
    result += score;
  }

  return result;
}

pub const Quest: EC.Quest = .{
  .quest = 1,
  .parts = &.{
    .{ .run = &solveWithEni(simpleEni), .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 11611972920 } } },
    .{ .run = &solveWithEni(last5Eni), .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 1507702060886 } } },
    .{ .run = &solveWithEni(remainderSumEni), .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 7276515438396 } } }
  }
};
