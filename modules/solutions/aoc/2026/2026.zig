const AOC = @import("aoc");

pub const Year: AOC.Year = .{
  .year = 2026,
  .days = &.{
    @import("./day-1.zig").Day,
    @import("./day-2.zig").Day,
    @import("./day-3.zig").Day
  }
};
