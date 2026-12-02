const std = @import("std");

const Build = std.Build;

pub fn addRunStep(b: *Build, name: []const u8, module: *Build.Module) *Build.Step {
  const executable = b.addExecutable(.{
    .name = name,
    .root_module = module
  });

  b.installArtifact(executable);
  
  const run = b.addRunArtifact(executable);
  run.step.dependOn(b.getInstallStep());

  if (b.args) |args| run.addArgs(args);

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
