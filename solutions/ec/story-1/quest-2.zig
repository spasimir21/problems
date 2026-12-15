const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\ADD id=1 left=[160,E] right=[175,S]
  \\ADD id=2 left=[140,W] right=[224,D]
  \\ADD id=3 left=[122,U] right=[203,F]
  \\ADD id=4 left=[204,N] right=[114,G]
  \\ADD id=5 left=[136,V] right=[256,H]
  \\ADD id=6 left=[147,G] right=[192,O]
  \\ADD id=7 left=[232,I] right=[154,K]
  \\ADD id=8 left=[118,E] right=[125,Y]
  \\ADD id=9 left=[102,A] right=[210,D]
  \\ADD id=10 left=[183,Q] right=[254,E]
  \\ADD id=11 left=[146,E] right=[148,C]
  \\ADD id=12 left=[173,Y] right=[299,S]
  \\ADD id=13 left=[190,B] right=[277,B]
  \\ADD id=14 left=[124,T] right=[142,N]
  \\ADD id=15 left=[153,R] right=[133,M]
  \\ADD id=16 left=[252,D] right=[276,M]
  \\ADD id=17 left=[258,I] right=[245,P]
  \\ADD id=18 left=[117,O] right=[283,!]
  \\ADD id=19 left=[212,O] right=[127,R]
  \\ADD id=20 left=[278,A] right=[169,C]
  ,
  \\ADD id=1 left=[10,A] right=[30,H]
  \\ADD id=2 left=[15,D] right=[25,I]
  \\ADD id=3 left=[12,F] right=[31,J]
  \\ADD id=4 left=[5,B] right=[27,L]
  \\ADD id=5 left=[3,C] right=[28,M]
  \\SWAP 1
  \\SWAP 5
  \\ADD id=6 left=[20,G] right=[32,K]
  \\ADD id=7 left=[4,E] right=[21,N]
  ,
  \\ADD id=1 left=[10,A] right=[30,H]
  \\ADD id=2 left=[15,D] right=[25,I]
  \\ADD id=3 left=[12,F] right=[31,J]
  \\ADD id=4 left=[5,B] right=[27,L]
  \\ADD id=5 left=[3,C] right=[28,M]
  \\SWAP 1
  \\SWAP 5
  \\ADD id=6 left=[20,G] right=[32,K]
  \\ADD id=7 left=[4,E] right=[21,N]
  \\SWAP 2
  \\SWAP 5
};

const Operation = union (enum) {
  pub const Add = struct {
    id: usize,
    leftRank: usize,
    leftData: u8,
    rightRank: usize,
    rightData: u8,

    pub fn parse(source: []const u8) !Add {
      var numberIt: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(source);
      var commaIt = std.mem.splitScalar(u8, source, ',');
      _ = commaIt.first();

      return .{
        .id = try std.fmt.parseUnsigned(usize, numberIt.next().?, 10),
        .leftRank = try std.fmt.parseUnsigned(usize, numberIt.next().?, 10),
        .leftData = commaIt.next().?[0],
        .rightRank = try std.fmt.parseUnsigned(usize, numberIt.next().?, 10),
        .rightData = commaIt.next().?[0]
      };
    }

    pub fn execute(self: Add, left: *Tree, right: *Tree, allocator: std.mem.Allocator) !void {
      _ = try addNode(self.id, self.leftRank, self.leftData, left, allocator);
      _ = try addNode(self.id, self.rightRank, self.rightData, right, allocator);
    }
  };

  pub const Swap = struct {
    pub const Behaviour = enum { Shallow, Deep };

    id: usize,

    pub fn parse(source: []const u8) !Swap {
      var numberIt: utils.SequenceIterator(u8, utils.isBase10Digit) = .init(source);
      return .{ .id = try std.fmt.parseUnsigned(usize, numberIt.next().?, 10) };
    }

    pub fn execute(self: Swap, left: *Tree, right: *Tree, behaviour: Behaviour) !void {
      switch (behaviour) {
        .Deep => {
          std.mem.swap(Node, &left.items[self.id - 1], &right.items[self.id - 1]);
        },
        .Shallow => {
          std.mem.swap(usize, &left.items[self.id - 1].rank, &right.items[self.id - 1].rank);
          std.mem.swap(u8, &left.items[self.id - 1].data, &right.items[self.id - 1].data);
        }
      }
    }
  };

  add: Add,
  swap: Swap,

  pub fn parse(source: []const u8) !Operation {
    if (std.mem.startsWith(u8, source, "ADD ")) return .{ .add = try .parse(source) };
    if (std.mem.startsWith(u8, source, "SWAP ")) return .{ .swap = try .parse(source) };
    unreachable;
  }

  pub fn execute(self: Operation, left: *Tree, right: *Tree, swapBehaviour: Swap.Behaviour, allocator: std.mem.Allocator) !void {
    switch (self) {
      .add => |add| try add.execute(left, right, allocator),
      .swap => |swap| try swap.execute(left, right, swapBehaviour)
    }
  }
};

