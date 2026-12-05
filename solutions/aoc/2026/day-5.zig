const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT = "[9] [*9] [/2] [1->9] [oct] [bksp]";

const Button = union (enum) {
  append: u8,
  multiply: u8,
  divide: u8,
  replace: struct { old: u8, new: u8 },
  octal: void,
  backspace: void,

  pub fn parse(source: []const u8) Button {
    std.debug.assert(std.mem.startsWith(u8, source, "[") and std.mem.endsWith(u8, source, "]"));

    if (std.mem.eql(u8, source, "[bksp]")) return .backspace;
    if (std.mem.eql(u8, source, "[oct]")) return .octal;
    if (std.mem.startsWith(u8, source, "[*")) return .{ .multiply = source[2] - '0' };
    if (std.mem.startsWith(u8, source, "[/")) return .{ .divide = source[2] - '0' };
    if (std.mem.indexOf(u8, source, "->") != null) return .{ .replace = .{ .old = source[1] - '0', .new = source[4] - '0' } };
    return .{ .append = source[1] - '0' };
  }

  pub fn apply(self: Button, value: usize) usize {
    switch (self) {
      .append => |n| return value * 10 + n,
      .multiply => |n| return value * n,
      .divide => |n| return value / n,
      .replace => |replace| {
        var result: usize = 0;
        var n = value;

        var i: usize = 0;
        while (true) : (i += 1) {
          const digit = n % 10;
          n /= 10;

          result += (if (digit == replace.old) replace.new else digit) * std.math.pow(usize, 10, i);
          if (n == 0) break;
        }

        return result;
      },
      .octal => {
        var result: usize = 0;
        var n = value;

        var i: usize = 0;
        while (true) : (i += 1) {
          const digit = n % 8;
          n /= 8;

          result += digit * std.math.pow(usize, 10, i);
          if (n == 0) break;
        }

        return result;
      },
      .backspace => return value / 10
    }
  }
};

fn parseButtons(input: []const u8, allocator: std.mem.Allocator) ![]const Button {
  var buttons: std.ArrayList(Button) = .empty;
  defer buttons.deinit(allocator);

  var it = std.mem.tokenizeAny(u8, input, " \r\n");
  while (it.next()) |source| try buttons.append(allocator, .parse(source));

  return buttons.toOwnedSlice(allocator);
}

const MAX_VALUE = 9999;

fn checkAllButtonCombinations(
  n: usize,
  presses: usize,
  maxPresses: usize,
  buttons: []const Button,
  seen: []bool,
  sum: *usize
) !void {
  if (presses == maxPresses) return;
  for (buttons) |button| {
    const value = button.apply(n);
    
    if (!seen[value]) {
      seen[value] = true;
      sum.* += value;
    }

    try checkAllButtonCombinations(value, presses + 1, maxPresses, buttons, seen, sum);
  }
}

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const buttons = try parseButtons(input, allocator);
  defer allocator.free(buttons);

  const seen = try allocator.alloc(bool, MAX_VALUE + 1);
  defer allocator.free(seen);

  @memset(seen, false);

  var sum: usize = 0;
  try checkAllButtonCombinations(0, 0, 3, buttons, seen, &sum);

  return .{ .usize = sum };
}

fn checkAllUniqueNumbers(
  n: usize,
  max: usize,
  buttons: []const Button,
  seen: []bool,
  sum: *usize
) !void {
  for (buttons) |button| {
    const value = button.apply(n);
    if (value > max or seen[value]) continue;

    seen[value] = true;
    sum.* += value;

    try checkAllUniqueNumbers(value, max, buttons, seen, sum);
  }
}

fn part2(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const buttons = try parseButtons(input, allocator);
  defer allocator.free(buttons);

  const seen = try allocator.alloc(bool, MAX_VALUE + 1);
  defer allocator.free(seen);

  @memset(seen, false);

  var sum: usize = 0;
  try checkAllUniqueNumbers(0, MAX_VALUE, buttons, seen, &sum);

  return .{ .usize = sum };
}

pub const Day: AOC.Day = .{
  .day = 5,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 4268 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 35332647 } } }
  }
};
