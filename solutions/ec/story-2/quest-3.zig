const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\1: faces=[1,2,3,4,5,6] seed=7
  \\2: faces=[-1,1,-1,1,-1] seed=13
  \\3: faces=[9,8,7,8,9] seed=17
  ,
  \\1: faces=[1,2,3,4,5,6,7,8,9] seed=13
  \\2: faces=[1,2,3,4,5,6,7,8,9] seed=29
  \\3: faces=[1,2,3,4,5,6,7,8,9] seed=37
  \\4: faces=[1,2,3,4,5,6,7,8,9] seed=43
  \\
  \\51257284
  ,
  \\1: faces=[1,2,3,4,5,6,7,8,9] seed=339211
  \\2: faces=[1,2,3,4,5,6,7,8,9] seed=339517
  \\3: faces=[1,2,3,4,5,6,7,8,9] seed=339769
  \\4: faces=[1,2,3,4,5,6,7,8,9] seed=339049
  \\5: faces=[1,2,3,4,5,6,7,8,9] seed=338959
  \\6: faces=[1,2,3,4,5,6,7,8,9] seed=340111
  \\7: faces=[1,2,3,4,5,6,7,8,9] seed=339679
  \\8: faces=[1,2,3,4,5,6,7,8,9] seed=339121
  \\9: faces=[1,2,3,4,5,6,7,8,9] seed=338851
  \\
  \\94129478611916584144567479397512595367821487689499329543245932151
  \\45326719759656232865938673559697851227323497148536117267854241288
  \\44425936468288462848395149959678842215853561564389485413422813386
  \\64558359733811767982282485122488769592428259771817485135798694145
  \\17145764554656647599363636643624443394141749674594439266267914738
  \\89687344812176758317288229174788352467288242171125512646356965953
  \\72436836424726621961424876248346712363842529736689287535527512173
  \\18295771348356417112646514812963612341591986162693455745689374361
  \\56445661964557624561727322332461348422854112571195242864151143533
  \\77537797151985578367895335725777225518396231453691496787716283477
  \\37666899356978497489345173784484282858559847597424967325966961183
  \\26423131974661694562195955939964966722352323745667498767153191712
  \\99821139398463125478734415536932821142852955688669975837535594682
  \\17768265895455681847771319336534851247125295119363323122744953158
  \\25655579913247189643736314385964221584784477663153155222414634387
  \\62881693835262899543396571369125158422922821541597516885389448546
  \\71751114798332662666694134456689735288947441583123159231519473489
  \\94932859392146885633942828174712588132581248183339538341386944937
  \\53828883514868969493559487848248847169557825166338328352792866332
  \\54329673374115668178556175692459528276819221245996289611868492731
  \\97799599164121988455613343238811122469229423272696867686953891233
  \\56249752581283778997317243845187615584225693829653495119532543712
  \\39171354221177772498317826968247939792845866251456175433557619425
  \\56425749216121421458547849142439211299266255482219915528173596421
  \\48679971256541851497913572722857258171788611888347747362797259539
  \\32676924489943265499379145361515824954991343541956993467914114579
  \\45733396847369746189956225365375253819969643711633873473662833395
  \\42291594527499443926636288241672629499242134451937866578992236427
  \\47615394883193571183931424851238451485822477158595936634849167455
  \\16742896921499963113544858716552428241241973653655714294517865841
  \\57496921774277833341488566199458567884285639693339942468585269698
  \\22734249697451127789698862596688824444191118289959746248348491792
  \\28575193613471799766369217455617858422158428235521423695479745656
  \\74234343226976999161289522983885254212712515669681365845434541257
  \\43457237419516813368452247532764649744546181229533942414983335895
};

const Die = struct {
  id: usize,
  faces: []const isize,
  seed: usize
};

const Input = struct {
  dice: []const Die,
  grid: utils.Matrix(u8),
  arena: std.heap.ArenaAllocator,

  pub fn init(source: []const u8, allocator: std.mem.Allocator) !Input {
    var arena: std.heap.ArenaAllocator = .init(allocator);
    errdefer arena.deinit();

    var dice: std.ArrayList(Die) = .empty;
    defer dice.deinit(allocator);

    var lines = utils.splitLines(source);
    while (lines.next()) |line| {
      if (line.len == 0) break;

      var it: utils.SequenceIterator(u8, utils.isBase10DigitOrMinus) = .init(line);
      
      const id = try std.fmt.parseUnsigned(usize, it.next().?, 10);

      const faces = try arena.allocator().alloc(isize, it.countRemaining() - 1);
      for (0..faces.len) |i| faces[i] = try std.fmt.parseInt(isize, it.next().?, 10);

      const seed = try std.fmt.parseUnsigned(usize, it.next().?, 10);

      try dice.append(allocator, .{ .id = id, .faces = faces, .seed = seed });
    }

    const grid: utils.Matrix(u8) = try .init(if (lines.peek()) |line| line.len else 0, utils.countRemainingOfIterator(lines), 0, arena.allocator());
    for (0..grid.height) |y| {
      const line = lines.next().?;
      for (0..grid.width) |x| grid.set(x, y, line[x] - '0');
    }

    return .{
      .dice = try arena.allocator().dupe(Die, dice.items),
      .grid = grid,
      .arena = arena
    };
  }

  pub fn deinit(self: *Input) void {
    self.arena.deinit();
  }
};

const DieState = struct {
  currentFaceIndex: usize = 0,
  pulse: usize
};

