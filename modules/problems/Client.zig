const Secrets = @import("./Secrets.zig");
const Problem = @import("./Problem.zig");

const std = @import("std");

const Client = @This();

pub const VTable = struct {
  fetchInput: ?*const fn (context: *const anyopaque, secrets: *const Secrets, io: std.Io, allocator: std.mem.Allocator) anyerror![]const u8 = null,
  submitAnswer: ?*const fn (context: *const anyopaque, answer: Problem.Answer, secrets: *const Secrets, io: std.Io, allocator: std.mem.Allocator) anyerror!Problem.Result.Status = null
};

context: *const anyopaque,
vtable: *const VTable,

pub fn canFetchInput(self: Client) bool {
  return self.vtable.fetchInput != null;
}

pub fn fetchInput(self: Client, secrets: *const Secrets, io: std.Io, allocator: std.mem.Allocator) !?[]const u8 {
  return try (self.vtable.fetchInput orelse return null)(self.context, secrets, io, allocator);
}

pub fn canSubmitAnswer(self: Client) bool {
  return self.vtable.submitAnswer != null;
}

pub fn submitAnswer(self: Client, answer: Problem.Answer, secrets: *const Secrets, io: std.Io, allocator: std.mem.Allocator) !Problem.Result.Status {
  return try (self.vtable.submitAnswer orelse return .Unknown)(self.context, answer, secrets, io, allocator);
}
