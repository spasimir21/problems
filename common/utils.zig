const std = @import("std");

pub fn ascAlphabetical(_: void, a: []const u8, b: []const u8) bool {
  return std.mem.order(u8, a, b) == .lt;
}

pub fn countDifferences(comptime T: type, a: []const T, b: []const T) usize {
  std.debug.assert(a.len == b.len);

  var differences: usize = 0;
  for (0..a.len) |i| {
    if (a[i] != b[i]) differences += 1;
  }

  return differences;
}

pub fn absDiff(comptime T: type, a: T, b: T) T {
  return @max(a, b) - @min(a, b);
}

pub fn isBase10Digit(char: u8) bool {
  return char >= '0' and char <= '9';
}

pub fn SequenceIterator(comptime T: type, comptime predicate: fn (T) bool) type {
  return struct {
    sequence: []const T,
    index: usize = 0,

    pub fn init(sequence: []const T) @This() {
      return .{ .sequence = sequence };
    }

    pub fn next(self: *@This()) ?[]const T {
      while (self.index < self.sequence.len) : (self.index += 1)
        if (predicate(self.sequence[self.index])) break;

      const startIndex = self.index;

      while (self.index < self.sequence.len) : (self.index += 1)
        if (!predicate(self.sequence[self.index])) break;

      return if (self.index > startIndex) self.sequence[startIndex..self.index] else null;
    }

    pub fn countRemaining(self: *@This()) usize {
      const index = self.index;
      defer self.index = index;

      var count: usize = 0;
      while (self.next()) |_| count += 1;
      return count;
    }

    pub fn reset(self: *@This()) void {
      self.index = 0;
    }
  };
}

pub fn Matrix(comptime T: type) type {
  return struct {
    width: usize,
    height: usize,
    values: []T,

    pub fn init(width: usize, height: usize, value: T, allocator: std.mem.Allocator) !@This() {
      const self: @This() = .{
        .width = width,
        .height = height,
        .values = try allocator.alloc(T, width * height)
      };

      @memset(self.values, value);

      return self;
    }

    pub inline fn get(self: @This(), x: usize, y: usize) T {
      return self.values[y * self.width + x];
    }

    pub inline fn set(self: @This(), x: usize, y: usize, value: T) void {
      self.values[y * self.width + x] = value;
    }

    pub inline fn at(self: @This(), x: usize, y: usize) *T {
      return &self.values[y * self.width + x];
    }

    pub fn clone(self: @This(), allocator: std.mem.Allocator) !@This() {
      return .{
        .width = self.width,
        .height = self.height,
        .values = try allocator.dupe(T, self.values)
      };
    }

    pub fn deinit(self: @This(), allocator: std.mem.Allocator) void {
      allocator.free(self.values);
    }
  };
}

fn enumeratePairsInternal(
  comptime T: type,
  remaining: []T,
  depth: u8,
  pairs: [][2]T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const [2]T) anyerror!void
) !void {
  if (remaining.len == 2) {
    pairs[depth] = remaining[0..2].*;
    try func(context, pairs);
    return;
  }

  for (1..remaining.len) |i| {
    pairs[depth] = .{ remaining[0], remaining[i] };

    @memmove(remaining[0..remaining.len - 1], remaining[1..]);
    @memmove(remaining[i - 1..remaining.len - 1], remaining[i..]);
    try enumeratePairsInternal(T, remaining[0..remaining.len - 2], depth + 1, pairs, context, func);
    @memmove(remaining[i..], remaining[i - 1..remaining.len - 1]);
    @memmove(remaining[1..], remaining[0..remaining.len - 1]);

    remaining[0], remaining[i] = pairs[depth];
  }
}

pub fn enumeratePairs(
  comptime T: type,
  elements: []const T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const [2]T) anyerror!void,
  allocator: std.mem.Allocator
) !void {
  std.debug.assert(elements.len % 2 == 0);
  if (elements.len == 0) return;

  const pairs = try allocator.alloc([2]T, elements.len / 2);
  defer allocator.free(pairs);

  const remaining = try allocator.dupe(T, elements);
  defer allocator.free(remaining);

  try enumeratePairsInternal(T, remaining, 0, pairs, context, func);
}

