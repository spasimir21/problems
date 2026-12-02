const AOC = @import("aoc");

pub const Year: AOC.Year = .{
  .year = 2025,
  .days = &.{
    @import("./day-1.zig").Day,
    @import("./day-2.zig").Day,
    @import("./day-3.zig").Day,
    @import("./day-4.zig").Day,
    @import("./day-5.zig").Day,
    @import("./day-6.zig").Day,
    @import("./day-7.zig").Day,
    @import("./day-8.zig").Day,
    @import("./day-9.zig").Day,
    @import("./day-10.zig").Day,
    @import("./day-11.zig").Day,
    @import("./day-12.zig").Day
  }
};
