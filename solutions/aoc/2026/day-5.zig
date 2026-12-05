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

fn checkAllButtonCombinations(
  n: usize,
  presses: usize,
  maxPresses: usize,
  buttons: []const Button,
  seen: *std.AutoHashMap(usize, void)
) !void {
  if (presses == maxPresses) return;
  for (buttons) |button| {
    const value = button.apply(n);
    try seen.put(value, {});
    try checkAllButtonCombinations(value, presses + 1, maxPresses, buttons, seen);
  }
}

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const buttons = try parseButtons(input, allocator);
  defer allocator.free(buttons);

  var seen: std.AutoHashMap(usize, void) = .init(allocator);
  defer seen.deinit();

  try checkAllButtonCombinations(0, 0, 3, buttons, &seen);

  var it = seen.keyIterator();
  var sum: usize = 0;
  while (it.next()) |keyPtr| sum += keyPtr.*;

  return .{ .usize = sum };
}

fn checkAllUniqueNumbers(
  n: usize,
  max: usize,
  buttons: []const Button,
  seen: *std.AutoHashMap(usize, void)
) !void {
  for (buttons) |button| {
    const value = button.apply(n);
    if (value > max) continue;

    const entry = try seen.getOrPut(value);
    if (entry.found_existing) continue;

    try checkAllUniqueNumbers(value, max, buttons, seen);
  }
}

fn part2(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const buttons = try parseButtons(input, allocator);
  defer allocator.free(buttons);

  var seen: std.AutoHashMap(usize, void) = .init(allocator);
  defer seen.deinit();

  try checkAllUniqueNumbers(0, 9999, buttons, &seen);

  var it = seen.keyIterator();
  var sum: usize = 0;
  while (it.next()) |keyPtr| sum += keyPtr.*;

  return .{ .usize = sum };
}

pub const Day: AOC.Day = .{
  .day = 5,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 4268 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUT, .expected = .{ .usize = 35332647 } } }
  }
};
