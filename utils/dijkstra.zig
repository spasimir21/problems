const std = @import("std");

pub fn dijkstra(comptime T: type, initialState: T.State, context: T.Context, allocator: std.mem.Allocator) !usize {
  const Entry = struct {
    state: T.State,
    distance: usize,
    heuristic: usize,

    pub fn compare(_: void, a: @This(), b: @This()) std.math.Order {
      const order = std.math.order(a.distance + a.heuristic, b.distance + b.heuristic);
      return if (order != .eq) order else std.math.order(a.heuristic, b.heuristic);
    }
  };

  const DijkstraContext = struct {
    distances: *std.AutoHashMap(T.State, usize),
    queue: *std.PriorityQueue(Entry, void, Entry.compare),
    context: T.Context,
    allocator: std.mem.Allocator,

    pub fn enqueue(self: @This(), state: T.State, distance: usize) !void {
      const entry = try self.distances.getOrPutValue(state, std.math.maxInt(usize));
      if (entry.value_ptr.* <= distance) return;

      entry.value_ptr.* = distance;
      try self.queue.push(
        self.allocator,
        .{
          .state = state, 
          .distance = distance,
          .heuristic = if (@hasDecl(T, "getHeuristicOfState")) T.getHeuristicOfState(self.context, state) else 0
        }
      );
    }
  };

  var distances: std.AutoHashMap(T.State, usize) = .init(allocator);
  defer distances.deinit();

  var queue: std.PriorityQueue(Entry, void, Entry.compare) = .empty;
  defer queue.deinit(allocator);

  const dijkstraContext: DijkstraContext = .{ .distances = &distances, .queue = &queue, .context = context, .allocator = allocator };

  try queue.push(
    allocator,
    .{
      .state = initialState,
      .distance = 0,
      .heuristic = if (@hasDecl(T, "getHeuristicOfState")) T.getHeuristicOfState(context, initialState) else 0
    }
  );
  try distances.put(initialState, 0);

  while (queue.pop()) |current| {
    if (current.distance > distances.get(current.state).?) continue;
    if (T.isEndState(context, current.state)) return current.distance;
    try T.enqueueConnectedStates(context, current.state, current.distance, dijkstraContext);
  }

  return error.NoPathFound;
}