fn parseOperations(input: []const u8, allocator: std.mem.Allocator) ![]const Operation {
  var lines = std.mem.tokenizeAny(u8, input, "\r\n");

  const operations = try allocator.alloc(Operation, utils.countRemainingOfIterator(lines));
  errdefer allocator.free(operations);

  for (operations) |*operation| operation.* = try .parse(lines.next().?); 

  return operations;
}

const Tree = std.ArrayList(Node);

const Node = struct {
  id: usize,
  rank: usize,
  data: u8,
  leftChildTree: ?*Tree = null,
  left: ?usize = null,
  rightChildTree: ?*Tree = null,
  right: ?usize = null,

  pub fn add(self: *Node, node: usize, tree: *Tree, rank: usize) void {
    if (rank < self.rank) {
      if (self.left) |child| self.leftChildTree.?.items[child].add(node, tree, rank)
      else {
        self.leftChildTree = tree;
        self.left = node;
      }
    } else {
      if (self.right) |child| self.rightChildTree.?.items[child].add(node, tree, rank)
      else {
        self.rightChildTree = tree;
        self.right = node;
      }
    }
  }

  pub fn readAtDepth(self: *const Node, targetDepth: usize, depth: usize, writer: *std.Io.Writer) !void {
    if (depth == targetDepth) {
      try writer.writeByte(self.data);
      return;
    }

    if (self.left) |left| try self.leftChildTree.?.items[left].readAtDepth(targetDepth, depth + 1, writer);
    if (self.right) |right| try self.rightChildTree.?.items[right].readAtDepth(targetDepth, depth + 1, writer);
  }
};

pub fn addNode(id: usize, rank: usize, data: u8, tree: *Tree, allocator: std.mem.Allocator) !usize {
  try tree.append(allocator, .{ .id = id, .rank = rank, .data = data });
  const node = tree.items.len - 1;

  if (tree.items.len > 1) tree.items[0].add(node, tree, rank);

  return node;
}

pub fn findWidestDepth(root: *const Node, allocator: std.mem.Allocator) !usize {
  var queue: utils.Queue(*const Node) = try .init(100, allocator);
  defer queue.deinit(allocator);

  try queue.push(root);

  var widestDepth: usize = 0;
  var widestWidth: usize = 1;

  var width: usize = 1;
  var depth: usize = 0;
  while (queue.size > 0) {
    for (0..width) |_| {
      const node = queue.pop().?;
      if (node.left) |left| try queue.push(&node.leftChildTree.?.items[left]);
      if (node.right) |right| try queue.push(&node.rightChildTree.?.items[right]);
    }

    width = queue.size;
    depth += 1;

    if (widestWidth < width) {
      widestWidth = width;
      widestDepth = depth;
    }
  }

  return widestDepth;
}

fn solveWithSwapBehaviour(comptime swapBehaviour: Operation.Swap.Behaviour) Problem.Func {
  return struct {
    pub fn solve(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
      const operations = try parseOperations(input, allocator);
      defer allocator.free(operations);

      var left: Tree = .empty;
      defer left.deinit(allocator);

      var right: Tree = .empty;
      defer right.deinit(allocator);

      for (operations) |operation| try operation.execute(&left, &right, swapBehaviour, allocator);

      var writer: std.Io.Writer.Allocating = .init(allocator);
      defer writer.deinit();

      const leftWidestDepth = try findWidestDepth(&left.items[0], allocator);
      try left.items[0].readAtDepth(leftWidestDepth, 0, &writer.writer);

      const rightWidestDepth = try findWidestDepth(&right.items[0], allocator);
      try right.items[0].readAtDepth(rightWidestDepth, 0, &writer.writer);
      
      return .{ .string = try allocator.dupe(u8, writer.written()) };
    }
  }.solve;
}

pub const Quest: EC.Quest = .{
  .quest = 2,
  .parts = &.{
    .{ .run = &solveWithSwapBehaviour(.Shallow), .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .string = "EVERYBODYCODES" } } },
    .{ .run = &solveWithSwapBehaviour(.Shallow), .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .string = "MGFLNK" } } },
    .{ .run = &solveWithSwapBehaviour(.Deep), .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .string = "DJCGL" } } }
  }
};
