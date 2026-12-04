const Template = @import("problems").Template;
const providers = @import("providers");
const config = @import("config");
const utils = @import("utils");
const std = @import("std");

const CLI = utils.CLI.ArgumentParser(config.name ++ "-new", "[directory] [template] [...template arguments]", &.{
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
    .default = "./solutions"
  },
  .{
    .name = "no-ansi",
    .kind = .Flag,
    .description = "Stops the output from containing ANSI escape sequences."
  }
});

const templates: []const Template = templates: {
  var all: []const Template = &.{};
  for (providers.all) |provider| all = all ++ provider.templates;
  break :templates all;
};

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
    try stdout.writer().writeAll(CLI.HELP_MESSAGE);

    try stdout.writer().writeAll("\nTemplates:\n");
    for (templates) |template|
      try stdout.writer().print("  - {s} {s} - {s}\n", .{ template.id, template.arguments, template.description });

    return;
  }

  if (args.positional.len < 2) {
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Error] At least 2 positional arguments must be provided!", .{}, &.{ .Red })
    });

    try stderr.writer().flush();
    std.process.exit(1);
  }

  const subpath = args.positional[0];
  const templateId = args.positional[1];
  const templateArgs = args.positional[2..];

  var template: ?Template = null;
  for (templates) |t|
    if (std.mem.eql(u8, t.id, templateId)) {
      template = t;
      break;
    };

  if (template == null) {
    try stderr.writer().print("{f}\n", .{
      ansi.format("[Error] Template `{s}` not found!", .{ templateId }, &.{ .Red })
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

  const path = try std.fs.path.join(init.gpa, &.{ args.@"solutions-root", subpath, filename });
  defer init.gpa.free(path);

  const cwd: std.Io.Dir = .cwd();

  if (std.fs.path.dirname(path)) |dirname| try cwd.createDirPath(init.io, dirname);

  const file = cwd.createFile(init.io, path, .{ .exclusive = !args.force }) catch |err| switch (err) {
    error.PathAlreadyExists => {
      try stderr.writer().print("{f}\n", .{
        ansi.format("[Error] File already exists! Try again with --force.", .{}, &.{ .Red })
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

  try stdout.writer().print("{f} {f}\n", .{
    ansi.format("[+]", .{}, &.{ .BrightGreen }),
    ansi.format("{s}", .{ path }, &.{ .Bold, .Underline })
  });
}
