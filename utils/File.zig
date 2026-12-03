const std = @import("std");

pub fn Writer(comptime bufferSize: usize) type {
  return struct {
    buffer: [bufferSize]u8 = undefined,
    file: std.Io.File,
    io: std.Io,
    fileWriter: ?std.Io.File.Writer = null,

    pub fn create(file: std.Io.File, io: std.Io) @This() {
      return .{ .file = file, .io = io };
    }

    pub fn begin(self: *@This()) void {
      std.debug.assert(self.fileWriter == null);
      self.fileWriter = self.file.writer(self.io, &self.buffer);
    }

    pub fn writer(self: *@This()) *std.Io.Writer {
      return &self.fileWriter.?.interface;
    }

    pub fn flush(self: *@This()) !void {
      try self.writer().flush();
    }

    pub fn finish(self: *@This()) void {
      self.writer().flush() catch {};
      self.fileWriter = null;

      self.file.close(self.io);
    }
  };
}
