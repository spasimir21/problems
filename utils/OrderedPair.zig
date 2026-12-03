pub fn OrderedPair(comptime T: type) type {
  return struct {
    first: T,
    second: T,

    pub fn make(a: T, b: T) @This() {
      return .{ .first = @min(a, b), .second = @max(a, b) };
    }

    pub fn has(self: @This(), value: T) bool {
      return self.first == value or self.second == value;
    }

    pub fn other(self: @This(), value: T) T {
      return if (self.first == value) self.second else self.first;
    }
  };
}
