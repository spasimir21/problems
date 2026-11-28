pub fn getErrorMessage(err: anyerror) ?[]const u8 {
  return switch (err) {
    error.IncorrectProblems => "Some problems were incorrect!",
    error.MissingSecretsFile => "Your secrets file is missing!",
    error.MissingSecret => "One of your secrets is missing, check your secrets file and try again!",
    error.FailedRequest => "A request failed!",
    error.InputLocked => "An input you're trying to fetch is currently locked!",
    error.RateLimit => "A rate limit was hit!",
    else => null
  };
}
