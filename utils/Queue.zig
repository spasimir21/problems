const std = @import("std");

pub fn Queue(comptime T: type) type {
  return struct {
    values: []T,
    capacity: usize,
    popIndex: usize = 0,
    pushIndex: usize = 0,
    size: usize = 0,

    pub fn init(capacity: usize, allocator: std.mem.Allocator) !@This() {
      return .{
        .values = try allocator.alloc(T, capacity),
        .capacity = capacity
      };
    }

    pub fn deinit(self: @This(), allocator: std.mem.Allocator) void {
      allocator.free(self.values);
    }

    pub fn push(self: *@This(), value: T) !void {
      if (self.size == self.capacity) return error.NoCapacity;
      self.values[self.pushIndex] = value;
      self.size += 1;
      self.pushIndex = (self.pushIndex + 1) % self.capacity;
    }

    pub fn peek(self: @This()) ?T {
      return if (self.size > 0) self.values[self.popIndex] else null;
    }

    pub fn pop(self: *@This()) ?T {
      if (self.size == 0) return null;
      const value = self.values[self.popIndex];
      self.size -= 1;
      self.popIndex = (self.popIndex + 1) % self.capacity;
      return value;
    }

    pub fn clone(self: @This(), allocator: std.mem.Allocator) !@This() {
      return .{
        .values = try allocator.dupe(T, self.values),
        .capacity = self.capacity,
        .popIndex = self.popIndex,
        .pushIndex = self.pushIndex,
        .size = self.size
      };
    }
  };
}
