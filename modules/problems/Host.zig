const Runner = @import("./Runner.zig");

const std = @import("std");

const Host = @This();

pub const VTable = struct {
  getInput: ?*const fn (ptr: *anyopaque, inputId: []const u8, allocator: std.mem.Allocator) anyerror!?[]const u8 = null,
  storeInput: ?*const fn (ptr: *anyopaque, inputId: []const u8, input: []const u8) anyerror!void = null,
  onEvent: ?*const fn (ptr: *anyopaque, event: Runner.Event) anyerror!void = null,
  getTimestamp: *const fn (ptr: *anyopaque) std.Io.Timestamp
};

ptr: *anyopaque,
vtable: *const VTable,

pub fn getInput(self: Host, inputId: []const u8, allocator: std.mem.Allocator) !?[]const u8 {
  return (self.vtable.getInput orelse return null)(self.ptr, inputId, allocator);
}

pub fn storeInput(self: Host, inputId: []const u8, input: []const u8) !void {
  try (self.vtable.storeInput orelse return)(self.ptr, inputId, input);
}

pub fn onEvent(self: Host, event: Runner.Event) !void {
  try (self.vtable.onEvent orelse return)(self.ptr, event);
}

pub fn getTimestamp(self: Host) std.Io.Timestamp {
  return self.vtable.getTimestamp(self.ptr);
}
