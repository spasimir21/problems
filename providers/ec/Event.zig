const std = @import("std");

pub const Event = union (enum) {
  year: usize,
  story: usize,

  pub fn parseFromSet(set: []const u8) !Event {
    return
      if (std.mem.startsWith(u8, set, "story-"))
        .{ .story = try std.fmt.parseUnsigned(usize, set[6..], 10) }
      else
        .{ .year = try std.fmt.parseUnsigned(usize, set, 10) };
  }

  pub fn numericId(self: Event) usize {
    return switch (self) { inline else => |v| v };
  }

  fn writeId(self: Event, writer: *std.Io.Writer) !void {
    switch (self) {
      .year => |y| try writer.printInt(y, 10, .lower, .{}),
      .story => |s| try writer.print("story-{d}", .{ s })
    }
  }

  fn writeInput(self: Event, writer: *std.Io.Writer) !void {
    try writer.print("{t}/{d}", .{ self, self.numericId() });
  }

  fn writeName(self: Event, writer: *std.Io.Writer) !void {
    switch (self) {
      .year => |y| try writer.printInt(y, 10, .lower, .{}),
      .story => |s| try writer.print("Story {d}", .{ s })
    }
  }

  pub fn id(self: Event) std.fmt.Alt(Event, writeId) {
    return .{ .data = self };
  }

  pub fn input(self: Event) std.fmt.Alt(Event, writeInput) {
    return .{ .data = self };
  }

  pub fn name(self: Event) std.fmt.Alt(Event, writeName) {
    return .{ .data = self };
  }
};
