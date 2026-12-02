const std = @import("std");

const Build = std.Build;

pub fn parse(b: *Build, comptime Config: type, context: anytype) *Build.Module {
  var rawOptions: Config.Options = .{};
  inline for (@typeInfo(Config.Options).@"struct".fields) |option| {
    const value = b.option(option.type, option.name, @field(Config.Options.Descriptions, option.name));
    if (value) |v| @field(rawOptions, option.name) = v;
  }

  const config = Config.parse(context, rawOptions, b.allocator) catch |err| @panic(@errorName(err));

  const options = b.addOptions();
  inline for (@typeInfo(Config).@"struct".fields) |field|
    options.addOption(field.type, field.name, @field(config, field.name));

  return options.createModule();
}
