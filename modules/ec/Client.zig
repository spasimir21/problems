const EventId = @import("./Event.zig").EventId;

const problems = @import("problems");
const std = @import("std");

pub const Context = struct {
  event: EventId,
  quest: usize,
  part: usize
};

pub fn client(context: *const Context) problems.Problem.Client {
  return .{
    .context = context,
    .vtable = &.{
      .fetchInput = &fetchInput,
      .submitAnswer = &submitAnswer
    }
  };
}

const EncodedInput = struct {
  @"1": []const u8,
  @"2": []const u8,
  @"3": []const u8
};

const Keys = struct {
  key1: ?[]const u8 = null,
  answer1: ?[]const u8 = null,
  key2: ?[]const u8 = null,
  answer2: ?[]const u8 = null,
  key3: ?[]const u8 = null,
  answer3: ?[]const u8 = null
};

fn fetchInput(
  opaqueContext: *const anyopaque,
  secrets: *const problems.Secrets,
  io: std.Io,
  allocator: std.mem.Allocator
) ![]const u8 {
  const context: *const Context = @ptrCast(@alignCast(opaqueContext));

  var http: std.http.Client = .{ .allocator = allocator, .io = io };
  defer http.deinit();

  const seed = try std.fmt.parseUnsigned(usize, secrets.get("EC_SEED") orelse return error.MissingSecret, 10);

  const inputUrl = try std.fmt.allocPrint(allocator, "https://everybody.codes/assets/{d}/{d}/input/{d}.json", .{ context.event.numericId(), context.quest, seed });
  defer allocator.free(inputUrl);

  const keyUrl = try std.fmt.allocPrint(allocator, "https://api.everybody.codes/event/{d}/quest/{d}", .{ context.event.numericId(), context.quest });
  defer allocator.free(keyUrl);

  const cookie = try std.fmt.allocPrint(allocator, "everybody-codes={s}", .{ secrets.get("EC_SESSION") orelse return error.MissingSecret });
  defer allocator.free(cookie);

  var response: std.Io.Writer.Allocating = .init(allocator);
  defer response.deinit();

  const inputResult = try http.fetch(.{
    .location = .{ .url = inputUrl },
    .method = .GET,
    .headers = .{ .user_agent = .{ .override = "curl/8.0.0" } },
    .response_writer = &response.writer
  });

  if (inputResult.status != .ok) return error.FailedRequest;

  const encodedInputJSON = try std.json.parseFromSlice(EncodedInput, allocator, response.written(), .{ .allocate = .alloc_if_needed, .ignore_unknown_fields = true });
  defer encodedInputJSON.deinit();

  const encodedInput = switch (context.part) {
    1 => encodedInputJSON.value.@"1",
    2 => encodedInputJSON.value.@"2",
    3 => encodedInputJSON.value.@"3",
    else => unreachable
  };

  const encryptedInput = try allocator.alloc(u8, encodedInput.len / 2);
  defer allocator.free(encryptedInput);

  _ = try std.fmt.hexToBytes(encryptedInput, encodedInput);

  response.clearRetainingCapacity();

  const keyResult = try http.fetch(.{
    .location = .{ .url = keyUrl },
    .method = .GET,
    .headers = .{ .user_agent = .{ .override = "curl/8.0.0" } },
    .extra_headers = &.{ .{ .name = "Cookie", .value = cookie } },
    .response_writer = &response.writer
  });

  if (keyResult.status != .ok) return error.FailedRequest;

  const keysJSON = try std.json.parseFromSlice(Keys, allocator, response.written(), .{ .allocate = .alloc_if_needed, .ignore_unknown_fields = true });
  defer keysJSON.deinit();

  const key = switch (context.part) {
    1 => keysJSON.value.key1,
    2 => keysJSON.value.key2,
    3 => keysJSON.value.key3,
    else => unreachable
  } orelse return error.InputLocked;

  var ctx = std.crypto.core.aes.Aes256.initDec(key[0..32].*);

  const input = try allocator.alloc(u8, encryptedInput.len);
  defer allocator.free(input);

  var previous = key[0..16].*;
  for (0..encryptedInput.len / 16) |i| {
    const offset = i * 16;
    const block = encryptedInput[offset..][0..16].*;

    var decrypted: [16]u8 = undefined;
    ctx.decrypt(&decrypted, &block);

    for (0..16) |j| input[offset + j] = decrypted[j] ^ previous[j];

    previous = block;
  }

  return allocator.dupe(u8, input[0 .. input.len - input[input.len - 1]]);
}

const SubmitResult = struct { correct: bool };

fn submitAnswer(
  opaqueContext: *const anyopaque,
  answer: problems.Problem.Answer,
  secrets: *const problems.Secrets,
  io: std.Io,
  allocator: std.mem.Allocator
) !problems.Problem.Result.Status {
  const context: *const Context = @ptrCast(@alignCast(opaqueContext));

  var http: std.http.Client = .{ .allocator = allocator, .io = io };
  defer http.deinit();

  const submitUrl = try std.fmt.allocPrint(allocator, "https://api.everybody.codes/event/{d}/quest/{d}/part/{d}/answer", .{ context.event.numericId(), context.quest, context.part });
  defer allocator.free(submitUrl);

  const cookie = try std.fmt.allocPrint(allocator, "everybody-codes={s}", .{ secrets.get("EC_SESSION") orelse return error.MissingSecret });
  defer allocator.free(cookie);

  const payload = try std.fmt.allocPrint(allocator, "{{ \"answer\": \"{f}\" }}", .{ answer });
  defer allocator.free(payload);

  var response: std.Io.Writer.Allocating = .init(allocator);
  defer response.deinit();

  const submitResult = try http.fetch(.{
    .location = .{ .url = submitUrl },
    .method = .POST,
    .headers = .{ .user_agent = .{ .override = "curl/8.0.0" } },
    .extra_headers = &.{
      .{ .name = "Cookie", .value = cookie },
      .{ .name = "Content-Type", .value = "application/json" }
    },
    .payload = payload,
    .response_writer = &response.writer
  });

  switch (submitResult.status) {
    .ok => {},
    .conflict => {
      const keyUrl = try std.fmt.allocPrint(allocator, "https://api.everybody.codes/event/{d}/quest/{d}", .{ context.event.numericId(), context.quest });
      defer allocator.free(keyUrl);

      response.clearRetainingCapacity();
      const keyResult = try http.fetch(.{
        .location = .{ .url = keyUrl },
        .method = .GET,
        .headers = .{ .user_agent = .{ .override = "curl/8.0.0" } },
        .extra_headers = &.{ .{ .name = "Cookie", .value = cookie } },
        .response_writer = &response.writer
      });

      if (keyResult.status != .ok) return error.FailedRequest;

      const keysJSON = try std.json.parseFromSlice(Keys, allocator, response.written(), .{ .allocate = .alloc_if_needed, .ignore_unknown_fields = true });
      defer keysJSON.deinit();

      const correctAnswer = switch (context.part) {
        1 => keysJSON.value.answer1,
        2 => keysJSON.value.answer2,
        3 => keysJSON.value.answer3,
        else => unreachable
      } orelse return .Unknown;

      return if (answer.equal(.{ .string = correctAnswer })) .Correct else .Incorrect;
    },
    .too_many_requests => return error.RateLimit,
    else => return error.FailedRequest
  }

  const resultJSON = try std.json.parseFromSlice(SubmitResult, allocator, response.written(), .{ .allocate = .alloc_if_needed, .ignore_unknown_fields = true });
  defer resultJSON.deinit();

  return if (resultJSON.value.correct) .Correct else .Incorrect;
}
