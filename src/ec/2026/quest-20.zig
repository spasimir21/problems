const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUTS = .{
  \\5 - 4 = 9 - 8
  \\2 + 1 = 3 + 0
  \\6 + 7 = 4 + 9
  \\1 + 2 = 3 + 4
  ,
  \\10 + 2A = 13 + 27
  \\98 - 54 = 76 - 32
  \\10 + 12 = 30 - 9
  \\20 - 10 = 5 + 5
  ,
  \\4469 - 5934 = 1631 - 2AA7
  \\8471 - 2276 = 4510 + 2736
  \\A767 - 6104 = 1825 + 2538
  \\9961 + 1140 = 5963 + 2974
  \\9188 - 406A = 3598 + 1533
  \\96A6 - 1606 = 4676 - 3524
  \\9114 - 15A2 = 5258 + 2371
  \\7023 - 2209 = 1433 + 3436
  \\921A - 2696 = 2A91 + 3688
  \\8492 - 2055 = 4186 + 3260
  \\1234 + 4567 = 8901 + 2345
};

const SEGMENTS = [_][7]bool {
  .{ true, true, true, false, true, true, true },
  .{ false, false, true, false, false, true, false },
  .{ true, false, true, true, true, false, true },
  .{ true, false, true, true, false, true, true },
  .{ false, true, true, true, false, true, false },
  .{ true, true, false, true, false, true, true },
  .{ true, true, false, true, true, true, true },
  .{ true, false, true, false, false, true, false },
  .{ true, true, true, true, true, true, true },
  .{ true, true, true, true, false, true, true },
  .{ true, true, true, true, true, true, false }
};

const N_SEGMENTS = nSegments: {
  var nSegments: [SEGMENTS.len]usize = @splat(0);
  for (0..SEGMENTS.len) |i| nSegments[i] = std.mem.countScalar(bool, &SEGMENTS[i], true);
  break :nSegments nSegments;
};

const ChangeMatrix = struct {
  remove: [SEGMENTS.len][SEGMENTS.len]bool,
  swap: [SEGMENTS.len][SEGMENTS.len]bool,
  add: [SEGMENTS.len][SEGMENTS.len]bool
};

const CHANGE_MATRIX: ChangeMatrix = changeMatrix: {
  @setEvalBranchQuota(1_000_000);

  var matrix: ChangeMatrix = undefined;

  for (0..SEGMENTS.len) |a|
    for (0..SEGMENTS.len) |b| {
      const segmentsDelta: isize = utils.asSigned(N_SEGMENTS[b]) - utils.asSigned(N_SEGMENTS[a]);
      const differences = utils.countDifferences(bool, &SEGMENTS[a], &SEGMENTS[b]);

      matrix.remove[a][b] = segmentsDelta == -1 and differences == 1;
      matrix.swap[a][b] = segmentsDelta == 0 and differences == 2;
      matrix.add[a][b] = segmentsDelta == 1 and differences == 1;
    };

  break :changeMatrix matrix;
};

const Operation = enum {
  Add,
  Subtract,

  pub fn segments(self: Operation) usize {
    return switch (self) {
      .Add => 2,
      .Subtract => 1
    };
  }
};

const Base11Number = struct {
  raw: []const u8,
  value: isize
};

fn segmentsOfBase11Number(n: Base11Number) usize {
  var segments: usize = 0;
  for (n.raw) |digit| segments += N_SEGMENTS[if (digit == 'A') 10 else digit - '0'];
  return segments;
}

fn encodeBase11Number(n: usize, out: []u8) usize {
  var length: usize = 0;
  var value = n;
  while (true) {
    const digit: u8 = @intCast(value % 11);
    out[length] = @intCast(if (digit == 10) 'A' else '0' + digit);
    length += 1;

    value /= 11;
    if (value == 0) break;
  }

  std.mem.reverse(u8, out[0..length]);
  return length;
}

const EquationSide = struct {
  lhs: Base11Number,
  operation: Operation,
  rhs: Base11Number,

  pub fn result(self: EquationSide) isize {
    return switch (self.operation) {
      .Add => self.lhs.value + self.rhs.value,
      .Subtract => self.lhs.value - self.rhs.value
    };
  }

  pub fn segments(self: EquationSide) usize {
    return
      segmentsOfBase11Number(self.rhs) +
      self.operation.segments() +
      segmentsOfBase11Number(self.lhs);
  }
};

const Equation = struct {
  lhs: EquationSide,
  rhs: EquationSide,

  pub fn isCorrect(self: Equation) bool {
    return self.lhs.result() == self.rhs.result();
  }

  pub fn segments(self: Equation) usize {
    return self.lhs.segments() + 2 + self.rhs.segments();
  }
};

