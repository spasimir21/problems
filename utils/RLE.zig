const std = @import("std");

pub fn RLE(comptime T: type) type {
  return struct {
    pub const Group = struct { value: T, count: usize };

    groups: std.ArrayList(Group) = .empty,
    count: usize = 0,

    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) @This() {
      return .{ .allocator = allocator };
    }

    pub fn append(self: *@This(), value: T, count: usize) !void {
      const lastGroup = if (self.count > 0) &self.groups.items[self.groups.items.len - 1] else null;
      if (lastGroup == null or lastGroup.?.value != value) try self.groups.append(self.allocator, .{ .value = value, .count = count })
      else lastGroup.?.count += count;
      self.count += count;
    }

    pub fn appendGroup(self: *@This(), group: Group) !void {
      try self.append(group.value, group.count);
    }

    pub fn appendSlice(self: *@This(), values: []const T) !void {
      var count: usize = 0;
      for (0..values.len) |i| {
        count += 1;
        if (i < values.len - 1 and values[i] == values[i + 1]) continue;
        
        try self.append(values[i], count);
        count = 0;
      }
    }

    pub fn clearRetainingCapacity(self: *@This()) void {
      self.groups.clearRetainingCapacity();
      self.count = 0;
    }

    pub fn deinit(self: *@This()) void {
      self.groups.deinit(self.allocator);
    }
  };
}
