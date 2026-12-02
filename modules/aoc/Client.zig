const problems = @import("problems");
const std = @import("std");

pub const Context = struct {
  year: usize,
  day: usize,
  part: usize
};

pub fn client(context: *const Context) problems.Problem.Client {
  return .{
    .context = context,
    .vtable = &.{
      .fetchInput = &fetchInput
    }
  };
}

fn fetchInput(
  opaqueContext: *const anyopaque,
  secrets: *const problems.Secrets,
  io: std.Io,
  allocator: std.mem.Allocator
) ![]const u8 {
  const context: *const Context = @ptrCast(@alignCast(opaqueContext));

  const url = try std.fmt.allocPrint(allocator, "https://adventofcode.com/{d}/day/{d}/input", .{ context.year, context.day });
  defer allocator.free(url);

  const cookie = try std.fmt.allocPrint(allocator, "session={s}", .{ secrets.get("AOC_SESSION") orelse return error.MissingSecret });
  defer allocator.free(cookie);

  var http: std.http.Client = .{ .allocator = allocator, .io = io };
  defer http.deinit();

  var response: std.Io.Writer.Allocating = .init(allocator);
  defer response.deinit();

  const result = try http.fetch(.{
    .location = .{ .url = url },
    .method = .GET,
    .headers = .{ .user_agent = .{ .override = "curl/8.0.0" } },
    .extra_headers = &.{ .{ .name = "Cookie", .value = cookie } },
    .response_writer = &response.writer
  });

  return if (result.status == .ok) response.toOwnedSlice() else error.FailedRequest;
}