fn rollDie(die: Die, state: *DieState, rollNumber: usize) isize {
  const spin = rollNumber * state.pulse;
  state.currentFaceIndex = (state.currentFaceIndex + spin) % die.faces.len;
  state.pulse = ((state.pulse + spin) % die.seed) + 1 + rollNumber + die.seed;
  return die.faces[state.currentFaceIndex];
}

fn part1(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const states = try allocator.alloc(DieState, input.dice.len);
  defer allocator.free(states);

  for (input.dice, 0..) |die, i| states[i] = .{ .pulse = die.seed };

  var result: isize = 0;
  var rolls: usize = 0;
  while (result < 10000) : (rolls += 1)
    for (input.dice, 0..) |die, i| {
      result += rollDie(die, &states[i], rolls + 1);
    };
  
  return .{ .usize = rolls };
}

const RaceEntry = struct {
  diceId: usize,
  rolls: usize,

  pub fn lessThan(_: void, a: RaceEntry, b: RaceEntry) bool {
    return a.rolls < b.rolls;
  }
};

fn simulateRace(die: Die, track: []const u8) usize {
  var state: DieState = .{ .pulse = die.seed };
  var position: usize = 0;
  var rolls: usize = 0;

  while (position < track.len) : (rolls += 1) {
    if (rollDie(die, &state, rolls + 1) != track[position]) continue;
    position += 1;
  }

  return rolls;
}

fn part2(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const entries = try allocator.alloc(RaceEntry, input.dice.len);
  defer allocator.free(entries);

  for (0..entries.len) |i|
    entries[i] = .{
      .diceId = input.dice[i].id,
      .rolls = simulateRace(input.dice[i], input.grid.row(0))
    };

  std.mem.sort(RaceEntry, entries, {}, RaceEntry.lessThan);

  var writer: std.Io.Writer.Allocating = .init(allocator);
  defer writer.deinit();

  for (entries, 0..) |entry, i| {
    try writer.writer.printInt(entry.diceId, 10, .lower, .{});
    if (i < entries.len - 1) try writer.writer.writeByte(',');
  }
  
  return .{ .string = try allocator.dupe(u8, writer.written()) };
}

const Point = struct {
  x: usize,
  y: usize,

  pub fn eql(self: Point, other: Point) bool {
    return self.x == other.x and self.y == other.y;
  }
};

fn tryPlaceHead(
  head: Point,
  result: isize,
  heads: *std.ArrayList(Point),
  headsSet: *std.AutoHashMap(Point, void),
  grid: utils.Matrix(u8),
  visited: utils.Matrix(bool),
  allocator: std.mem.Allocator
) !void {
  if (grid.get(head.x, head.y) != result or headsSet.contains(head)) return;
  try heads.append(allocator, head);
  visited.set(head.x, head.y, true);
  try headsSet.put(head, {});
}

fn simulatePaths(die: Die, grid: utils.Matrix(u8), visited: utils.Matrix(bool), allocator: std.mem.Allocator) !void {
  var state: DieState = .{ .pulse = die.seed };
  var rolls: usize = 0;

  var result = rollDie(die, &state, rolls + 1);
  rolls += 1;

  var heads: std.ArrayList(Point) = .empty;
  defer heads.deinit(allocator);

  var nextHeads: std.ArrayList(Point) = .empty;
  defer nextHeads.deinit(allocator);

  var headsSet: std.AutoHashMap(Point, void) = .init(allocator);
  defer headsSet.deinit();

  for (0..grid.height) |y|
    for (0..grid.width) |x| {
      if (grid.get(x, y) != result) continue;
      visited.set(x, y, true);
      try heads.append(allocator, .{ .x = x, .y = y });
    };

  while (heads.items.len > 0) {
    result = rollDie(die, &state, rolls + 1);
    rolls += 1;

    for (heads.items) |head| {
      try tryPlaceHead(head, result, &nextHeads, &headsSet, grid, visited, allocator);
      if (head.x > 0) try tryPlaceHead(.{ .x = head.x - 1, .y = head.y }, result, &nextHeads, &headsSet, grid, visited, allocator);
      if (head.y > 0) try tryPlaceHead(.{ .x = head.x, .y = head.y - 1 }, result, &nextHeads, &headsSet, grid, visited, allocator);
      if (head.x < grid.width - 1) try tryPlaceHead(.{ .x = head.x + 1, .y = head.y }, result, &nextHeads, &headsSet, grid, visited, allocator);
      if (head.y < grid.height - 1) try tryPlaceHead(.{ .x = head.x, .y = head.y + 1 }, result, &nextHeads, &headsSet, grid, visited, allocator);
    }

    std.mem.swap(std.ArrayList(Point), &heads, &nextHeads);
    nextHeads.clearRetainingCapacity();
    headsSet.clearRetainingCapacity();
  }
}

fn part3(rawInput: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  var input: Input = try .init(rawInput, allocator);
  defer input.deinit();

  const visited: utils.Matrix(bool) = try .init(input.grid.width, input.grid.height, false, allocator);
  defer visited.deinit(allocator);

  for (input.dice) |die| try simulatePaths(die, input.grid, visited, allocator);
  
  return .{ .usize = std.mem.countScalar(bool, visited.values, true) };
}

pub const Quest: EC.Quest = .{
  .quest = 3,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 844 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .string = "1,3,4,2" } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .usize = 1125 } } }
  }
};
