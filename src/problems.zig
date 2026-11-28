const Problem = @import("common").Problem;
const std = @import("std");

const config = @import("config");

const allProblems = Problem.group(
  .{},
  .{
    @import("./aoc/problems.zig").problems,
    @import("./ec/problems.zig").problems
  }
);

pub const problems = Problem.comptimeFilter(
  allProblems,
  .{
    .requiredTags = config.requiredTags,
    .forbiddenTags = config.forbiddenTags
  }
);
