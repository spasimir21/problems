const Template = @import("problems").Template;
const utils = @import("utils");
const std = @import("std");

const TEMPLATE =
  \\const Problem = @import("problems").Problem;
  \\const EC = @import("providers").ec;
  \\const utils = @import("utils");
  \\const std = @import("std");
  \\
  \\const TEST_INPUTS = .{{
  \\  \\
  \\}};
  \\
  \\pub const Input = struct {{
  \\  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {{
  \\    _ = source;
  \\    _ = allocator;
  \\    return .{{}};
  \\  }}
  \\
  \\  pub fn deinit(self: *Input) void {{
  \\    _ = self;
  \\  }}
  \\}};
  \\
  \\fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {{
  \\  var input: Input = try .init(rawInput, allocator);
  \\  defer input.deinit();
  \\  
  \\  return .{{ .usize = 0 }};
  \\}}
  \\
  \\pub const Quest: EC.Quest = .{{
  \\  .quest = {s},
  \\  .parts = &.{{
  \\    .{{ .run = &part1, .@"test" = .{{ .input = TEST_INPUTS[0], .expected = .{{ .usize = 0 }} }} }}
  \\  }}
  \\}};
  \\
  ;

fn validateTemplateArgs(args: []const []const u8, stderr: *std.Io.Writer, ansi: *const utils.ANSI.Formatter, _: std.mem.Allocator) !bool {
  if (args.len == 0) {
    try stderr.print("{f}\n", .{
      ansi.format("[Error] The quest's number must be provided as a positional argument!", .{}, &.{ .Red })
    });

    return false;
  }

  if (std.fmt.parseUnsigned(usize, args[0], 10)) |_| {}
  else |_| {
    try stderr.print("{f}\n", .{
      ansi.format("[Error] The quest's number must be a non-negative integer!", .{}, &.{ .Red })
    });

    return false;
  }
  
  return true;
}

fn getQuestFilename(args: []const []const u8, allocator: std.mem.Allocator) ![]const u8 {
  return allocator.print("quest-{s}.zig", .{ args[0] });
}

fn writeTemplate(args: []const []const u8, writer: *std.Io.Writer, _: std.mem.Allocator) !void {
  try writer.print(TEMPLATE, .{ args[0] });
}

pub const templates: []const Template = &.{
  .{
    .id = "quest",
    .arguments = "[n]",
    .description = "An EC Quest",
    .validateArgs = &validateTemplateArgs,
    .getFilename = &getQuestFilename,
    .write = &writeTemplate
  }
};
