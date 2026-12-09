const Problem = @import("problems").Problem;
const AOC = @import("providers").aoc;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUT =
  \\Seed: abcde
  \\Password start: 60
  \\Password length: 8
  ;

const Input = struct {
  seed: []const u8,
  passwordStart: usize,
  passwordLength: usize,

  pub fn init(source: []const u8) !Input {
    var seedIt: utils.SequenceIterator(u8, std.ascii.isLower) = .init(source);
    _ = seedIt.next();

    var numberIt: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(source);

    return .{
      .seed = seedIt.next().?,
      .passwordStart = try std.fmt.parseUnsigned(usize, numberIt.next().?, 10),
      .passwordLength = try std.fmt.parseUnsigned(usize, numberIt.next().?, 10)
    };
  }
};

fn getCharacterAtIndex(index: usize, seed: []const u8) u8 {
  if (index < seed.len) return seed[index];

  const steps: usize = (std.math.sqrt(1 + 8 * (index - seed.len)) - 1) / 2 + 1;
  const length = seed.len + steps * (steps + 1) / 2;

  const indexInLastRange = index - (length - steps);
  const indexInOriginalRange = steps - 1 - indexInLastRange;
  return getCharacterAtIndex(steps - 1 + indexInOriginalRange, seed);
}

fn solveWithStartOffset(comptime offset: usize) Problem.Func {
  return struct {
    fn solve(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      const input: Input = try .init(rawInput);
      
      const password = try allocator.alloc(u8, input.passwordLength);
      errdefer allocator.free(password);

      for (0..password.len) |i| password[i] = getCharacterAtIndex(input.passwordStart + offset - 1 + i, input.seed);
      
      return .{ .string = password };
    }
  }.solve;
}

pub const Day: AOC.Day = .{
  .day = 8,
  .parts = &.{
    .{ .run = &solveWithStartOffset(0), .@"test" = .{ .input = TEST_INPUT, .expected = .{ .string = "dceacbed" } } },
    .{ .run = &solveWithStartOffset(100_000_000_000_000), .@"test" = .{ .input = TEST_INPUT, .expected = .{ .string = "edebcaac" } } }
  }
};
