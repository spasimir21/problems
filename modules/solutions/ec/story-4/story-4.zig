const EC = @import("ec");

pub const Story: EC.Event = .{
  .event = .{ .story = 4 },
  .quests = &.{
    @import("./quest-1.zig").Quest,
    @import("./quest-2.zig").Quest,
    @import("./quest-3.zig").Quest
  }
};
