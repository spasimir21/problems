const std = @import("std");

fn enumeratePermutationsInternal(
  comptime T: type,
  elements: []const T,
  depth: u8,
  permutation: []T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const T) anyerror!void
) !void {
  if (depth == elements.len) {
    try func(context, permutation);
    return;
  }

  for (elements) |element| {
    if (std.mem.findScalar(T, permutation[0..depth], element) != null) continue;
    permutation[depth] = element;
    try enumeratePermutationsInternal(T, elements, depth + 1, permutation, context, func);
  }
}

pub fn enumeratePermutations(
  comptime T: type,
  elements: []const T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const T) anyerror!void,
  allocator: std.mem.Allocator
) !void {
  const permutation = try allocator.alloc(T, elements.len);
  defer allocator.free(permutation);

  try enumeratePermutationsInternal(T, elements, 0, permutation, context, func);
}
