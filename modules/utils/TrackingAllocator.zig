const std = @import("std");

backingAllocator: std.mem.Allocator,
current: usize = 0,
peak: usize = 0,

pub fn allocator(self: *@This()) std.mem.Allocator {
  return .{
    .ptr = self,
    .vtable = &.{
      .alloc = &alloc,
      .resize = &resize,
      .remap = &remap,
      .free = &free
    }
  };
}

fn updateStats(self: *@This(), current: usize) void {
  self.current = current;
  self.peak = @max(self.peak, current);
}

fn alloc(selfOpaque: *anyopaque, len: usize, alignment: std.mem.Alignment, ret_addr: usize) ?[*]u8 {
  const self: *@This() = @ptrCast(@alignCast(selfOpaque));
  const memory = self.backingAllocator.rawAlloc(len, alignment, ret_addr);
  if (memory) |_| self.updateStats(self.current + len);
  return memory;
}

fn resize(selfOpaque: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ret_addr: usize) bool {
  const self: *@This() = @ptrCast(@alignCast(selfOpaque));
  const didSucceed = self.backingAllocator.rawResize(memory, alignment, new_len, ret_addr);
  if (didSucceed) self.updateStats(self.current + new_len - memory.len);
  return didSucceed;
}

fn remap(selfOpaque: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ret_addr: usize) ?[*]u8 {
  const self: *@This() = @ptrCast(@alignCast(selfOpaque));
  const newMemory = self.backingAllocator.rawRemap(memory, alignment, new_len, ret_addr);
  if (newMemory) |_| self.updateStats(self.current + new_len - memory.len);
  return newMemory;
}

fn free(selfOpaque: *anyopaque, memory: []u8, alignment: std.mem.Alignment, ret_addr: usize) void {
  const self: *@This() = @ptrCast(@alignCast(selfOpaque));
  self.backingAllocator.rawFree(memory, alignment, ret_addr);
  self.updateStats(self.current - memory.len);
}
