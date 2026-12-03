const Problem = @import("problems").Problem;
const std = @import("std");

pub const Day = @import("./Day.zig");

pub fn getProblemsOfSet(set: []const u8, files: anytype) []const Problem {
  @setEvalBranchQuota(std.math.maxInt(u32));

  const year = std.fmt.parseUnsigned(usize, set, 10) catch @panic("`" ++ set ++ "` is not a valid AOC set!");

  var problems: []const Problem = &.{};
  inline for (files) |file| problems = problems ++ file.Day.getProblems(year);
  return problems;
}
