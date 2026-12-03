const Problem = @import("problems").Problem;
const utils = @import("utils");
const std = @import("std");
const EC = @import("providers").ec;

const TEST_INPUTS = .{
  \\2456:rrrrrr ggGgGG bbbbBB
  \\7689:rrRrrr ggGggg bbbBBB
  \\3145:rrRrRr gggGgg bbbbBB
  \\6710:rrrRRr ggGGGg bbBBbB
  ,
  \\2456:rrrrrr ggGgGG bbbbBB sSsSsS
  \\7689:rrRrrr ggGggg bbbBBB ssSSss
  \\3145:rrRrRr gggGgg bbbbBB sSsSsS
  \\6710:rrrRRr ggGGGg bbBBbB ssSSss
  ,
  \\15437:rRrrRR gGGGGG BBBBBB sSSSSS
  \\94682:RrRrrR gGGggG bBBBBB ssSSSs
  \\56513:RRRrrr ggGGgG bbbBbb ssSsSS
  \\76346:rRRrrR GGgggg bbbBBB ssssSs
  \\87569:rrRRrR gGGGGg BbbbbB SssSss
  \\44191:rrrrrr gGgGGG bBBbbB sSssSS
  \\49176:rRRrRr GggggG BbBbbb sSSssS
  \\85071:RRrrrr GgGGgg BBbbbb SSsSss
  \\44303:rRRrrR gGggGg bBbBBB SsSSSs
  \\94978:rrRrRR ggGggG BBbBBb SSSSSS
  \\26325:rrRRrr gGGGgg BBbBbb SssssS
  \\43463:rrrrRR gGgGgg bBBbBB sSssSs
  \\15059:RRrrrR GGgggG bbBBbb sSSsSS
  \\85004:RRRrrR GgGgGG bbbBBB sSssss
  \\56121:RRrRrr gGgGgg BbbbBB sSsSSs
  \\80219:rRRrRR GGGggg BBbbbb SssSSs
};

const Scale = struct {
  id: usize,
  colors: []const u8
};

const Input = struct {
  lineIt: std.mem.TokenIterator(u8, .any),

  pub fn init(source: []const u8) Input {
    return .{ .lineIt = std.mem.tokenizeAny(u8, source, "\r\n") };
  }

  pub fn next(self: *Input) !?Scale {
    const line = self.lineIt.next() orelse return null;
    const colonIndex = std.mem.indexOfScalar(u8, line, ':') orelse return error.InvalidInput;

    return .{
      .id = try std.fmt.parseUnsigned(usize, line[0..colonIndex], 10),
      .colors = line[colonIndex + 1..]
    };
  }
};

fn sequenceToNumber(sequence: []const u8) usize {
  var n: usize = 0;
  for (sequence) |c| n = (n << 1) | @as(usize, if (std.ascii.isUpper(c)) 1 else 0);
  return n;
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var input: Input = .init(rawInput);
  
  var result: usize = 0;
  while (try input.next()) |scale| {
    var colors = std.mem.splitScalar(u8, scale.colors, ' ');
    const r = sequenceToNumber(colors.next().?);
    const g = sequenceToNumber(colors.next().?);
    const b = sequenceToNumber(colors.next().?);

    if (g > r and g > b) result += scale.id;
  }

  return .{ .usize = result };
}

const ProcessedScale = struct {
  id: usize,
  shine: usize,
  color: usize
};

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var input: Input = .init(rawInput);
  
  var bestScale: ?ProcessedScale = null;
  while (try input.next()) |scale| {
    var colors = std.mem.splitScalar(u8, scale.colors, ' ');
    const r = sequenceToNumber(colors.next().?);
    const g = sequenceToNumber(colors.next().?);
    const b = sequenceToNumber(colors.next().?);
    const s = sequenceToNumber(colors.next().?);

    if (
      bestScale == null or
      bestScale.?.shine < s or
      (
        bestScale.?.shine == s and
        bestScale.?.color > r + g + b
      )
    )
      bestScale = .{
        .id = scale.id,
        .shine = s,
        .color = r + g + b
      };
  }

  return .{ .usize = bestScale.?.id };
}

const Group = struct {
  n: usize = 0,
  ids: usize = 0,

  pub fn add(self: *Group, id: usize) void {
    self.n += 1;
    self.ids += id;
  }
};

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  _ = allocator;

  var input: Input = .init(rawInput);
  
  var rm: Group = .{};
  var rs: Group = .{};
  var gm: Group = .{};
  var gs: Group = .{};
  var bm: Group = .{};
  var bs: Group = .{};
  while (try input.next()) |scale| {
    var colors = std.mem.splitScalar(u8, scale.colors, ' ');
    const r = sequenceToNumber(colors.next().?);
    const g = sequenceToNumber(colors.next().?);
    const b = sequenceToNumber(colors.next().?);
    const s = sequenceToNumber(colors.next().?);

    if (r > g and r > b) {
      if (s <= 30) rm.add(scale.id)
      else if (s >= 33) rs.add(scale.id);
    } else if (g > r and g > b) {
      if (s <= 30) gm.add(scale.id)
      else if (s >= 33) gs.add(scale.id);
    } else if (b > g and b > r) {
      if (s <= 30) bm.add(scale.id)
      else if (s >= 33) bs.add(scale.id);
    }
  }

  const largestN = @max(rm.n, rs.n, gm.n, gs.n, bm.n, bs.n);
  var ids: usize = 0;
  for ([_]Group { rm, rs, gm, gs, bm, bs }) |g| {
    if (g.n == largestN) ids = g.ids;
  }

  return .{ .usize = ids };
}

pub const Quest: EC.Quest = .{
  .quest = 1,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 9166 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 2456 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .usize = 292320 } } }
  }
};
