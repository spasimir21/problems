const std = @import("std");

const Build = std.Build;

const Modules = @This();

pub const ModuleDefinition = struct {
  name: []const u8,
  module: *Build.Module,
  imports: []const []const u8 = &.{},
  public: bool = false
};

imports: []const Build.Module.Import,

pub fn create(b: *Build, definitions: []const ModuleDefinition) Modules {
  const imports = b.allocator.alloc(Build.Module.Import, definitions.len) catch @panic("OOM");

  for (definitions, 0..) |definition, i| {
    imports[i] = .{ .name = definition.name, .module = definition.module };

    for (definition.imports) |name|
      for (definitions) |other| {
        if (!std.mem.eql(u8, other.name, name)) continue;
        definition.module.addImport(name, other.module);
        break;
      };

    if (definition.public)
      b.modules.put(b.graph.arena, b.dupe(definition.name), definition.module) catch @panic("OOM");
  }

  return .{ .imports = imports };
}
