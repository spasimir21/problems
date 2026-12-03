const std = @import("std");

const Build = std.Build;

fn scanSolutionsForSet(
  b: *Build,
  provider: []const u8,
  set: []const u8,
  path: []const u8,
  source: *std.Io.Writer,
  allImports: *std.ArrayList(Build.Module.Import),
  imports: []const Build.Module.Import
) !void {
  b.dependOnDirectoryContents(b.path(path));

  var solutions: std.ArrayList([]const u8) = .empty;

  try source.print("pub const @\"{s}\" = struct {{\n", .{ set });

  const dir = try b.root.root_dir.handle.openDir(b.graph.io, path, .{ .iterate = true });
  defer dir.close(b.graph.io);

  var dirIt = dir.iterate();
  while (try dirIt.next(b.graph.io)) |entry| {
    if (entry.kind != .file or !std.mem.endsWith(u8, entry.name, ".zig")) continue;
    const solution = b.dupe(entry.name)[0..entry.name.len - 4];
    const solutionIndex = allImports.items.len;

    try allImports.append(b.allocator, .{
      .name = b.fmt("solution-{d}", .{ solutionIndex }),
      .module = b.createModule(.{
        .root_source_file = b.path(b.pathJoin(&.{ path, entry.name })),
        .imports = imports
      })
    });

    try source.print("pub const @\"{s}\" = @import(\"solution-{d}\");\n", .{ solution, solutionIndex });

    try solutions.append(b.allocator, solution);
  }

  try source.print(
    "pub const problems = providers.@\"{s}\".getProblemsOfSet(\"{s}\", .{{ ",
    .{ provider, set }
  );

  for (solutions.items) |solution| try source.print("@\"{s}\", ", .{ solution });
  try source.writeAll("});\n};\n");
}

fn scanSolutionsForProvider(
  b: *Build,
  provider: []const u8,
  path: []const u8,
  source: *std.Io.Writer,
  allImports: *std.ArrayList(Build.Module.Import),
  imports: []const Build.Module.Import
) !void {
  b.dependOnDirectoryContents(b.path(path));

  var sets: std.ArrayList([]const u8) = .empty;

  try source.print("pub const @\"{s}\" = struct {{\n", .{ provider });

  const dir = try b.root.root_dir.handle.openDir(b.graph.io, path, .{ .iterate = true });
  defer dir.close(b.graph.io);

  var dirIt = dir.iterate();
  while (try dirIt.next(b.graph.io)) |entry| {
    if (entry.kind != .directory) continue;

    try scanSolutionsForSet(b, provider, entry.name, b.pathJoin(&.{ path, entry.name }), source, allImports, imports);
    try sets.append(b.allocator, b.dupe(entry.name));
  }

  try source.writeAll("pub const problems = ");
  for (sets.items, 0..) |set, i| {
    try source.print("@\"{s}\".problems", .{ set });
    if (i < sets.items.len - 1) try source.writeAll(" ++ ");
  }
  try source.writeAll(";\n};\n");
}

pub fn addSolutionsModule(
  b: *Build,
  name: []const u8,
  rootPath: []const u8,
  imports: []const Build.Module.Import
) *Build.Module {
  b.dependOnDirectoryContents(b.path(rootPath));

  var providers: std.ArrayList([]const u8) = .empty;

  var source: std.Io.Writer.Allocating = .init(b.allocator);
  const writer = &source.writer;

  var allImports: std.ArrayList(Build.Module.Import) = .empty;

  writer.writeAll("const providers = @import(\"providers\");\n") catch @panic("OOM");

  const dir = b.root.root_dir.handle.openDir(b.graph.io, rootPath, .{ .iterate = true }) catch @panic("Couldn't open directory!");
  defer dir.close(b.graph.io);

  var dirIt = dir.iterate();
  while (dirIt.next(b.graph.io) catch @panic("Couldn't iterate directory!")) |entry| {
    if (entry.kind != .directory) continue;

    scanSolutionsForProvider(b, entry.name, b.pathJoin(&.{ rootPath, entry.name }), writer, &allImports, imports) catch |err| @panic(@errorName(err));
    providers.append(b.allocator, b.dupe(entry.name)) catch @panic("OOM");
  }

  writer.writeAll("pub const problems = ") catch @panic("OOM");
  for (providers.items, 0..) |provider, i| {
    writer.print("@\"{s}\".problems", .{ provider }) catch @panic("OOM");
    if (i < providers.items.len - 1) writer.writeAll(" ++ ") catch @panic("OOM");
  }
  writer.writeAll(";\n") catch @panic("OOM");

  allImports.appendSlice(b.allocator, imports) catch @panic("OOM");

  const wf = b.addWriteFiles();
  return b.addModule(name, .{
    .root_source_file = wf.add(b.fmt("{s}.zig", .{ name }), source.written()),
    .imports = allImports.items
  });
}
