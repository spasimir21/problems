const Quest = @import("./Quest.zig");

const Problem = @import("problems").Problem;
const std = @import("std");

pub const EventId = union (enum) {
  year: usize,
  story: usize,

  pub fn numericId(self: EventId) usize {
    return switch (self) { inline else => |v| v };
  }

  fn writeId(self: EventId, writer: *std.Io.Writer) !void {
    switch (self) {
      .year => |y| try writer.printInt(y, 10, .lower, .{}),
      .story => |s| try writer.print("story-{d}", .{ s })
    }
  }

  fn writeInput(self: EventId, writer: *std.Io.Writer) !void {
    try writer.print("{t}/{d}", .{ self, self.numericId() });
  }

  fn writeName(self: EventId, writer: *std.Io.Writer) !void {
    switch (self) {
      .year => |y| try writer.printInt(y, 10, .lower, .{}),
      .story => |s| try writer.print("Story {d}", .{ s })
    }
  }

  pub fn id(self: EventId) std.fmt.Alt(EventId, writeId) {
    return .{ .data = self };
  }

  pub fn input(self: EventId) std.fmt.Alt(EventId, writeInput) {
    return .{ .data = self };
  }

  pub fn name(self: EventId) std.fmt.Alt(EventId, writeName) {
    return .{ .data = self };
  }
};

event: EventId,
quests: []const Quest,

pub fn getProblems(self: @This()) []const Problem {
  @setEvalBranchQuota(1_000_000);

  var problems: []const Problem = &.{};
  for (self.quests) |quest| problems = problems ++ quest.getProblems(self.event);
  return problems;
}
