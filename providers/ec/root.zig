const Problem = @import("problems").Problem;
const std = @import("std");

pub const Event = @import("./Event.zig").Event;
pub const Quest = @import("./Quest.zig");

pub fn getProblemsOfSet(set: []const u8, files: anytype) []const Problem {
  @setEvalBranchQuota(std.math.maxInt(u32));

  const event = Event.parseFromSet(set) catch @panic("`" ++ set ++ "` is not a valid EC set!");
  
  var problems: []const Problem = &.{};
  inline for (files) |file| problems = problems ++ file.Quest.getProblems(event);
  return problems;
}
