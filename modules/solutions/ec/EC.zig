pub const @"2026" = @import("./2026/2026.zig").Year;

pub const Story3 = @import("./story-3/story-3.zig").Story;
pub const Story4 = @import("./story-4/story-4.zig").Story;

pub const problems =
  @"2026".getProblems() ++
  Story3.getProblems() ++
  Story4.getProblems();