const Input = struct {
  lineIt: std.mem.TokenIterator(u8, .any),

  pub fn init(source: []const u8) Input {
    return .{ .lineIt = std.mem.tokenizeAny(u8, source, "\r\n") };
  }

  fn parseBase11Number(raw: []const u8) Base11Number {
    var value: isize = 0;

    var i: usize = raw.len;
    while (i > 0) {
      i -= 1;
      const digit = raw[i];
      value += @as(isize, if (digit == 'A') 10 else digit - '0') * std.math.pow(isize, 11, @intCast(raw.len - 1 - i));
    }

    return .{ .raw = raw, .value = value };
  }

  fn parseSide(it: *std.mem.SplitIterator(u8, .scalar)) EquationSide {
    return .{
      .lhs = parseBase11Number(it.next().?),
      .operation = if (it.next().?[0] == '+') .Add else .Subtract,
      .rhs = parseBase11Number(it.next().?)
    };
  }

  pub fn next(self: *Input) ?Equation {
    const line = self.lineIt.next() orelse return null;
    var it = std.mem.splitScalar(u8, line, ' ');

    const lhs = parseSide(&it);
    _ = it.next();
    const rhs = parseSide(&it);

    return .{ .lhs = lhs, .rhs = rhs };
  }
};

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var input: Input = .init(rawInput);

  var segments: usize = 0;
  while (input.next()) |equation| {
    if (equation.isCorrect()) segments += equation.segments();
  }

  return .{ .usize = segments };
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput);

  var segments: usize = 0;
  while (input.next()) |equation| {
    if (equation.isCorrect()) segments += equation.segments();
  }

  var encoded: [10]u8 = undefined;
  const encodedLength = encodeBase11Number(segments, &encoded);

  return .{ .ownedString = try allocator.dupe(u8, encoded[0..encodedLength]) };
}

const EquationPart = union (enum) {
  digit: struct {
    index: usize,
    value: *isize,
    digit: u8,
    digitIndex: usize,

    pub fn update(self: @This(), newDigit: u8) void {
      self.value.* +=
        (utils.asSigned(newDigit) - utils.asSigned(self.digit)) *
        std.math.pow(isize, 11, @intCast(self.digitIndex));
    }
  },
  operation: *Operation
};

const EquationPartIterator = struct {
  equation: *Equation,
  digitIndex: usize = 0,
  index: usize = 0,

  pub fn init(equation: *Equation) @This() {
    return .{ .equation = equation };
  }

  pub fn next(self: *@This()) ?EquationPart {
    if (self.index > 5) return null;

    if (self.index == 1) {
      self.index += 1;
      return .{ .operation = &self.equation.lhs.operation };
    }

    if (self.index == 4) {
      self.index += 1;
      return .{ .operation = &self.equation.rhs.operation };
    }

    const number: *Base11Number = switch (self.index) {
      0 => &self.equation.lhs.lhs,
      2 => &self.equation.lhs.rhs,
      3 => &self.equation.rhs.lhs,
      5 => &self.equation.rhs.rhs,
      else => unreachable
    };

    if (self.digitIndex >= number.raw.len) {
      self.digitIndex = 0;
      self.index += 1;
      return self.next();
    }

    const digitIndex = self.digitIndex;
    self.digitIndex += 1;

    const digit = number.raw[number.raw.len - 1 - digitIndex];

    return .{
      .digit = .{
        .index = self.index,
        .value = &number.value,
        .digit = if (digit == 'A') 10 else digit - '0',
        .digitIndex = digitIndex
      }
    };
  }
};

fn canEquationBeCorrectWithExtraSegment(equation: Equation, modifiedPart: EquationPart) bool {
  var newEquation: Equation = equation;

  var partsIt: EquationPartIterator = .init(&newEquation);
  while (partsIt.next()) |part| : (newEquation = equation)
    switch (part) {
      .operation => |operation| {
        if (operation.* != .Subtract) continue;
        operation.* = .Add;
        if (newEquation.isCorrect()) return true;
      },
      .digit => |digit| {
        if (
          modifiedPart == .digit and
          digit.index == modifiedPart.digit.index and
          digit.digitIndex == modifiedPart.digit.digitIndex
        )
          continue;

        for (0..SEGMENTS.len) |newDigit|
          if (CHANGE_MATRIX.add[digit.digit][@intCast(newDigit)]) {
            digit.update(@intCast(newDigit));
            defer newEquation = equation;

            if (newEquation.isCorrect()) return true;
          };
      }
    };

  return false;
}

fn canEquationBeCorrect(equation: Equation) bool {
  if (equation.isCorrect()) return true;

  var newEquation: Equation = equation;

  var partsIt: EquationPartIterator = .init(&newEquation);
  while (partsIt.next()) |part| : (newEquation = equation)
    switch (part) {
      .operation => |operation| {
        if (operation.* != .Add) continue;
        operation.* = .Subtract;
        if (canEquationBeCorrectWithExtraSegment(newEquation, part)) return true;
      },
      .digit => |digit|
        for (0..SEGMENTS.len) |newDigit| {
          if (CHANGE_MATRIX.swap[digit.digit][@intCast(newDigit)]) {
            digit.update(@intCast(newDigit));
            defer newEquation = equation;

            if (newEquation.isCorrect()) return true;
          }

          if (CHANGE_MATRIX.remove[digit.digit][@intCast(newDigit)]) {
            digit.update(@intCast(newDigit));
            defer newEquation = equation;

            if (canEquationBeCorrectWithExtraSegment(newEquation, part)) return true;
          }
        }
    };

  return false;
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput);

  var segments: usize = 0;
  while (input.next()) |equation| {
    if (canEquationBeCorrect(equation)) segments += equation.segments();
  }

  var encoded: [10]u8 = undefined;
  const encodedLength = encodeBase11Number(segments, &encoded);

  return .{ .ownedString = try allocator.dupe(u8, encoded[0..encodedLength]) };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 20,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 75 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 101 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .usize = 693 } } }
  }
});
