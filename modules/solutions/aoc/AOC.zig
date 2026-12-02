pub const @"2025" = @import("./2025/2025.zig").Year;
pub const @"2026" = @import("./2026/2026.zig").Year;

pub const problems =
  @"2025".getProblems() ++
  @"2026".getProblems();
