const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.
  \\*.*.*...*.*...*..
  \\.*.*.*.*.*...*.*.
  \\*.*.....*...*.*.*
  \\.*.*.*.*.*.*.*.*.
  \\*...*...*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.
  \\*.*.*...*.*.*.*.*
  \\.*...*...*.*.*.*.
  \\*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.
  \\
  \\RRRLRLRRRRRL
  \\LLLLRLRRRRRR
  \\RLLLLLRLRLRL
  \\LRLLLRRRLRLR
  \\LLRLLRLLLRRL
  \\LRLRLLLRRRRL
  \\LRLLLLLLRLLL
  \\RRLLLRLLRLRR
  \\RLLLLLRLLLRL
  ,
  \\*.*.*.*.*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.*.*.*.*.
  \\..*.*.*.*...*.*...*.*.*..
  \\.*...*.*.*.*.*.*.....*.*.
  \\*.*...*.*.*.*.*.*...*.*.*
  \\.*.*.*.*.*.*.*.*.......*.
  \\*.*.*.*.*.*.*.*.*.*...*..
  \\.*.*.*.*.*.*.*.*.....*.*.
  \\*.*...*.*.*.*.*.*.*.*....
  \\.*.*.*.*.*.*.*.*.*.*.*.*.
  \\*.*.*.*.*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.*...*.*.
  \\*.*.*.*.*.*.*.*.*...*.*.*
  \\.*.*.*.*.*.*.*.*.....*.*.
  \\*.*.*.*.*.*.*.*...*...*.*
  \\.*.*.*.*.*.*.*.*.*.*.*.*.
  \\*.*.*...*.*.*.*.*.*.*.*.*
  \\.*...*.*.*.*...*.*.*...*.
  \\*.*.*.*.*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.*.*.*.*.
  \\
  \\RRRLLRRRLLRLRRLLLRLR
  \\RRRRRRRRRRLRRRRRLLRR
  \\LLLLLLLLRLRRLLRRLRLL
  \\RRRLLRRRLLRLLRLLLRRL
  \\RLRLLLRRLRRRLRRLRRRL
  \\LLLLLLLLRLLRRLLRLLLL
  \\LRLLRRLRLLLLLLLRLRRL
  \\LRLLRRLLLRRRRRLRRLRR
  \\LRLLRRLRLLRLRRLLLRLL
  \\RLLRRRRLRLRLRLRLLRRL
  ,
  \\*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.
  \\..*.*.*.*.*.*.........*.*.*.*.....*.*.*
  \\.*.*...*.*.*.*.*.*.*.*.*.*.*...*.*.*.*.
  \\*.*.*.*...*.*.*.*.*.....*.*.*.*...*.*..
  \\.*...*.*...*.*.*.*.*.*.*.....*.*.*.*.*.
  \\*.*.*.*.*.....*.*.*.*.*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*...*.*.*.*.....*.*.*.*...*.
  \\*.*...*.*.*.*.*.*.*.*...*.*.*...*.*.*.*
  \\.*...*.*.*.*.*.*.*.*...*.*.*.*.*.*.*.*.
  \\*.*.*.*.*.*...*.....*.*...*...*.*.*.*.*
  \\.*...*.*.*.*.*...*.*.*.*.*...*.*...*.*.
  \\*.*.*.*.*...*.*.*.*.*.*.*.*...*.*.*.*.*
  \\.*.*.*.*.*.*.*.*...*.*.*.*.*.*.*.*.*.*.
  \\....*.*.*.*...*.*.*.*.*.*.*...*.*.*...*
  \\.*.*.*...*.*.*.*.*...*.*.*.*.*.*.*.*...
  \\*.*.*.*.*.*.*.....*...*...*.*.*.*.*.*.*
  \\.*.*...*.....*.*.*.*.*.*.*...*.*.*.*.*.
  \\*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*
  \\.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.*.
  \\
  \\RRRRLLRRLLLLLLLRLLRL
  \\RRRRRRRLRRLRRLRRRLRR
  \\RRRLLRRRRRLRRRRRLRRR
  \\LLLLRRLLRRLLLLLRRLLL
  \\LRRRRLRRLRLLRLLRRLRR
  \\RRRRRRRRLRRRRLLRRRLR
};

const Input = struct {
  lineIt: std.mem.SplitIterator(u8, .sequence),

  grid: []const []const u8,
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var lines: std.ArrayList([]const u8) = .empty;
    defer lines.deinit(allocator);

    var lineIt = utils.splitLines(source);
    while (lineIt.next()) |line| {
      if (line.len == 0) break;
      try lines.append(allocator, line);
    }

    return .{ .lineIt = lineIt, .grid = try lines.toOwnedSlice(allocator), .allocator = allocator };
  }

  pub fn next(self: *Input) ?[]const u8 {
    return self.lineIt.next();
  }

  pub fn countRemainingTokens(self: *Input) usize {
    return utils.countRemainingOfIterator(self.lineIt);
  }

  pub fn deinit(self: Input) void {
    self.allocator.free(self.grid);
  }
};

fn getCoinsWon(tossSlot: usize, token: []const u8, grid: []const []const u8) usize {
  var position = (tossSlot - 1) * 2;
  var i: usize = 0;
  for (grid) |row| {
    if (row[position] != '*') continue;

    if (position == 0) position += 1
    else if (position == row.len - 1) position -= 1
    else if (token[i] == 'R') position += 1
    else if (token[i] == 'L') position -= 1;

    i += 1;
  }

  return position + 2 -| tossSlot;
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  var coins: usize = 0;
  var slot: usize = 1;
  while (input.next()) |token| : (slot += 1)
    coins += getCoinsWon(slot, token, input.grid);
  
  return .{ .usize = coins };
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const width = input.grid[0].len;
  const slots = try std.math.divCeil(usize, width, 2);

  var coins: usize = 0;
  while (input.next()) |token| {
    var maxCoinsForToken: usize = 0;

    for (1..slots + 1) |slot|
      maxCoinsForToken = @max(
        maxCoinsForToken,
        getCoinsWon(slot, token, input.grid)
      );

    coins += maxCoinsForToken;
  }
  
  return .{ .usize = coins };
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const width = input.grid[0].len;
  const slots = try std.math.divCeil(usize, width, 2);

  const tokens = input.countRemainingTokens();

  const coins: utils.Matrix(isize) = try .init(slots, tokens, 0, allocator);
  defer coins.deinit(allocator);

  var tokenIndex: usize = 0;
  while (input.next()) |token| : (tokenIndex += 1)
    for (0..slots) |slotIndex|
      coins.set(slotIndex, tokenIndex, @intCast(getCoinsWon(slotIndex + 1, token, input.grid)));

  return .{
    .string = try allocator.print("{d} {d}", .{
      try utils.hungarian(coins, .minimize, allocator),
      try utils.hungarian(coins, .maximize, allocator)
    })
  };
}

pub const Quest: EC.Quest = .{
  .quest = 1,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 26 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 115 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .string = "39 122" } } }
  }
};
