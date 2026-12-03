const std = @import("std");

pub const Parameter = struct {
  pub const Kind = enum { Flag, Value };
  
  name: []const u8,
  kind: Kind,
  shortName: ?[]const u8 = null,
  description: []const u8,
  default: ?[]const u8 = null,
};

pub const Warning = union (enum) {
  NoValueProvidedForValueParameter: struct { name: []const u8 },
  ValueProvidedForFlagParameter: struct { name: []const u8 },
  UnknownArgument: struct {
    name: []const u8,
    shorthand: bool
  },

  pub fn format(self: Warning, writer: *std.Io.Writer) !void {
    switch (self) {
      .NoValueProvidedForValueParameter =>
        |w| try writer.print("No value provided for non-flag argument: {s}", .{ w.name }),
      .ValueProvidedForFlagParameter =>
        |w| try writer.print("Value incorrectly provided for flag-only argument: {s}", .{ w.name }),
      .UnknownArgument =>
        |w| try writer.print("Unknown {s}argument: {s}", .{ if (w.shorthand) "short-hand for " else "", w.name }),
    }
  }
};

fn ArgumentsType(comptime parameters: []const Parameter) type {
  for (parameters) |param|
    if (param.default != null and param.kind != .Value)
      @compileError("Only value parameters can have a default value!");

  var parameterNames: [parameters.len + 3][]const u8 = undefined;
  var parameterTypes: [parameters.len + 3]type = undefined;

  parameterNames[0] = "__arena";
  parameterTypes[0] = std.heap.ArenaAllocator;
  parameterNames[1] = "positional";
  parameterTypes[1] = []const []const u8;
  parameterNames[2] = "warnings";
  parameterTypes[2] = []const Warning;

  for (3..parameters.len + 3, parameters) |i, param| {
    parameterNames[i] = param.name;
    parameterTypes[i] = switch (param.kind) {
      .Value => if (param.default) |_| []const u8 else ?[]const u8,
      .Flag => bool
    };
  }

  return @Struct(
    .auto, null,
    &parameterNames, &parameterTypes,
    &@as([parameterNames.len]std.builtin.Type.Struct.FieldAttributes, @splat(.{}))
  );
}

fn getHelpMessage(comptime name: []const u8, comptime positionalParamsHelp: ?[]const u8, comptime parameters: []const Parameter) []const u8 {
  var message: []const u8 = "Usage: " ++ name;

  if (positionalParamsHelp) |help| message = message ++ " " ++ help;

  for (parameters) |param|
    switch (param.kind) {
      .Flag => {
        message = message ++ " [--" ++ param.name;
        if (param.shortName) |short| message = message ++ "|-" ++ short;
        message = message ++ "]";
      },
      .Value => {
        message = message ++ " [--" ++ param.name;
        if (param.shortName) |short| message = message ++ "|-" ++ short;
        message = message ++ "=value";
        if (param.default) |default| message = message ++ " (default: " ++ default ++ ")";
        message = message ++ "]";
      },
    };

  message = message ++ "\n";

  for (parameters) |param|
    message = message ++ "  --" ++ param.name ++ " - " ++ param.description ++ "\n";

  return message;
}

fn parsePositionalArguments(args: []const []const u8, allocator: std.mem.Allocator) ![]const []const u8 {
  var count: usize = 0;
  for (args) |arg| {
    if (!std.mem.startsWith(u8, arg, "-")) count += 1;
  }

  const positional = try allocator.alloc([]const u8, count);
  count = 0;
  for (args) |arg|
    if (!std.mem.startsWith(u8, arg, "-")) {
      positional[count] = arg;
      count += 1;
    };

  return positional;
}

fn parseArgument(
  arg: []const u8,
  args: anytype,
  comptime parameters: []const Parameter
) ?Warning {
  if (!std.mem.startsWith(u8, arg, "-")) return null;

  const isShorthand = !std.mem.startsWith(u8, arg, "--");
  const value =
    if (std.mem.indexOfScalar(u8, arg, '=')) |index| arg[index + 1..]
    else null;
  const name = arg[
    @as(usize, if (isShorthand) 1 else 2)
    ..
    if (std.mem.indexOfScalar(u8, arg, '=')) |index| index else arg.len
  ];

  inline for (parameters) |parameter|
    if (
      (isShorthand and parameter.shortName != null and std.mem.eql(u8, name, parameter.shortName.?)) or
      (!isShorthand and std.mem.eql(u8, name, parameter.name))
    ) {
      switch (parameter.kind) {
        .Value => {
          if (value == null) return .{ .NoValueProvidedForValueParameter = .{ .name = parameter.name } };
          @field(args, parameter.name) = value.?;
        },
        .Flag => {
          if (value != null) return .{ .ValueProvidedForFlagParameter = .{ .name = parameter.name } };
          @field(args, parameter.name) = true;
        }
      }

      return null;
    };

  return .{ .UnknownArgument = .{ .name = name, .shorthand = isShorthand } };
}

pub fn ArgumentParser(comptime name: []const u8, comptime positionalParamsHelp: ?[]const u8, comptime parameters: []const Parameter) type {
  return struct {
    pub const HELP_MESSAGE = getHelpMessage(name, positionalParamsHelp, parameters);
    pub const Arguments = ArgumentsType(parameters);

    pub fn parseArguments(rawArgs: std.process.Args, allocator: std.mem.Allocator) !Arguments {
      var arguments: Arguments = undefined;

      arguments.__arena = std.heap.ArenaAllocator.init(allocator);
      errdefer deinitArguments(&arguments);

      const arena: std.mem.Allocator = arguments.__arena.allocator();
      const args = (try rawArgs.toSlice(arena))[1..];

      arguments.positional = try parsePositionalArguments(args, arena);
      inline for (parameters) |parameter|
        switch (parameter.kind) {
          .Value => {
            if (parameter.default) |default| @field(arguments, parameter.name) = default
            else @field(arguments, parameter.name) = null;
          },
          .Flag => @field(arguments, parameter.name) = false
        };

      var warnings: std.ArrayList(Warning) = .empty;
      defer warnings.deinit(allocator);

      for (args) |arg|
        if (parseArgument(arg, &arguments, parameters)) |warning|
          try warnings.append(allocator, warning);

      arguments.warnings = try arena.dupe(Warning, warnings.items);

      return arguments;
    }

    pub fn deinitArguments(args: *Arguments) void {
      args.__arena.deinit();
    }
  };
}
