const std = @import("std");

pub fn Matrix(comptime T: type) type {
  return struct {
    width: usize,
    height: usize,
    values: []T,

    pub fn init(width: usize, height: usize, value: T, allocator: std.mem.Allocator) !@This() {
      const self: @This() = .{
        .width = width,
        .height = height,
        .values = try allocator.alloc(T, width * height)
      };

      @memset(self.values, value);

      return self;
    }

    pub inline fn row(self: @This(), y: usize) []T {
      return self.values[y * self.width..(y + 1) * self.width];
    }

    pub inline fn index(self: @This(), x: usize, y: usize) usize {
      return y * self.width + x;
    }

    pub inline fn get(self: @This(), x: usize, y: usize) T {
      return self.values[y * self.width + x];
    }

    pub inline fn set(self: @This(), x: usize, y: usize, value: T) void {
      self.values[y * self.width + x] = value;
    }

    pub inline fn at(self: @This(), x: usize, y: usize) *T {
      return &self.values[y * self.width + x];
    }

    pub fn clone(self: @This(), allocator: std.mem.Allocator) !@This() {
      return .{
        .width = self.width,
        .height = self.height,
        .values = try allocator.dupe(T, self.values)
      };
    }

    pub fn deinit(self: @This(), allocator: std.mem.Allocator) void {
      allocator.free(self.values);
    }
  };
}
