const std = @import("std");

fn enumeratePairsInternal(
  comptime T: type,
  remaining: []T,
  depth: u8,
  pairs: [][2]T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const [2]T) anyerror!void
) !void {
  if (remaining.len == 2) {
    pairs[depth] = remaining[0..2].*;
    try func(context, pairs);
    return;
  }

  for (1..remaining.len) |i| {
    pairs[depth] = .{ remaining[0], remaining[i] };

    @memmove(remaining[0..remaining.len - 1], remaining[1..]);
    @memmove(remaining[i - 1..remaining.len - 1], remaining[i..]);
    try enumeratePairsInternal(T, remaining[0..remaining.len - 2], depth + 1, pairs, context, func);
    @memmove(remaining[i..], remaining[i - 1..remaining.len - 1]);
    @memmove(remaining[1..], remaining[0..remaining.len - 1]);

    remaining[0], remaining[i] = pairs[depth];
  }
}

pub fn enumeratePairs(
  comptime T: type,
  elements: []const T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const [2]T) anyerror!void,
  allocator: std.mem.Allocator
) !void {
  std.debug.assert(elements.len % 2 == 0);
  if (elements.len == 0) return;

  const pairs = try allocator.alloc([2]T, elements.len / 2);
  defer allocator.free(pairs);

  const remaining = try allocator.dupe(T, elements);
  defer allocator.free(remaining);

  try enumeratePairsInternal(T, remaining, 0, pairs, context, func);
}
