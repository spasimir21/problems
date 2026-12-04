const Template = @import("problems").Template;
const providers = @import("providers");
const config = @import("config");
const utils = @import("utils");
const std = @import("std");

const CLI = utils.CLI.ArgumentParser(config.name ++ "-new", "[provider] [set] [template] [...template arguments]", &.{
  .{
    .name = "help",
    .kind = .Flag,
    .shortName = "h",
    .description = "Displays this help screen."
  },
  .{
    .name = "force",
    .shortName = "f",
    .kind = .Flag,
    .description = "Allows existing files to be overwritten."
  },
  .{
    .name = "solutions-root",
    .kind = .Value,
    .description = "The root path of all solutions.",
    .default = "solutions"
  },
  .{
    .name = "no-ansi",
    .kind = .Flag,
    .description = "Stops the output from containing ANSI escape sequences."
  }
});

fn printHelp(stdout: *std.Io.Writer) !void {
  try stdout.writeAll(CLI.HELP_MESSAGE);

  try stdout.writeAll("\nTemplates:\n");
  inline for (@typeInfo(providers).@"struct".decl_names) |provider| {
    if (comptime std.mem.eql(u8, provider, "all")) continue;
    try stdout.print("  - {s}\n", .{ provider });

    const templates = @field(providers, provider).templates;
    for (templates) |template|
      try stdout.print("    - {s} {s} - {s}\n", .{ template.id, template.arguments, template.description });
  }
}

pub fn main(init: std.process.Init) !void {
  var stdout: utils.File.Writer(4096) = .create(.stdout(), init.io);
  defer stdout.flush() catch {};
  stdout.begin();

  var stderr: utils.File.Writer(4096) = .create(.stderr(), init.io);
  defer stderr.flush() catch {};
  stderr.begin();

  var args: CLI.Arguments = try CLI.parseArguments(init.minimal.args, init.gpa);
  defer CLI.deinitArguments(&args);

  const ansi: utils.ANSI.Formatter = .{ .ANSI = config.ansi and !args.@"no-ansi" };

  for (args.warnings) |warning|
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Warning] {f}", .{ warning }, &.{ .Yellow })
    });

  try stderr.writer().flush();

  if (args.help) {
    try printHelp(stdout.writer());
    return;
  }

  if (args.positional.len < 3) {
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Error] At least 3 positional arguments must be provided!", .{}, &.{ .Red })
    });

    try stderr.writer().flush();
    std.process.exit(1);
  }

  const provider = args.positional[0];
  const set = args.positional[1];
  const templateId = args.positional[2];
  const templateArgs = args.positional[3..];

  var templates: ?[]const Template = null;
  inline for (@typeInfo(providers).@"struct".decl_names) |name|
    if (std.mem.eql(u8, name, provider) and comptime !std.mem.eql(u8, name, "all")) {
      templates = @field(providers, name).templates;
    };

  if (templates == null) {
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Error] Provider `{s}` not found!", .{ provider }, &.{ .Red })
    });

    try stderr.writer().flush();
    std.process.exit(1);
  }

  var template: ?Template = null;
  for (templates.?) |t|
    if (std.mem.eql(u8, t.id, templateId)) {
      template = t;
      break;
    };

  if (template == null) {
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Error] Template `{s}` not found for provider `{s}`!", .{ templateId, provider }, &.{ .Red })
    });

    try stderr.writer().flush();
    std.process.exit(1);
  }

  if (!try template.?.validateArgs(templateArgs, stderr.writer(), &ansi, init.gpa)) {
    try stderr.writer().flush();
    std.process.exit(1);
  }

  const filename = try template.?.getFilename(templateArgs, init.gpa);
  defer init.gpa.free(filename);

  const path = try std.fs.path.join(init.gpa, &.{ args.@"solutions-root", provider, set, filename });
  defer init.gpa.free(path);

  const cwd: std.Io.Dir = .cwd();

  if (std.fs.path.dirname(path)) |dirname| try cwd.createDirPath(init.io, dirname);

  const file = cwd.createFile(init.io, path, .{ .exclusive = !args.force }) catch |err| switch (err) {
    error.PathAlreadyExists => {
      try stderr.writer().print("{f}\n", .{
        ansi.format("[Error] {s} already exists! Try again with --force.", .{ path }, &.{ .Red })
      });

      try stderr.writer().flush();
      std.process.exit(1);
    },
    else => return err
  };

  var writer: utils.File.Writer(4096) = .create(file, init.io);
  defer writer.finish();

  writer.begin();

  try template.?.write(templateArgs, writer.writer(), init.gpa);

  try stdout.writer().print("{f} Created {f}\n", .{
    ansi.format("[+]", .{}, &.{ .BrightGreen }),
    ansi.format("{s}", .{ path }, &.{ .Bold, .Underline })
  });

  const name = if (std.mem.lastIndexOfScalar(u8, filename, '.')) |index| filename[0..index] else filename;

  try stdout.writer().print("{f} Run with {f}\n", .{
    ansi.format("[i]", .{}, &.{ .BrightBlue }),
    ansi.format("zig build run -- {s} {s} {s}", .{ provider, set, name }, &.{ .Bold, .Underline })
  });
}
