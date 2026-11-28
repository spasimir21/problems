const Problem = @import("common").Problem;

pub const problems = Problem.group(
  .{
    .groupId = "story-4",
    .namePrefix = "Story 4, "
  },
  .{
    @import("./quest-1.zig").problems,
    @import("./quest-2.zig").problems,
    @import("./quest-3.zig").problems
  }
);
