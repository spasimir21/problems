const Template = @import("problems").Template;
const utils = @import("utils");
const std = @import("std");

const TEMPLATE =
  \\const Problem = @import("problems").Problem;
  \\const AOC = @import("providers").aoc;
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
  \\pub const Day: AOC.Day = .{{
  \\  .day = {s},
  \\  .parts = &.{{
  \\    .{{ .run = &part1, .@"test" = .{{ .input = TEST_INPUTS[0], .expected = .{{ .usize = 0 }} }} }}
  \\  }}
  \\}};
  \\
  ;

fn validateTemplateArgs(args: []const []const u8, stderr: *std.Io.Writer, ansi: *const utils.ANSI.Formatter, _: std.mem.Allocator) !bool {
    if (args.len == 0) {
      try stderr.print("{f}\n", .{
        ansi.format("[Error] The day's number must be provided as a positional argument!", .{}, &.{ .Red })
      });

      return false;
    }

    if (std.fmt.parseUnsigned(usize, args[0], 10)) |_| {}
    else |_| {
      try stderr.print("{f}\n", .{
        ansi.format("[Error] The day's number must be a non-negative integer!", .{}, &.{ .Red })
      });

      return false;
    }
    
    return true;
}

fn getDayFilename(args: []const []const u8, allocator: std.mem.Allocator) ![]const u8 {
  return allocator.print("day-{s}.zig", .{ args[0] });
}

fn writeTemplate(args: []const []const u8, writer: *std.Io.Writer, _: std.mem.Allocator) !void {
  try writer.print(TEMPLATE, .{ args[0] });
}

pub const templates: []const Template = &.{
  .{
    .id = "day",
    .arguments = "[n]",
    .description = "An AOC Day",
    .validateArgs = &validateTemplateArgs,
    .getFilename = &getDayFilename,
    .write = &writeTemplate
  }
};
