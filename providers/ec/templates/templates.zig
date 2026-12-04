const Template = @import("problems").Template;
const utils = @import("utils");
const std = @import("std");

pub const Quest = struct {
  pub const id = "quest";
  pub const arguments = "[n]";
  pub const description = "An EC quest";

  pub const TEMPLATE = @embedFile("./quest.template.zig");

  pub fn validateArgs(args: []const []const u8, stderr: *std.Io.Writer, ansi: *const utils.ANSI.Formatter, _: std.mem.Allocator) !bool {
    if (args.len == 0) {
      try stderr.print("{f}\n", .{
        ansi.format("[Error] The quest's number must be provided as a positional argument!", .{}, &.{ .Red })
      });

      return false;
    }

    if (std.fmt.parseUnsigned(usize, args[0], 10)) |_| {}
    else |_| {
      try stderr.print("{f}\n", .{
        ansi.format("[Error] The quest's number must be a non-negative integer!", .{}, &.{ .Red })
      });

      return false;
    }
    
    return true;
  }

  pub fn getFilename(args: []const []const u8, allocator: std.mem.Allocator) ![]const u8 {
    return allocator.print("quest-{s}.zig", .{ args[0] });
  }

  pub fn write(args: []const []const u8, writer: *std.Io.Writer, allocator: std.mem.Allocator) !void {
    const source = try utils.replaceAlloc(u8, TEMPLATE, "__QUEST__", args[0], allocator);
    defer allocator.free(source);

    try writer.writeAll(source);
  }
};

pub const templates: []const Template = &.{
  .from(Quest)
};
