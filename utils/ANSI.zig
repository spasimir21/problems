const std = @import("std");

pub const Mode = struct {
  set: usize,
  reset: usize,

  pub const Bold: Mode = .{ .set = 1, .reset = 22 };
  pub const Dim: Mode = .{ .set = 2, .reset = 22 };
  pub const Italic: Mode = .{ .set = 3, .reset = 23 };
  pub const Underline: Mode = .{ .set = 4, .reset = 24 };
  pub const Blinking: Mode = .{ .set = 5, .reset = 25 };

  pub const Red: Mode = .{ .set = 31, .reset = 39 };
  pub const Green: Mode = .{ .set = 32, .reset = 39 };
  pub const Yellow: Mode = .{ .set = 33, .reset = 39 };
  pub const Blue: Mode = .{ .set = 34, .reset = 39 };

  pub const BrightRed: Mode = .{ .set = 91, .reset = 39 };
  pub const BrightGreen: Mode = .{ .set = 92, .reset = 39 };
  pub const BrightYellow: Mode = .{ .set = 93, .reset = 39 };
  pub const BrightBlue: Mode = .{ .set = 94, .reset = 39 };
};

pub const Formatter = struct {
  ANSI: bool = true,

  fn writeModes(modes: []const Mode, comptime field: []const u8, writer: *std.Io.Writer) !void {
    try writer.writeAll("\x1b[");

    for (modes, 0..) |mode, i| {
      try writer.printInt(@field(mode, field), 10, .lower, .{});
      if (i < modes.len - 1) try writer.writeByte(';');
    }

    try writer.writeByte('m');
  }

  fn Format(comptime fmt: []const u8, comptime T: type) type {
    return struct {
      formatter: *const Formatter,
      modes: []const Mode,
      data: T,

      pub fn format(self: @This(), writer: *std.Io.Writer) !void {
        if (self.formatter.ANSI) try writeModes(self.modes, "set", writer);
        try writer.print(fmt, self.data);
        if (self.formatter.ANSI) try writeModes(self.modes, "reset", writer);
      }
    };
  }

  pub fn format(self: *const Formatter, comptime fmt: []const u8, data: anytype, modes: []const Mode) Format(fmt, @TypeOf(data)) {
    return .{ .formatter = self, .modes = modes, .data = data };
  }
};