fn enumeratePermutationsInternal(
  comptime T: type,
  elements: []const T,
  depth: u8,
  permutation: []T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const T) anyerror!void
) !void {
  if (depth == elements.len) {
    try func(context, permutation);
    return;
  }

  for (elements) |element| {
    if (std.mem.findScalar(T, permutation[0..depth], element) != null) continue;
    permutation[depth] = element;
    try enumeratePermutationsInternal(T, elements, depth + 1, permutation, context, func);
  }
}

pub fn enumeratePermutations(
  comptime T: type,
  elements: []const T,
  context: anytype,
  comptime func: fn (@TypeOf(context), []const T) anyerror!void,
  allocator: std.mem.Allocator
) !void {
  const permutation = try allocator.alloc(T, elements.len);
  defer allocator.free(permutation);

  try enumeratePermutationsInternal(T, elements, 0, permutation, context, func);
}

pub fn OrderedPair(comptime T: type) type {
  return struct {
    first: T,
    second: T,

    pub fn make(a: T, b: T) @This() {
      return .{ .first = @min(a, b), .second = @max(a, b) };
    }

    pub fn has(self: @This(), value: T) bool {
      return self.first == value or self.second == value;
    }

    pub fn other(self: @This(), value: T) T {
      return if (self.first == value) self.second else self.first;
    }
  };
}

pub const DisjointUnionSet = struct {
  n: usize,
  roots: []usize,
  sizes: []usize,
  allocator: std.mem.Allocator,

  pub fn init(n: usize, allocator: std.mem.Allocator) !DisjointUnionSet {
    const roots = try allocator.alloc(usize, n);
    for (0..n) |i| roots[i] = i;

    const sizes = try allocator.alloc(usize, n);
    @memset(sizes, 1);

    return .{
      .n = n,
      .roots = roots,
      .sizes = sizes,
      .allocator = allocator
    };
  }

  pub fn reset(self: DisjointUnionSet) void {
    for (0..self.n) |i| self.roots[i] = i;
    @memset(self.sizes, 1);
  }

  pub fn deinit(self: DisjointUnionSet) void {
    self.allocator.free(self.roots);
    self.allocator.free(self.sizes);
  }

  pub fn rootOf(self: DisjointUnionSet, i: usize) usize {
    std.debug.assert(i < self.n);

    var root = i;
    while (self.roots[root] != root) root = self.roots[root];
    
    var current = i;
    while (current != root) {
      const next = self.roots[current];
      self.roots[current] = root;
      current = next;
    }

    return root;
  }

  pub fn areJoined(self: DisjointUnionSet, i: usize, j: usize) bool {
    return self.rootOf(i) == self.rootOf(j);
  }

  pub fn join(self: DisjointUnionSet, i: usize, j: usize) bool {
    var rootI = self.rootOf(i);
    var rootJ = self.rootOf(j);
    if (rootI == rootJ) return false;

    if (self.sizes[rootI] < self.sizes[rootJ]) std.mem.swap(usize, &rootI, &rootJ);

    self.roots[rootJ] = rootI;
    self.sizes[rootI] += self.sizes[rootJ];
    self.sizes[rootJ] = 0;

    return true;
  }
};

pub fn asSigned(n: anytype) @Int(.signed, @typeInfo(@TypeOf(n)).int.bits) {
  return @intCast(n);
}

pub fn asUnsigned(n: anytype) @Int(.unsigned, @typeInfo(@TypeOf(n)).int.bits) {
  return @intCast(n);
}

pub fn asF64(n: anytype) f64 {
  return @floatFromInt(n);
}

