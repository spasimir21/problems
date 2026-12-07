const Matrix = @import("./Matrix.zig").Matrix;
const std = @import("std");

fn augment(
  worker: usize,
  weights: Matrix(isize),
  workerPrices: []const isize,
  jobPrices: []const isize,
  workerMatches: []?usize,
  seenWorkers: []bool,
  seenJobs: []bool
) bool {
  if (seenWorkers[worker]) return false;
  seenWorkers[worker] = true;

  for (0..weights.width) |job| {
    if (
      weights.get(job, worker) != workerPrices[worker] + jobPrices[job] or
      seenJobs[job]
    ) continue;

    seenJobs[job] = true;
    if (std.mem.findScalar(?usize, workerMatches, job)) |otherWorker|
      if (!augment(otherWorker, weights, workerPrices, jobPrices, workerMatches, seenWorkers, seenJobs))
        continue;

    workerMatches[worker] = job;
    return true;
  }

  return false;
}

pub fn hungarian(weights: Matrix(isize), mode: enum { minimize, maximize }, allocator: std.mem.Allocator) !isize {
  const workers = weights.height;
  const jobs = weights.width;
  
  const workerPrices = try allocator.alloc(isize, workers);
  defer allocator.free(workerPrices);

  for (0..workers) |w| workerPrices[w] = switch (mode) {
    .maximize => std.mem.max(isize, weights.row(w)),
    .minimize => std.mem.min(isize, weights.row(w))
  };

  const jobPrices = try allocator.alloc(isize, jobs);
  defer allocator.free(jobPrices);

  @memset(jobPrices, 0);

  const workerMatches = try allocator.alloc(?usize, workers);
  defer allocator.free(workerMatches);

  @memset(workerMatches, null);

  const seenWorkers = try allocator.alloc(bool, workers);
  defer allocator.free(seenWorkers);

  const seenJobs = try allocator.alloc(bool, jobs);
  defer allocator.free(seenJobs);

  for (0..workers) |worker|
    while (true) {
      @memset(seenWorkers, false);
      @memset(seenJobs, false);

      if (augment(worker, weights, workerPrices, jobPrices, workerMatches, seenWorkers, seenJobs)) break;

      var delta: isize = std.math.maxInt(isize);

      for (0..workers) |w| {
        if (!seenWorkers[w]) continue;

        for (0..jobs) |j| {
          if (seenJobs[j]) continue;

          const slack = switch (mode) {
            .maximize => workerPrices[w] + jobPrices[j] - weights.get(j, w),
            .minimize => weights.get(j, w) - workerPrices[w] - jobPrices[j] 
          };
          if (slack == 0) continue;

          delta = @min(delta, slack);
        }
      }

      for (0..workers) |w| {
        if (!seenWorkers[w]) continue;
        
        switch (mode) {
          .maximize => workerPrices[w] -= delta,
          .minimize => workerPrices[w] += delta
        }
      }

      for (0..jobs) |j| {
        if (!seenJobs[j]) continue;
        
        switch (mode) {
          .maximize => jobPrices[j] += delta,
          .minimize => jobPrices[j] -= delta
        }
      }
    };

  var total: isize = 0;
  for (workerMatches, 0..) |job, w| total += workerPrices[w] + jobPrices[job.?];
  return total;
}
