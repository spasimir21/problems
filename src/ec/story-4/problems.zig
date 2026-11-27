const Problem = @import("common").Problem;

pub const problems = Problem.group(
  .{
    .idPrefix = "story-4-",
    .namePrefix = "Story 4, ",
    .tags = &.{ "story-4" }
  },
  .{
    @import("./quest-1.zig").problems,
    @import("./quest-2.zig").problems,
    @import("./quest-3.zig").problems
  }
);
