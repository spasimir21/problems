pub const enumeratePermutations = @import("./permutations.zig").enumeratePermutations;
pub const DisjointUnionSet = @import("./DisjointUnionSet.zig").DisjointUnionSet;
pub const SequenceIterator = @import("./SequenceIterator.zig").SequenceIterator;
pub const TrackingAllocator = @import("./TrackingAllocator.zig");
pub const OrderedPair = @import("./OrderedPair.zig").OrderedPair;
pub const enumeratePairs = @import("./pairs.zig").enumeratePairs;
pub const hungarian = @import("./hungarian.zig").hungarian;
pub const Interval = @import("./Interval.zig").Interval;
pub const dijkstra = @import("./dijkstra.zig").dijkstra;
pub const EnumMap = @import("./EnumMap.zig").EnumMap;
pub const Matrix = @import("./Matrix.zig").Matrix;
pub const Queue = @import("./Queue.zig").Queue;
pub const RLE = @import("./RLE.zig").RLE;
pub const File = @import("./File.zig");
pub const ANSI = @import("./ANSI.zig");
pub const CSV = @import("./CSV.zig");
pub const CLI = @import("./CLI.zig");

const std = @import("std");

pub fn indexAfter(comptime T: type, haystack: []const T, needle: []const T) ?usize {
  return if (std.mem.indexOf(T, haystack, needle)) |index| index + needle.len else null;
}

pub fn after(comptime T: type, haystack: []const T, needle: []const T) ?[]const T {
  return if (std.mem.indexOf(T, haystack, needle)) |index| haystack[index + needle.len..] else null;
}

pub fn before(comptime T: type, haystack: []const T, needle: []const T) []const T {
  return if (std.mem.indexOf(T, haystack, needle)) |index| haystack[0..index] else haystack;
}

pub fn ascAlphabetical(_: void, a: []const u8, b: []const u8) bool {
  return std.mem.order(u8, a, b) == .lt;
}

pub fn countDifferences(comptime T: type, a: []const T, b: []const T) usize {
  std.debug.assert(a.len == b.len);

  var differences: usize = 0;
  for (0..a.len) |i| {
    if (a[i] != b[i]) differences += 1;
  }

  return differences;
}

pub fn absDiff(comptime T: type, a: T, b: T) T {
  return @max(a, b) - @min(a, b);
}

pub fn isBase10Digit(char: u8) bool {
  return char >= '0' and char <= '9';
}

pub fn isBase10DigitOrSign(char: u8) bool {
  return char == '-' or char == '+' or isBase10Digit(char);
}

pub fn asSigned(n: anytype) @Int(.signed, @typeInfo(@TypeOf(n)).int.bits) {
  return @intCast(n);
}

pub fn asUnsigned(n: anytype) @Int(.unsigned, @typeInfo(@TypeOf(n)).int.bits) {
  return @intCast(n);
}

pub fn asF64(n: anytype) f64 {
  return @floatFromInt(n);
}

pub fn valuesOfEnum(comptime T: type) [@typeInfo(T).@"enum".field_values.len]T {
  var values: [@typeInfo(T).@"enum".field_values.len]T = undefined;
  inline for (@typeInfo(T).@"enum".field_values, 0..) |v, i| values[i] = @fromBackingInt(v);
  return values;
}

pub fn splitLines(source: []const u8) std.mem.SplitIterator(u8, .sequence) {
  const lineBreak = if (std.mem.findScalar(u8, source, '\r') != null) "\r\n" else "\n";
  return std.mem.splitSequence(u8, source, lineBreak);
}

pub fn replaceAlloc(comptime T: type, input: []const T, search: []const T, replace: []const T, allocator: std.mem.Allocator) ![]const T {
  const size = std.mem.replacementSize(T, input, search, replace);
  const output = try allocator.alloc(T, size);
  _ = std.mem.replace(T, input, search, replace, output);
  return output;
}

pub fn countRemainingOfIterator(constIt: anytype) usize {
  var count: usize = 0;
  var it = constIt;
  while (it.next()) |_| count += 1;
  return count;
}

pub fn countUntilEmptyOfIterator(constIt: anytype) usize {
  var count: usize = 0;
  var it = constIt;
  while (it.next()) |value| {
    if (value.len == 0) break;
    count += 1;
  }
  return count;
}
