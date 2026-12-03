const std = @import("std");

const Build = std.Build;

pub fn addProvidersModule(b: *Build, name: []const u8, rootPath: []const u8, imports: []const Build.Module.Import) *Build.Module {
  const root = b.path(rootPath);
  b.dependOnDirectoryContents(root);

  var providers: std.ArrayList([]const u8) = .empty;

  const dir = b.root.root_dir.handle.openDir(b.graph.io, rootPath, .{ .iterate = true }) catch @panic("Couldn't open directory!");
  defer dir.close(b.graph.io);

  var dirIt = dir.iterate();
  while (dirIt.next(b.graph.io) catch @panic("Couldn't iterate directory!")) |entry| {
    if (entry.kind != .directory) continue;
    providers.append(b.allocator, b.dupe(entry.name)) catch @panic("OOM");
  }

  var source: std.Io.Writer.Allocating = .init(b.allocator);
  const writer = &source.writer;

  for (providers.items) |provider|
    writer.print("pub const @\"{s}\" = @import(\"{s}\");\n", .{ provider, provider }) catch @panic("OOM");

  writer.writeAll("pub const all = .{ ") catch @panic("OOM");
  for (providers.items) |provider| writer.print("@\"{s}\", ", .{ provider }) catch @panic("OOM");
  writer.writeAll("};\n") catch @panic("OOM");

  const wf = b.addWriteFiles();
  const barrel = wf.add(b.fmt("{s}.zig", .{ name }), source.written());

  const module = b.addModule(name, .{
    .root_source_file = barrel,
    .imports = imports
  });

  for (providers.items) |provider|
    module.addImport(provider, b.createModule(.{
      .root_source_file = root.path(b, provider).path(b, "root.zig"),
      .imports = imports
    }));

  return module;
}
