const common = @import("common");
const std = @import("std");

const Problem = common.Problem;
const utils = common.utils;
const EC = common.EC;

const TEST_INPUTS = .{
  \\CCCCC
  \\MMMMM
  \\YYYYY
  \\KKKKK
  \\CCMYY
  \\
  \\CMYKC
  \\CMYKC
  \\CMYKC
  \\CMYKC
  \\CMYKC
  ,
  \\CCCCC
  \\MMMMM
  \\YYYYY
  \\KKKKK
  \\CCMYY
  \\
  \\14231
  \\14231
  \\14231
  \\14231
  \\14231
  ,
  \\CCCCYMMM
  \\CCMMMYYY
  \\CCCYYYMM
  \\MMCCCYYY
  \\YYYMMMCC
  \\CCYYMMKK
  \\MMYYCCKK
  \\YYYCCMMM
};

const Color = enum {
  C, M, Y, K,
  R, G, B,

  pub const CMYK = [_]@This() { .C, .M, .Y, .K };
  pub const RGB = [_]@This() { .R, .G, .B };

  pub fn mix(a: Color, b: Color) Color {
    if (a == b) return a;
    if (a == .K or b == .K) return .K;

    if (
      (a == .M and b == .Y) or
      (a == .Y and b == .M)
    )
      return .R;

    if (
      (a == .C and b == .Y) or
      (a == .Y and b == .C)
    )
      return .G;

    if (
      (a == .C and b == .M) or
      (a == .M and b == .C)
    )
      return .B;

    unreachable;
  }
};

const Layer = utils.Matrix(Color);
const Pattern = utils.Matrix(u8);

const Input = struct {
  lineIt: std.mem.SplitIterator(u8, .sequence),
  arena: std.heap.ArenaAllocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) Input {
    return .{ .lineIt = utils.splitLines(source), .arena = .init(allocator) };
  }

  pub fn nextLayer(self: *Input) !?Layer {
    const lineItSnapshot = self.lineIt;

    var height: usize = 0;
    var width: usize = 0;
    while (self.lineIt.next()) |line| : (height += 1) {
      if (line.len == 0) break;
      width = line.len;
    }

    if (height == 0) return null;
    self.lineIt = lineItSnapshot;

    const layer: Layer = try .init(width, height, undefined, self.arena.allocator());
    
    var y: usize = 0;
    while (self.lineIt.next()) |line| : (y += 1) {
      if (line.len == 0) break;
      for (0..line.len) |x| layer.set(x, y, std.meta.stringToEnum(Color, &.{ line[x] }) orelse unreachable);
    }

    return layer;
  }

  pub fn nextPattern(self: *Input) !?Pattern {
    const lineItSnapshot = self.lineIt;

    var height: usize = 0;
    var width: usize = 0;
    while (self.lineIt.next()) |line| : (height += 1) {
      if (line.len == 0) break;
      width = line.len;
    }

    if (height == 0) return null;
    self.lineIt = lineItSnapshot;

    const pattern: Pattern = try .init(width, height, 0, self.arena.allocator());
    
    var y: usize = 0;
    while (self.lineIt.next()) |line| : (y += 1) {
      if (line.len == 0) break;
      for (0..line.len) |x| pattern.set(x, y, line[x] - '1');
    }

    return pattern;
  }

  pub fn deinit(self: *Input) void {
    self.arena.deinit();
  }
};

fn countCrystals(width: usize, height: usize, context: anytype, comptime getColor: fn (@TypeOf(context), usize, usize) Color) usize {
  var counts: utils.EnumMap(Color, usize) = .init(0);

  for (0..height) |y|
    for (0..width) |x| {
      counts.at(getColor(context, x, y)).* += 1;
    };

  std.mem.sort(usize, &counts.values, {}, std.sort.desc(usize));
  return counts.values[0] * counts.values[1] * counts.values[2];
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput, allocator);
  defer input.deinit();

  const layers = [_]Layer {
    (try input.nextLayer()).?,
    (try input.nextLayer()).?
  };

  return
    .{
      .usize =
        countCrystals(
          layers[0].width,
          layers[0].height,
          layers,
          struct {
            pub fn mix(l: [2]Layer, x: usize, y: usize) Color {
              return .mix(l[0].get(x, y), l[1].get(x, y));
            }
          }.mix
        )
    };
}

const Part2Context = struct {
  layer: Layer,
  pattern: Pattern,
  crystals: *usize,
  colors: []const Color = undefined,

  pub fn forEachPermutation(ctx: @This(), colors: []const Color) !void {
    ctx.crystals.* = @max(
      ctx.crystals.*,
      countCrystals(
        ctx.layer.width,
        ctx.layer.height,
        @This() { .layer = ctx.layer, .pattern = ctx.pattern, .crystals = ctx.crystals, .colors = colors },
        mix
      )
    );
  }

  fn mix(ctx: @This(), x: usize, y: usize) Color {
    return .mix(
      ctx.layer.get(x, y),
      ctx.colors[ctx.pattern.get(x, y)]
    );
  }
};

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput, allocator);
  defer input.deinit();

  const layer = (try input.nextLayer()).?;
  const pattern = (try input.nextPattern()).?;

  var crystals: usize = 0;
  try utils.enumeratePermutations(
    Color,
    &Color.CMYK,
    Part2Context { .layer = layer, .pattern = pattern, .crystals = &crystals },
    Part2Context.forEachPermutation,
    allocator
  );

  return .{ .usize = crystals };
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = .init(rawInput, allocator);
  defer input.deinit();

  const layer = (try input.nextLayer()).?;

  var colors: usize = 0;
  for (layer.values) |color|
    switch (color) {
      .C, .M, .Y => colors += 1,
      else => {}
    };

  const target = colors / 3;

  return
    .{
      .usize =
        target *
          (target + @as(usize, if (colors % 3 >= 1) 1 else 0)) *
          (target + @as(usize, if (colors % 3 == 2) 1 else 0))
    };
}

pub const problems = EC.problemsForQuest(.{
  .event = .{ .year = 2026 },
  .quest = 19,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 144 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 180 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .usize = 8000 } } }
  }
});
