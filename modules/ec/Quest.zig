const EventId = @import("./Event.zig").EventId;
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

quest: usize,
parts: []const Part,

pub fn getProblems(self: @This(), event: EventId) []const Problem {
  var problems: []const Problem = &.{};

  for (self.parts, 1..) |part, n| {
    if (part.@"test") |@"test"|
      problems = problems ++ &[_]Problem {
        .{
          .id = std.fmt.comptimePrint("ec:{f}:quest-{d}:part-{d}:test", .{ event.id(), self.quest, n }),
          .name = std.fmt.comptimePrint("EC {f}, Quest {d}, Part {d}, Test", .{ event.name(), self.quest, n }),
          .input = .{ .embedded = @"test".input },
          .expected = @"test".expected,
          .func = @"test".run orelse part.run
        }
      };

    problems = problems ++ &[_]Problem {
      .{
        .id = std.fmt.comptimePrint("ec:{f}:quest-{d}:part-{d}", .{ event.id(), self.quest, n }),
        .name = std.fmt.comptimePrint("EC {f}, Quest {d}, Part {d}", .{ event.name(), self.quest, n }),
        .input = .{ .external = std.fmt.comptimePrint("ec/{f}/quest-{d}-{d}", .{ event.input(), self.quest, n }) },
        .func = part.run,
        .client = Client.client(&.{
          .event = event,
          .quest = self.quest,
          .part = n
        })
      }
    };
  }

  return problems;
}
