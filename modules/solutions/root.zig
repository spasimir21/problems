const Problem = @import("problems").Problem;
const std = @import("std");

const AOC = @import("./aoc/AOC.zig");
const EC = @import("./ec/EC.zig");

pub const problems: []const Problem =
  AOC.problems ++
  EC.problems;
