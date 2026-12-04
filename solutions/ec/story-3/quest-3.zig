const Problem = @import("problems").Problem;
const EC = @import("providers").ec;
const utils = @import("utils");
const std = @import("std");

const TEST_INPUTS = .{
  \\id=1, plug=BLUE HEXAGON, leftSocket=GREEN CIRCLE, rightSocket=BLUE PENTAGON, data=?
  \\id=2, plug=GREEN CIRCLE, leftSocket=BLUE HEXAGON, rightSocket=BLUE CIRCLE, data=?
  \\id=3, plug=BLUE PENTAGON, leftSocket=BLUE CIRCLE, rightSocket=BLUE CIRCLE, data=?
  \\id=4, plug=BLUE CIRCLE, leftSocket=RED HEXAGON, rightSocket=BLUE HEXAGON, data=?
  \\id=5, plug=RED HEXAGON, leftSocket=GREEN CIRCLE, rightSocket=RED HEXAGON, data=?
  ,
  \\id=1, plug=RED TRIANGLE, leftSocket=RED TRIANGLE, rightSocket=RED TRIANGLE, data=?
  \\id=2, plug=GREEN TRIANGLE, leftSocket=BLUE CIRCLE, rightSocket=GREEN CIRCLE, data=?
  \\id=3, plug=BLUE PENTAGON, leftSocket=BLUE CIRCLE, rightSocket=GREEN CIRCLE, data=?
  \\id=4, plug=RED TRIANGLE, leftSocket=BLUE PENTAGON, rightSocket=GREEN PENTAGON, data=?
  \\id=5, plug=RED PENTAGON, leftSocket=GREEN CIRCLE, rightSocket=GREEN CIRCLE, data=?
  ,
  \\id=1, plug=RED TRIANGLE, leftSocket=BLUE TRIANGLE, rightSocket=GREEN TRIANGLE, data=?
  \\id=2, plug=GREEN TRIANGLE, leftSocket=BLUE CIRCLE, rightSocket=GREEN CIRCLE, data=?
  \\id=3, plug=BLUE PENTAGON, leftSocket=BLUE CIRCLE, rightSocket=GREEN CIRCLE, data=?
  \\id=4, plug=RED TRIANGLE, leftSocket=BLUE PENTAGON, rightSocket=GREEN PENTAGON, data=?
  \\id=5, plug=BLUE TRIANGLE, leftSocket=GREEN CIRCLE, rightSocket=RED CIRCLE, data=?
  \\id=6, plug=BLUE TRIANGLE, leftSocket=GREEN CIRCLE, rightSocket=RED CIRCLE, data=?
};

const Connector = struct {
  pub const Color = enum { RED, GREEN, BLUE, WHITE, CYAN, YELLOW, MAGENTA, BLACK };
  pub const Shape = enum { CIRCLE, HEXAGON, PENTAGON, TRIANGLE, SQUARE, STAR, DIAMOND, OCTAGON };

  color: Color,
  shape: Shape,

  pub fn parse(source: []const u8) Connector {
    var it = std.mem.splitScalar(u8, source, ' ');
    return .{
      .color = std.meta.stringToEnum(Color, it.first()).?,
      .shape = std.meta.stringToEnum(Shape, it.rest()) orelse @panic(it.buffer)
    };
  }
};

const Connection = struct {
  pub const Type = enum {
    Weak,
    Strong,

    pub fn between(a: Connector, b: Connector) ?Type {
      return
        if (a.shape == b.shape and a.color == b.color) .Strong
        else if (a.shape == b.shape or a.color == b.color) .Weak
        else null;
    }
  };

  element: *Element,
  type: Type
};

const Element = struct {
  id: usize,
  plug: Connector,
  leftSocket: Connector,
  rightSocket: Connector,
  data: []const u8,

  leftConnection: ?Connection = null,
  rightConnection: ?Connection = null,

  pub fn parse(source: []const u8) Element {
    var it = std.mem.tokenizeAny(u8, source, ",=");

    _ = it.next();
    const idSource = it.next().?;

    _ = it.next();
    const plugSource = it.next().?;

    _ = it.next();
    const leftSocketSource = it.next().?;

    _ = it.next();
    const rightSocketSource = it.next().?;

    _ = it.next();
    const data = it.next().?;

    return .{
      .id = std.fmt.parseUnsigned(usize, idSource, 10) catch unreachable,
      .plug = .parse(plugSource),
      .leftSocket = .parse(leftSocketSource),
      .rightSocket = .parse(rightSocketSource),
      .data = data
    };
  }
};

