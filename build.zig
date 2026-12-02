const Modules = @import("./build/Modules.zig");
const config = @import("./build/config.zig");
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
  const modules: Modules = .create(b, &.{
    .{
      .name = "config",
      .module = config.parse(
        b,
        Config,
        Config.Extra {
          .name = EXECUTABLE_NAME
        }
      )
    },
    .{
      .name = "problems",
      .module = b.createModule(.{ .root_source_file = b.path("modules/problems/root.zig") }),
      .imports = &.{ "utils" },
      .public = true
    },
    .{
      .name = "ec",
      .module = b.createModule(.{ .root_source_file = b.path("modules/ec/root.zig") }),
      .imports = &.{ "problems", "utils" },
      .public = true
    },
    .{
      .name = "aoc",
      .module = b.createModule(.{ .root_source_file = b.path("modules/aoc/root.zig") }),
      .imports = &.{ "problems", "utils" },
      .public = true
    },
    .{
      .name = "utils",
      .module = b.createModule(.{ .root_source_file = b.path("modules/utils/root.zig") })
    },
    .{
      .name = "solutions",
      .module = b.createModule(.{ .root_source_file = b.path("modules/solutions/root.zig") }),
      .imports = &.{ "problems", "ec", "aoc", "utils" },
      .public = true
    }
  });

  const main = b.createModule(.{
    .root_source_file = b.path("main.zig"),
    .target = b.standardTargetOptions(.{}),
    .optimize = b.standardOptimizeOption(.{}),
    .imports = modules.imports
  });

  _ = steps.addRunStep(b, EXECUTABLE_NAME, main);

  _ = steps.addCheckStep(b, main);
}
