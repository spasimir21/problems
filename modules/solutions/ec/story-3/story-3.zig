const EC = @import("ec");

pub const Story: EC.Event = .{
  .event = .{ .story = 3 },
  .quests = &.{
    @import("./quest-1.zig").Quest
  }
};
