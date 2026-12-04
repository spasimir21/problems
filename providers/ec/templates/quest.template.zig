const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\
};

pub const Input = struct {
  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    _ = source;
    _ = allocator;
    return .{};
  }

  pub fn deinit(self: *Input) void {
    _ = self;
  }
};

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();
  
  return .{ .usize = 0 };
}

pub const Quest: EC.Quest = .{
  .quest = __QUEST__,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 0 } } }
  }
};
