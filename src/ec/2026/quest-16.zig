const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUTS = .{
  "BBRGGRRGBBRGGBRGBBRRBRRRBGGRRRBGBGGBBRGGRRGBBRGGBRGBBRRBRRRBGGRRRBGBGG",
  "RRYGYBYG",
  "RRYGGYBBYG"
};

const Result = struct { nFlips: usize = 0, totalFlipsLength: usize = 0 };

fn solve(line: []const u8, repetitions: usize, allocator: std.mem.Allocator) !Result {
  var result: Result = .{};

  var current: utils.RLE(u8) = .init(allocator);
  defer current.deinit();

  for (0..repetitions) |_| try current.appendSlice(line);

  var next: utils.RLE(u8) = .init(allocator);
  defer next.deinit();

  var shadeGroupCounts: std.ArrayList(usize) = .empty;
  defer shadeGroupCounts.deinit(allocator);

  var gaps: std.ArrayList(struct { usize, usize }) = .empty;
  defer gaps.deinit(allocator);

  while (current.count > 0) {
    const groups = current.groups.items;
    const shade = groups[0].value;

    shadeGroupCounts.clearRetainingCapacity();
    gaps.clearRetainingCapacity();
    for (groups, 0..groups.len) |group, i| {
      if (group.value == shade) {
        try shadeGroupCounts.append(allocator, group.count);
        continue;
      }

      if (groups[i - 1].value == shade) try gaps.append(allocator, .{ i, i });
      if (i == groups.len - 1 or groups[i + 1].value == shade) gaps.items[gaps.items.len - 1][1] = i;
    }

    if (groups[groups.len - 1].value == shade) try gaps.append(allocator, .{ groups.len, groups.len });

    var prefix: usize = 0;
    var postfix: usize = 0;
    for (0..shadeGroupCounts.items.len) |i| {
      const shadeGroupIndex = if (i % 2 == 0) i / 2 else (shadeGroupCounts.items.len - 1 - i / 2);
      const gapStart, const gapEnd = gaps.items[gaps.items.len - 1 - shadeGroupIndex];

      prefix += shadeGroupCounts.items[shadeGroupIndex];
      if (gapStart < groups.len) {
        for (groups[gapStart..gapEnd + 1]) |group| postfix += group.count;
      }

      if (i % 2 != 0) {
        if (gapStart < groups.len) {
          for (groups[gapStart..gapEnd + 1]) |group| try next.appendGroup(group);
        }
      } else {
        var j = gapEnd + 1;
        while (j > gapStart) {
          j -= 1;
          if (j < groups.len) try next.appendGroup(groups[j]);
        }
      }

      if (prefix + postfix >= current.count) break;

      result.totalFlipsLength += current.count - (prefix + postfix);
      result.nFlips += 1;
    }

    std.mem.reverse(utils.RLE(u8).Group, next.groups.items);

    std.mem.swap(utils.RLE(u8), &current, &next);
    next.clearRetainingCapacity();
  }

  return result;
}

fn part1(line: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const result = try solve(line, 1, allocator);
  return .{ .usize = result.nFlips };
}

fn part2(line: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const result = try solve(line, 10, allocator);
  return .{ .usize = result.totalFlipsLength };
}

fn part3(line: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const result = try solve(line, 100, allocator);
  return .{ .usize = result.totalFlipsLength };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 16,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 26 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 1053 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .usize = 135154 } } }
  }
});
