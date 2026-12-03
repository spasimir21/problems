const std = @import("std");

const Build = std.Build;

pub fn addToolStep(b: *Build, name: []const u8, module: *Build.Module, description: []const u8) *Build.Step {
  const tool = b.addExecutable(.{
    .name = b.fmt("tool-{s}", .{ name }),
    .root_module = module
  });

  const install = b.addInstallArtifact(tool, .{});
  
  const run = b.addRunArtifact(tool);
  run.addPassthruArgs();
  
  run.step.dependOn(&install.step);

  const step = b.step(name, description);
  step.dependOn(&run.step);

  return step;
}

pub fn addRunStep(b: *Build, name: []const u8, module: *Build.Module) *Build.Step {
  const executable = b.addExecutable(.{
    .name = name,
    .root_module = module
  });

  b.installArtifact(executable);
  
  const run = b.addRunArtifact(executable);
  run.addPassthruArgs();
  
  run.step.dependOn(b.getInstallStep());

  const step = b.step("run", "Runs the executable");
  step.dependOn(&run.step);

  return step;
}

pub fn addCheckStep(b: *Build, module: *Build.Module) *Build.Step {
  const executable = b.addExecutable(.{
    .name = "check",
    .root_module = module
  });

  const step = b.step("check", "Checks if the executable compiles");
  step.dependOn(&executable.step);
  
  return step;
}
