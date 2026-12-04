const utils = @import("utils");
const std = @import("std");

const Template = @This();

id: []const u8,
arguments: []const u8,
description: []const u8,
validateArgs: *const fn (args: []const []const u8, stderr: *std.Io.Writer, ansi: *const utils.ANSI.Formatter, allocator: std.mem.Allocator) anyerror!bool,
getFilename: *const fn (args: []const []const u8, allocator: std.mem.Allocator) anyerror![]const u8,
write: *const fn (args: []const []const u8, writer: *std.Io.Writer, allocator: std.mem.Allocator) anyerror!void,

pub fn from(comptime T: type) Template {
  return .{
    .id = T.id,
    .arguments = T.arguments,
    .description = T.description,
    .validateArgs = &T.validateArgs,
    .getFilename = &T.getFilename,
    .write = &T.write
  };
}
