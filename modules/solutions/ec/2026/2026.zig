const EC = @import("ec");

pub const Year: EC.Event = .{
  .event = .{ .year = 2026 },
  .quests = &.{
    @import("./quest-1.zig").Quest,
    @import("./quest-2.zig").Quest,
    @import("./quest-3.zig").Quest,
    @import("./quest-4.zig").Quest,
    @import("./quest-5.zig").Quest,
    @import("./quest-6.zig").Quest,
    @import("./quest-7.zig").Quest,
    @import("./quest-8.zig").Quest,
    @import("./quest-9.zig").Quest,
    @import("./quest-10.zig").Quest,
    @import("./quest-11.zig").Quest,
    @import("./quest-12.zig").Quest,
    @import("./quest-13.zig").Quest,
    @import("./quest-14.zig").Quest,
    @import("./quest-15.zig").Quest,
    @import("./quest-16.zig").Quest,
    @import("./quest-17.zig").Quest,
    @import("./quest-18.zig").Quest,
    @import("./quest-19.zig").Quest,
    @import("./quest-20.zig").Quest
  }
};
