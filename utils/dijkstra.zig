const std = @import("std");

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
