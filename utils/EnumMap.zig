pub fn EnumMap(comptime E: type, comptime T: type) type {
  const values = @typeInfo(E).@"enum".field_values;

  return struct {
    len: usize = values.len,
    values: [values.len]T,

    pub fn from(value: T, entries: anytype) @This() {
      var self: @This() = .{ .values = @splat(value) };
      inline for (entries) |entry| self.set(entry[0], entry[1]);
      return self;
    }

    pub fn indexOf(value: E) usize {
      inline for (values, 0..) |enumValue, i|
        if (enumValue == @backingInt(value))
          return i;

      unreachable;
    }

    pub fn init(value: T) @This() {
      return .{ .values = @splat(value) };
    }

    pub fn get(self: *const @This(), key: E) T {
      return self.values[indexOf(key)];
    }

    pub fn set(self: *@This(), key: E, value: T) void {
      self.values[indexOf(key)] = value;
    }

    pub fn at(self: *@This(), key: E) *T {
      return &self.values[indexOf(key)];
    }
  };
}