pub fn RLE(comptime T: type) type {
  return struct {
    pub const Group = struct { value: T, count: usize };

    groups: std.ArrayList(Group) = .empty,
    count: usize = 0,

    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) @This() {
      return .{ .allocator = allocator };
    }

    pub fn append(self: *@This(), value: T, count: usize) !void {
      const lastGroup = if (self.count > 0) &self.groups.items[self.groups.items.len - 1] else null;
      if (lastGroup == null or lastGroup.?.value != value) try self.groups.append(self.allocator, .{ .value = value, .count = count })
      else lastGroup.?.count += count;
      self.count += count;
    }

    pub fn appendGroup(self: *@This(), group: Group) !void {
      try self.append(group.value, group.count);
    }

    pub fn appendSlice(self: *@This(), values: []const T) !void {
      var count: usize = 0;
      for (0..values.len) |i| {
        count += 1;
        if (i < values.len - 1 and values[i] == values[i + 1]) continue;
        
        try self.append(values[i], count);
        count = 0;
      }
    }

    pub fn clearRetainingCapacity(self: *@This()) void {
      self.groups.clearRetainingCapacity();
      self.count = 0;
    }

    pub fn deinit(self: *@This()) void {
      self.groups.deinit(self.allocator);
    }
  };
}

pub fn valuesOfEnum(comptime T: type) [@typeInfo(T).@"enum".fields.len]T {
  var values: [@typeInfo(T).@"enum".fields.len]T = undefined;
  for (0..values.len) |i| values[i] = @enumFromInt(i);
  return values;
}

pub fn EnumMap(comptime E: type, comptime T: type) type {
  const fields = @typeInfo(E).@"enum".fields;

  return struct {
    len: usize = fields.len,
    values: [fields.len]T,

    pub fn indexOf(value: E) usize {
      inline for (fields, 0..) |field, i|
        if (field.value == @intFromEnum(value))
          return i;

      unreachable;
    }

    pub fn init(value: T) @This() {
      return .{ .values = @splat(value) };
    }

    pub fn get(self: *const @This(), key: E) T {
      return self.values[indexOf(key)];
    }

    pub fn set(self: *@This(), key: E, value: T) void {
      self.values[indexOf(key)] = value;
    }

    pub fn at(self: *@This(), key: E) *T {
      return &self.values[indexOf(key)];
    }
  };
}

pub fn dijkstra(comptime T: type, initialState: T.State, context: T.Context, allocator: std.mem.Allocator) !usize {
  const Entry = struct {
    state: T.State,
    distance: usize,

    pub fn compare(_: void, a: @This(), b: @This()) std.math.Order {
      return std.math.order(a.distance, b.distance);
    }
  };

  const DijkstraContext = struct {
    distances: *std.AutoHashMap(T.State, usize),
    queue: *std.PriorityQueue(Entry, void, Entry.compare),
    allocator: std.mem.Allocator,

    pub fn enqueue(self: @This(), state: T.State, distance: usize) !void {
      const entry = try self.distances.getOrPutValue(state, std.math.maxInt(usize));
      if (entry.value_ptr.* <= distance) return;

      entry.value_ptr.* = distance;
      try self.queue.push(self.allocator, .{ .state = state, .distance = distance });
    }
  };

  var distances: std.AutoHashMap(T.State, usize) = .init(allocator);
  defer distances.deinit();

  var queue: std.PriorityQueue(Entry, void, Entry.compare) = .empty;
  defer queue.deinit(allocator);

  const dijkstraContext: DijkstraContext = .{ .distances = &distances, .queue = &queue, .allocator = allocator };

  try queue.push(allocator, .{ .state = initialState, .distance = 0 });
  try distances.put(initialState, 0);

  while (queue.pop()) |current| {
    if (current.distance > distances.get(current.state).?) continue;
    if (T.isEndState(context, current.state)) return current.distance;
    try T.enqueueConnectedStates(context, current.state, current.distance, dijkstraContext);
  }

  return error.NoPathFound;
}

pub fn splitLines(source: []const u8) std.mem.SplitIterator(u8, .sequence) {
  const lineBreak = if (std.mem.findScalar(u8, source, '\r') != null) "\r\n" else "\n";
  return std.mem.splitSequence(u8, source, lineBreak);
}
