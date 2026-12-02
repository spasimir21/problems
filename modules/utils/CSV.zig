const std = @import("std");

pub fn writeAsEscapedStringContent(value: []const u8, writer: *std.Io.Writer) !void {
  var quoteIt = std.mem.splitScalar(u8, value, '"');
  try writer.writeAll(quoteIt.first());

  while (quoteIt.next()) |part| {
    try writer.writeAll("\"\"");
    try writer.writeAll(part);
  }
}

pub fn writeString(value: []const u8, writer: *std.Io.Writer) !void { 
  try writer.writeByte('"');
  try writeAsEscapedStringContent(value, writer);
  try writer.writeByte('"');
}

pub fn string(value: []const u8) std.fmt.Alt([]const u8, writeString) {
  return .{ .data = value };
}
