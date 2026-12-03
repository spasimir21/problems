const Client = @import("./Client.zig");

const Problem = @import("problems").Problem;
const std = @import("std");

pub const Part = struct {
  run: *const Problem.Func,
  @"test": ?Test = null,

  pub const Test = struct {
    input: []const u8,
    expected: Problem.Answer,
    run: ?*const Problem.Func = null
  };
};

day: usize,
parts: []const Part,

pub fn getProblems(self: @This(), year: usize) []const Problem {
  var problems: []const Problem = &.{};

  for (self.parts, 1..) |part, n| {
    if (part.@"test") |@"test"|
      problems = problems ++ &[_]Problem {
        .{
          .id = std.fmt.comptimePrint("aoc:{d}:day-{d}:part-{d}:test", .{ year, self.day, n }),
          .name = std.fmt.comptimePrint("AOC {d}, Day {d}, Part {d}, Test", .{ year, self.day, n }),
          .input = .{ .embedded = @"test".input },
          .expected = @"test".expected,
          .func = @"test".run orelse part.run
        }
      };

    problems = problems ++ &[_]Problem {
      .{
        .id = std.fmt.comptimePrint("aoc:{d}:day-{d}:part-{d}", .{ year, self.day, n }),
        .name = std.fmt.comptimePrint("AOC {d}, Day {d}, Part {d}", .{ year, self.day, n }),
        .input = .{ .external = std.fmt.comptimePrint("aoc/{d}/day-{d}", .{ year, self.day }) },
        .func = part.run,
        .client = Client.client(&.{
          .year = year,
          .day = self.day,
          .part = n
        })
      }
    };
  }

  return problems;
}
