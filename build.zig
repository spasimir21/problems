const std = @import("std");

pub const Filter = struct {
  requiredTags: []const []const u8,
  forbiddenTags: []const []const u8
};

fn parseFilter(tags: []const u8, allocator: std.mem.Allocator) !Filter {
  var it = std.mem.splitScalar(u8, tags, ',');

  var forbiddenCount: usize = 0;
  var requiredCount: usize = 0;
  while (it.next()) |raw| {
    const tag = std.mem.trim(u8, raw, " ");
    if (tag.len == 0) continue;

    if (tag[0] == '!') forbiddenCount += 1
    else requiredCount += 1;
  }

  const forbiddenTags = try allocator.alloc([]const u8, forbiddenCount);
  const requiredTags = try allocator.alloc([]const u8, requiredCount);

  forbiddenCount = 0;
  requiredCount = 0;
  it.reset();
  while (it.next()) |raw| {
    const tag = std.mem.trim(u8, raw, " ");
    if (tag.len == 0) continue;

    if (tag[0] == '!') {
      forbiddenTags[forbiddenCount] = tag[1..];
      forbiddenCount += 1;
    } else {
      requiredTags[requiredCount] = tag;
      requiredCount += 1;
    }
  }

  return .{ .forbiddenTags = forbiddenTags, .requiredTags = requiredTags };
}

pub fn build(b: *std.Build) void {
  const target = b.standardTargetOptions(.{});
  const optimize = b.standardOptimizeOption(.{});

  const common = b.createModule(.{
    .root_source_file = b.path("common/root.zig"),
    .target = target
  });

  const main = b.createModule(.{
    .root_source_file = b.path("src/main.zig"),
    .target = target,
    .optimize = optimize,
    .imports = &.{ .{ .name = "common", .module = common } }
  });

  const config = b.addOptions();
  main.addOptions("config", config);

  const filter =
    parseFilter(
      b.option(
        []const u8,
        "tags",
        "A comma-separated list of tags used to filter which problems are included in the build"
      ) orelse "",
      b.allocator
    ) catch |err| @panic(@errorName(err));

  config.addOption([]const []const u8, "requiredTags", filter.requiredTags);
  config.addOption([]const []const u8, "forbiddenTags", filter.forbiddenTags);

  const exe = b.addExecutable(.{ .name = "problems", .root_module = main });

  b.installArtifact(exe);

  const run_cmd = b.addRunArtifact(exe);
  if (b.args) |args| run_cmd.addArgs(args);

  const run_step = b.step("run", "Run the app");
  run_cmd.step.dependOn(b.getInstallStep());
  run_step.dependOn(&run_cmd.step);

  const check_step = b.step("check", "Check if everything compiles");
  const check_exe = b.addExecutable(.{ .name = "problems_check", .root_module = main });
  check_step.dependOn(&check_exe.step);
}
