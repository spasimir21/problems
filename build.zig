const addProvidersModule = @import("./build/providers.zig").addProvidersModule;
const addSolutionsModule = @import("./build/solutions.zig").addSolutionsModule;
const parseConfig = @import("./build/config.zig").parse;
const steps = @import("./build/steps.zig");

const std = @import("std");

const Build = std.Build;

const EXECUTABLE_NAME = "problems";

const Config = struct {
  name: []const u8,
  ansi: bool,
  requiredTags: []const []const u8,
  forbiddenTags: []const []const u8,

  pub const Options = struct {
    filter: []const u8 = "",
    ansi: bool = true,

    pub const Descriptions = .{
      .filter = "A filter to select which problems are included in the executable.",
      .ansi = "Enable ANSI output in the executable (default: true)."
    };
  };

  pub const Extra = struct {
    name: []const u8
  };

  pub fn parse(extra: Extra, options: Options, allocator: std.mem.Allocator) !Config {
    var requiredTags: std.ArrayList([]const u8) = .empty;
    defer requiredTags.deinit(allocator);

    var forbiddenTags: std.ArrayList([]const u8) = .empty;
    defer forbiddenTags.deinit(allocator);

    var it = std.mem.tokenizeAny(u8, options.filter, ", \t");
    while (it.next()) |tag|
      if (std.mem.startsWith(u8, tag, "!")) try forbiddenTags.append(allocator, tag[1..])
      else try requiredTags.append(allocator, tag);

    return .{
      .name = extra.name,
      .ansi = options.ansi,
      .requiredTags = try requiredTags.toOwnedSlice(allocator),
      .forbiddenTags = try forbiddenTags.toOwnedSlice(allocator),
    };
  }
};

pub fn build(b: *Build) void {
  const utils = b.addModule("utils", .{ .root_source_file = b.path("utils/root.zig") });

  const problems = b.addModule("problems", .{
    .root_source_file = b.path("problems/root.zig"),
    .imports = &.{
      .{ .name = "utils", .module = utils }
    }
  });

  const providers = addProvidersModule(b, "providers", "providers", &.{
    .{ .name = "utils", .module = utils },
    .{ .name = "problems", .module = problems }
  });

  const solutions = addSolutionsModule(b, "solutions", "solutions", &.{
    .{ .name = "utils", .module = utils },
    .{ .name = "problems", .module = problems },
    .{ .name = "providers", .module = providers }
  });

  const config = parseConfig(b, Config, Config.Extra { .name = EXECUTABLE_NAME });

  const newTool = b.createModule(.{
    .root_source_file = b.path("tools/new.zig"),
    .target = b.graph.host,
    .optimize = .fast,
    .imports = &.{
      .{ .name = "utils", .module = utils },
      .{ .name = "problems", .module = problems },
      .{ .name = "providers", .module = providers },
      .{ .name = "config", .module = config }
    }
  });

  _ = steps.addToolStep(b, "new", newTool, "Quickly add new solutions through templates");

  const main = b.createModule(.{
    .root_source_file = b.path("main.zig"),
    .target = b.standardTargetOptions(.{}),
    .optimize = b.standardOptimizeOption(.{}),
    .imports = &.{
      .{ .name = "utils", .module = utils },
      .{ .name = "problems", .module = problems },
      .{ .name = "solutions", .module = solutions },
      .{ .name = "config", .module = config }
    }
  });

  _ = steps.addRunStep(b, EXECUTABLE_NAME, main);

  _ = steps.addCheckStep(b, main);
}
