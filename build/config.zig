const std = @import("std");

const Build = std.Build;

pub fn parse(b: *Build, comptime Config: type, context: anytype) *Build.Module {
  const optionsTypeInfo = @typeInfo(Config.Options).@"struct";
  const configTypeInfo = @typeInfo(Config).@"struct";

  var rawOptions: Config.Options = .{};

  inline for (optionsTypeInfo.field_names, optionsTypeInfo.field_types) |name, optionType| {
    const value = b.option(optionType, name, @field(Config.Options.Descriptions, name));
    if (value) |v| @field(rawOptions, name) = v;
  }

  const config = Config.parse(context, rawOptions, b.allocator) catch |err| @panic(@errorName(err));

  const options = b.addOptions();
  inline for (configTypeInfo.field_names, configTypeInfo.field_types) |name, fieldType|
    options.addOption(fieldType, name, @field(config, name));

  return options.createModule();
}
