const Problem = @import("common").Problem;

pub const problems = Problem.group(
  .{
    .groupId = "ec",
    .namePrefix = "EC "
  },
  .{
    @import("./2026/problems.zig").problems,
    @import("./story-4/problems.zig").problems
  }
);
