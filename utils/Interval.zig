const std = @import("std");

pub fn Interval(comptime T: type) type {
  return struct {
    min: T,
    max: T,

    pub fn make(a: T, b: T) @This() {
      return .{ .min = @min(a, b), .max = @max(a, b) };
    }

    pub fn of(value: T) @This() {
      return .{ .min = value, .max = value };
    }

    pub fn lte(self: @This(), n: T) ?@This() {
      return if (self.min > n) null else .make(self.min, @min(n, self.max));
    }

    pub fn gte(self: @This(), n: T) ?@This() {
      return if (self.max < n) null else .make(@max(n, self.min), self.max);
    }

    pub fn count(self: @This()) T {
      return self.max - self.min + 1;
    }

    pub const Set = struct {
      intervals: std.ArrayList(Interval(T)) = .empty,
      allocator: std.mem.Allocator,

      pub fn init(allocator: std.mem.Allocator) Set {
        return .{ .allocator = allocator };
      }

      pub fn deinit(self: *@This()) void {
        self.intervals.deinit(self.allocator);
      }

      fn compareMin(min: T, interval: Interval(T)) std.math.Order {
        return std.math.order(min, interval.min);
      }

      fn compareMax(max: T, interval: Interval(T)) std.math.Order {
        return std.math.order(max, interval.max);
      }

      pub fn insert(self: *@This(), interval: Interval(T)) !void {
        const items = self.intervals.items;

        const i = std.sort.lowerBound(Interval(T), items, interval.min -| 1, compareMax);
        const j = i + std.sort.upperBound(Interval(T), items[i..], interval.max +| 1, compareMin);

        try self.intervals.replaceRange(self.allocator, i, j - i, &.{ .make(
          if (i == j) interval.min else @min(interval.min, items[i].min),
          if (i == j) interval.max else @max(interval.max, items[j - 1].max),
        ) });
      }

      pub fn count(self: @This()) T {
        var total: T = 0;
        for (self.intervals.items) |interval| total += interval.count();
        return total;
      }
    };
  };
}
