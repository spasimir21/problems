const Problem = @import("common").Problem;

pub const problems = Problem.group(
  .{
    .groupId = "aoc",
    .namePrefix = "AOC "
  },
  .{
    @import("./2025/problems.zig").problems,
    @import("./2026/problems.zig").problems
  }
);
