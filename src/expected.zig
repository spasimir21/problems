const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;

pub const Answers = std.StringHashMap(Problem.Answer);

pub fn importAnswers(source: []const u8, answers: *Answers, allocator: std.mem.Allocator, arena: std.mem.Allocator) !void {
  var path: std.ArrayList([]const u8) = .empty;
  defer path.deinit(allocator);

  var indents: std.ArrayList(usize) = .empty;
  defer indents.deinit(allocator);

  try indents.append(allocator, 0);

  var lines = std.mem.tokenizeAny(u8, source, "\r\n");
  while (lines.next()) |fullLine| {
    const line = std.mem.trimStart(u8, fullLine, " ");
    const indent = fullLine.len - line.len;

    if (indent > indents.items[indents.items.len - 1]) try indents.append(allocator, indent)
    else if (indent < indents.items[indents.items.len - 1]) {
      var i = indents.items.len;
      while (i > 0) {
        i -= 1;
        if (indents.items[i] <= indent) break;
      }
      path.shrinkRetainingCapacity(i);
      indents.shrinkRetainingCapacity(i + 1);
    }

    var it = std.mem.tokenizeAny(u8, line, " ");

    const name = std.mem.trimEnd(u8, it.next().?, ":");

    if (it.next()) |value| {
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
        try answers.put(
          id,
          if (std.fmt.parseUnsigned(usize, value, 10)) |n| .{ .usize = n }
          else |_| .{ .borrowedString = try arena.dupe(u8, value) }
        );
    } else try path.append(allocator, name);
  }
}

fn exportAnswer(
  answers: *const Answers,
  results: []const Problem.WithResult,
  id: []const u8,
  indent: usize,
  writer: *std.Io.Writer
) !void {
  var parts = std.mem.splitBackwardsScalar(u8, id, ':');
  const name = parts.first();

  const answer = answers.get(id);

  for (0..indent) |_| try writer.writeAll("  ");
  try writer.print("{s}: {?f}", .{ name, answer });

  if (answer == null)
    for (results) |result| {
      if (!std.mem.eql(u8, result.problem.id, id) or result.result.status != .Unknown) continue;
      
      if (result.result.answer) |a| try writer.print(" # {f}", .{ a })
      else |_| {}

      break;
    };

  try writer.writeByte('\n');
}

fn exportAnswersInternal(
  answers: *const Answers,
  results: []const Problem.WithResult,
  ids: []const []const u8,
  indent: usize,
  writer: *std.Io.Writer
) !void {
  if (ids.len == 0) return;

  var index: usize = 0;
  while (index < ids.len) {
    const id = ids[index];

    if (std.mem.countScalar(u8, id, ':') <= indent) {
      try exportAnswer(answers, results, id, indent, writer);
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

    try exportAnswersInternal(answers, results, ids[index..lastIndex], indent + 1, writer);
    index = lastIndex;
  }
}

pub fn exportAnswers(
  answers: *const Answers,
  problems: []const Problem,
  results: []const Problem.WithResult,
  writer: *std.Io.Writer,
  allocator: std.mem.Allocator
) !void {
  var count: usize = 0;
  for (problems) |problem| {
    if (problem.expected == null) count += 1;
  }

  const ids = try allocator.alloc([]const u8, count);
  defer allocator.free(ids);

  count = 0;
  for (problems) |problem|
    if (problem.expected == null) {
      ids[count] = problem.id;
      count += 1;
    };

  try exportAnswersInternal(answers, results, ids, 0, writer);
}
