const Problem = @import("./Problem.zig");

const utils = @import("utils");
const std = @import("std");

const ExpectedAnswers = @This();

pub const ExpectedAnswer = struct {
  answer: Problem.Answer,
  confirmed: bool
};

map: std.StringHashMap(ExpectedAnswer),
arena: std.heap.ArenaAllocator,
allocator: std.mem.Allocator,

pub fn init(allocator: std.mem.Allocator) ExpectedAnswers {
  return .{
    .map = .init(allocator),
    .arena = .init(allocator),
    .allocator = allocator
  };
}

pub fn deinit(self: *ExpectedAnswers) void {
  self.map.deinit();
  self.arena.deinit();
}

pub fn get(self: *const ExpectedAnswers, id: []const u8) ?Problem.Answer {
  if (self.map.get(id)) |expected| if (expected.confirmed) return expected.answer;
  return null;
}

pub fn put(self: *ExpectedAnswers, id: []const u8, answer: Problem.Answer, confirmed: bool) !void {
  try self.map.put(id, .{ .answer = answer, .confirmed = confirmed });
}

pub fn import(self: *ExpectedAnswers, source: []const u8) !void {
  const arena = self.arena.allocator();

  var path: std.ArrayList([]const u8) = .empty;
  defer path.deinit(self.allocator);

  var indents: std.ArrayList(usize) = .empty;
  defer indents.deinit(self.allocator);

  try indents.append(self.allocator, 0);

  var lines = std.mem.tokenizeAny(u8, source, "\r\n");
  while (lines.next()) |fullLine| {
    const line = std.mem.trimStart(u8, fullLine, " ");
    if (std.mem.startsWith(u8, line, "#")) continue;

    const indent = fullLine.len - line.len;

    if (indent > indents.items[indents.items.len - 1]) try indents.append(self.allocator, indent)
    else if (indent < indents.items[indents.items.len - 1]) {
      var i = indents.items.len;
      while (i > 0) {
        i -= 1;
        if (indents.items[i] <= indent) break;
      }
      path.shrinkRetainingCapacity(i);
      indents.shrinkRetainingCapacity(i + 1);
    }

    var it = std.mem.tokenizeAny(u8, line, " \t");

    const name = std.mem.trimEnd(u8, it.next().?, ":");
  
    var value = it.rest();
    if (std.mem.indexOf(u8, value, "# ")) |index| value = value[0..index];
    value = std.mem.trim(u8, value, &std.ascii.whitespace);

    if (value.len > 0) {
      var idLength: usize = 0;
      for (path.items) |groupName| idLength += groupName.len + 1;
      idLength += name.len;

      const id = try arena.alloc(u8, idLength);
      idLength = 0;
      for (path.items) |groupName| {
        @memcpy(id[idLength..idLength + groupName.len], groupName);
        id[idLength + groupName.len] = ':';
        idLength += groupName.len + 1;
      }

      @memcpy(id[idLength..], name);

      if (!std.mem.eql(u8, value, "null"))
        try self.map.put(
          id,
          .{
            .answer = try .parse(value, arena),
            .confirmed = true
          }
        );
    } else try path.append(self.allocator, name);
  }
}

fn doExportForAnswer(
  self: *const ExpectedAnswers,
  id: []const u8,
  indent: usize,
  writer: *std.Io.Writer
) !void {
  var parts = std.mem.splitBackwardsScalar(u8, id, ':');
  const name = parts.first();

  const expected = self.map.get(id).?;

  for (0..indent) |_| try writer.writeAll("  ");

  if (expected.confirmed) try writer.print("{s}: {f}\n", .{ name, expected.answer })
  else try writer.print("{s}: null # {f}\n", .{ name, expected.answer });
}

fn doExportForIds(
  self: *const ExpectedAnswers,
  ids: []const []const u8,
  indent: usize,
  writer: *std.Io.Writer
) !void {
  if (ids.len == 0) return;

  var index: usize = 0;
  while (index < ids.len) {
    const id = ids[index];

    if (std.mem.countScalar(u8, id, ':') <= indent) {
      try self.doExportForAnswer(id, indent, writer);
      index += 1;
      continue;
    }

    var colonIndex: usize = 0;
    for (0..indent + 1) |_| colonIndex = std.mem.findScalarPos(u8, id, colonIndex + 1, ':').?;
    const prefix = id[0..colonIndex + 1];

    var lastIndex = index + 1;
    while (lastIndex < ids.len and std.mem.startsWith(u8, ids[lastIndex], prefix)) lastIndex += 1;

    const groupName = name: {
      var parts = std.mem.splitScalar(u8, id, ':');
      for (0..indent) |_| _ = parts.next();
      break :name parts.next().?;
    };

    for (0..indent) |_| try writer.writeAll("  ");
    try writer.print("{s}:\n", .{ groupName });

    try self.doExportForIds(ids[index..lastIndex], indent + 1, writer);
    index = lastIndex;
  }
}

pub fn doExport(self: *const ExpectedAnswers, writer: *std.Io.Writer) !void {
  const ids = try self.allocator.alloc([]const u8, self.map.count());
  defer self.allocator.free(ids);

  var it = self.map.keyIterator();
  var index: usize = 0;
  while (it.next()) |key_ptr| : (index += 1) ids[index] = key_ptr.*;

  std.mem.sort([]const u8, ids, {}, utils.ascAlphabetical);
  try self.doExportForIds(ids, 0, writer);
}
