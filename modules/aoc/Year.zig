const Day = @import("./Day.zig");

const Problem = @import("problems").Problem;
const std = @import("std");

year: usize,
days: []const Day,

pub fn getProblems(self: @This()) []const Problem {
  @setEvalBranchQuota(1_000_000);

  var problems: []const Problem = &.{};
  for (self.days) |day| problems = problems ++ day.getProblems(self.year);
  return problems;
}
