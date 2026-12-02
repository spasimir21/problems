pub fn EnumMap(comptime E: type, comptime T: type) type {
  const fields = @typeInfo(E).@"enum".fields;

  return struct {
    len: usize = fields.len,
    values: [fields.len]T,

    pub fn indexOf(value: E) usize {
      inline for (fields, 0..) |field, i|
        if (field.value == @intFromEnum(value))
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
