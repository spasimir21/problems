const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUTS = .{
  \\x=0 y=5
  \\x=5 y=7
  \\x=6 y=8
  \\x=7 y=1
  \\x=8 y=3
  \\x=10 y=6
  \\x=15 y=3
  \\x=18 y=4
  ,
  \\x=0 y=5 width=1
  \\x=1 y=4 width=3
  \\x=5 y=3 width=2
  \\x=7 y=9 width=1
  \\x=8 y=8 width=1
  \\x=9 y=9 width=3
  \\x=12 y=3 width=1
  \\x=16 y=7 width=1
  \\x=19 y=3 width=5
  \\x=25 y=5 width=1
  \\x=29 y=1 width=2
  \\x=31 y=6 width=1
};

const Spike = struct { x: usize, height: usize, width: usize };

const Input = struct {
  spikes: []const Spike,
  allocator: std.mem.Allocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var spikes: std.ArrayList(Spike) = .empty;
    defer spikes.deinit(allocator);

    var it = std.mem.tokenizeAny(u8, source, "\r\n");
    while (it.next()) |line| {
      var propIt: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(line);

      try spikes.append(allocator, .{
        .x = try std.fmt.parseUnsigned(usize, propIt.next().?, 10),
        .height = try std.fmt.parseUnsigned(usize, propIt.next().?, 10),
        .width = if (propIt.next()) |prop| try std.fmt.parseUnsigned(usize, prop, 10) else 1
      });
    }

    return .{ .spikes = try spikes.toOwnedSlice(allocator), .allocator = allocator };
  }

  pub fn deinit(self: Input) void {
    self.allocator.free(self.spikes);
  }
};

fn solve(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const spikes = input.spikes;

  const highestToLeft = try allocator.alloc(usize, spikes.len);
  defer allocator.free(highestToLeft);

  const highestToRight = try allocator.alloc(usize, spikes.len);
  defer allocator.free(highestToRight);

  highestToLeft[0] = spikes[0].height;
  for (1..spikes.len) |i| highestToLeft[i] = @max(highestToLeft[i - 1], spikes[i].height);

  highestToRight[spikes.len - 1] = spikes[spikes.len - 1].height;
  var j: usize = spikes.len - 1;
  while (j > 0) {
    j -= 1;
    highestToRight[j] = @max(highestToRight[j + 1], spikes[j].height);
  }

  var material: usize = 0;
  for (0..spikes.len - 1) |i| {
    material += @max(spikes[i].height, @min(highestToLeft[i], highestToRight[i + 1])) * spikes[i].width;
    material += @min(highestToLeft[i], highestToRight[i + 1]) * (spikes[i + 1].x - spikes[i].x -| spikes[i].width);
  }

  material += spikes[spikes.len - 1].height * spikes[spikes.len - 1].width;
  return .{ .usize = material };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 18,
  .parts = &.{
    .{ .run = &solve, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 96 } } },
    .{ .run = &solve, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 205 } } },
    .{ .run = &solve }
  }
});