const Tree = struct {
  root: *Element,

  pub const AttachPredicate = fn (connectionType: Connection.Type, prevConnectionType: ?Connection.Type) bool;

  fn attemptConnection(element: *Element, socket: Connector, connection: *?Connection, comptime predicate: AttachPredicate) ?*Element {
    const connectionType = Connection.Type.between(element.plug, socket);
    if (connectionType == null or !predicate(connectionType.?, if (connection.*) |conn| conn.type else null))
      return
        if (connection.*) |conn| attachToElement(element, conn.element, predicate)
        else element;

    defer connection.* = .{ .element = element, .type = connectionType.? };
    return if (connection.*) |conn| conn.element else null;
  }

  fn attachToElement(firstToAttach: *Element, element: *Element, comptime predicate: AttachPredicate) ?*Element {
    var toAttach = firstToAttach;
    toAttach = attemptConnection(toAttach, element.leftSocket, &element.leftConnection, predicate) orelse return null;
    toAttach = attemptConnection(toAttach, element.rightSocket, &element.rightConnection, predicate) orelse return null;
    return toAttach;
  }

  pub fn attach(self: Tree, element: *Element, comptime predicate: AttachPredicate) !void {
    var toAttach: ?*Element = element;
    while (toAttach) |toAttachUnwrapped| {
      const nextToAttach = attachToElement(toAttachUnwrapped, self.root, predicate);
      if (nextToAttach == toAttachUnwrapped) return error.CantAttach;
      toAttach = nextToAttach;
    }
  }

  fn iterateElement(element: *Element, startIndex: usize, context: anytype, comptime func: fn (context: @TypeOf(context), element: *Element, index: usize) void) usize {
    var index = startIndex;
    if (element.leftConnection) |conn| index = iterateElement(conn.element, index, context, func);
    func(context, element, index);
    index += 1;
    if (element.rightConnection) |conn| index = iterateElement(conn.element, index, context, func);
    return index;
  }

  pub fn iterate(self: Tree, context: anytype, comptime func: fn (context: @TypeOf(context), element: *Element, index: usize) void) void {
    _ = iterateElement(self.root, 0, context, func);
  }

  pub fn checksum(self: Tree) usize {
    var result: usize = 0;

    self.iterate(&result, struct {
      pub fn update(resultPtr: *usize, element: *Element, index: usize) void {
        resultPtr.* += element.id * (index + 1);
      }
    }.update);

    return result;
  }

  pub fn printData(self: Tree) void {
    self.iterate({}, struct {
      pub fn update(_: void, element: *Element, _: usize) void {
        std.debug.print("{s}\n", .{ element.data });
      }
    }.update);
  }
};

fn parseAllElements(input: []const u8, allocator: std.mem.Allocator) ![]Element {
  var elements: std.ArrayList(Element) = .empty;
  defer elements.deinit(allocator);

  var it = std.mem.tokenizeAny(u8, input, "\r\n");
  while (it.next()) |line| try elements.append(allocator, .parse(line));

  return elements.toOwnedSlice(allocator);
}

fn part1(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const elements = try parseAllElements(input, allocator);
  defer allocator.free(elements);

  const tree: Tree = .{ .root = &elements[0] };
  for (elements[1..]) |*element|
    try tree.attach(
      element,
      struct {
        pub fn predicate(connectionType: Connection.Type, prevConnectionType: ?Connection.Type) bool {
          return connectionType == .Strong and prevConnectionType == null;
        }
      }.predicate
    );

  return .{ .usize = tree.checksum() };
}

fn part2(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const elements = try parseAllElements(input, allocator);
  defer allocator.free(elements);

  const tree: Tree = .{ .root = &elements[0] };
  for (elements[1..]) |*element|
    try tree.attach(
      element,
      struct {
        pub fn predicate(_: Connection.Type, prevConnectionType: ?Connection.Type) bool {
          return prevConnectionType == null;
        }
      }.predicate
    );

  return .{ .usize = tree.checksum() };
}

fn part3(input: []const u8, allocator: std.mem.Allocator) !Problem.Answer {
  const elements = try parseAllElements(input, allocator);
  defer allocator.free(elements);

  const tree: Tree = .{ .root = &elements[0] };
  for (elements[1..]) |*element|
    try tree.attach(
      element,
      struct {
        pub fn predicate(connectionType: Connection.Type, prevConnectionType: ?Connection.Type) bool {
          return
            prevConnectionType == null or
            (
              prevConnectionType == .Weak and
              connectionType == .Strong
            );
        }
      }.predicate
    );

  return .{ .usize = tree.checksum() };
}

pub const Quest: EC.Quest = .{
  .quest = 3,
  .parts = &.{
    .{ .run = &part1, .@"test" = .{ .input = TEST_INPUTS[0], .expected = .{ .usize = 43 } } },
    .{ .run = &part2, .@"test" = .{ .input = TEST_INPUTS[1], .expected = .{ .usize = 50 } } },
    .{ .run = &part3, .@"test" = .{ .input = TEST_INPUTS[2], .expected = .{ .usize = 60 } } }
  }
};
