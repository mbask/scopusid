# tinytest evaluates the test files with the package attached, not with its
# namespace: the internal functions under test are bound here
ns <- asNamespace("scopusid")
build_url <- ns$build_url
build_headers <- ns$build_headers
perform_request <- ns$perform_request
is_transient <- ns$is_transient
request_with_retry <- ns$request_with_retry
retry_delay <- ns$retry_delay
pace_requests <- ns$pace_requests

# The mocking helpers live in a separate file, sourced on demand
source("helper-mock.R", local = TRUE)

# read_credential() reads the variable or fails
# tinytest restores the environment variables at the end of the file
Sys.setenv(TEST_KEY = "abc", TEST_EMPTY = "")
expect_equal(read_credential("TEST_KEY"), "abc")
expect_error(read_credential("TEST_EMPTY"), "TEST_EMPTY is not set")

# build_url() targets the PII endpoint
expect_equal(
  build_url("S1053811915002700"),
  "https://api.elsevier.com/content/abstract/pii/S1053811915002700?view=META"
)

# build_headers() adds the token only when given
expect_equal(names(build_headers("key")), c("Accept", "X-ELS-APIKey"))
expect_equal(build_headers("key", "token")[["X-ELS-Insttoken"]], "token")

# perform_request() turns connection failures into NULL
# Nothing listens on port 1
expect_warning(
  resp <- perform_request("http://127.0.0.1:1", build_headers("my-secret-key")),
  "Connection failed"
)
expect_null(resp)

# is_transient() recognises temporary errors
expect_true(is_transient(mock_response(429L)))
expect_true(is_transient(mock_response(503L)))
expect_false(is_transient(mock_response(200L)))
expect_false(is_transient(NULL))

# request_with_retry() tries again and then gives up
calls <- 0
with_mock_api({
  expect_equal(request_with_retry("url", list())$status_code, 200L)
  expect_equal(calls, 3)
}, request = \(url, headers) {
  calls <<- calls + 1
  mock_response(if (calls < 3) 503L else 200L)
})

calls <- 0
with_mock_api({
  expect_equal(request_with_retry("url", list(), max_tries = 2)$status_code, 503L)
  expect_equal(calls, 2)
}, request = \(url, headers) {
  calls <<- calls + 1
  mock_response(503L)
})

# retry_delay() doubles and pace_requests() fills the interval
expect_equal(retry_delay(1:3), c(1, 2, 4))
started <- proc.time()[["elapsed"]]
pace_requests(started, interval = 0.1)
expect_true(proc.time()[["elapsed"]] - started >= 0.09)
expect_true(system.time(pace_requests(started - 10))[["elapsed"]] < 0.1)