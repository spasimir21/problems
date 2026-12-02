const Problem = @import("common").Problem;

pub const problems = Problem.group(
  .{
    .groupId = "2026",
    .namePrefix = "2026 "
  },
  .{
    @import("./day-1.zig").problems,
    @import("./day-2.zig").problems
  }
);
