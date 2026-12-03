const std = @import("std");

const Secrets = @This();

environMap: ?*const std.process.Environ.Map,
map: std.StringHashMap([]const u8),
arena: std.heap.ArenaAllocator,

pub fn init(environMap: ?*const std.process.Environ.Map, allocator: std.mem.Allocator) Secrets {
  return .{
    .environMap = environMap,
    .map = .init(allocator),
    .arena = .init(allocator)
  };
}

pub fn deinit(self: *Secrets) void {
  self.map.deinit();
  self.arena.deinit();
}

pub fn get(self: *const Secrets, key: []const u8) ?[]const u8 {
  if (self.map.get(key)) |value| return value;
  return if (self.environMap) |env| env.get(key) else null;
}

pub fn importFromDotEnv(self: *Secrets, source: []const u8) !void {
  const arenaAllocator = self.arena.allocator();

  var lineIt = std.mem.tokenizeAny(u8, source, "\r\n");
  while (lineIt.next()) |line| {
    if (std.mem.startsWith(u8, line, "#")) continue;

    const equalsIndex = std.mem.findScalar(u8, line, '=') orelse return error.InvalidDotEnvSource;
    const key = std.mem.trim(u8, line[0..equalsIndex], " \t");
    const value = std.mem.trim(u8, line[equalsIndex + 1..], " \t");

    try self.map.put(
      try arenaAllocator.dupe(u8, key),
      try arenaAllocator.dupe(u8, value)
    );
  }
}
