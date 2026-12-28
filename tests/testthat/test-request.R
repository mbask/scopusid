test_that("get_api_key() reads the variable or fails", {
  withr::local_envvar(TEST_KEY = "abc", TEST_EMPTY = "")
  expect_equal(get_api_key("TEST_KEY"), "abc")
  expect_error(get_api_key("TEST_EMPTY"), "TEST_EMPTY is not set")
})

test_that("build_url() targets the PII endpoint", {
  expect_equal(
    build_url("S1053811915002700"),
    "https://api.elsevier.com/content/abstract/pii/S1053811915002700?view=META"
  )
})

test_that("build_headers() adds the token only when given", {
  expect_named(build_headers("key"), c("Accept", "X-ELS-APIKey"))
  expect_equal(build_headers("key", "token")[["X-ELS-Insttoken"]], "token")
})

test_that("perform_request() turns connection failures into NULL", {
  # Nothing listens on port 1
  expect_warning(
    resp <- perform_request("http://127.0.0.1:1", build_headers("my-secret-key")),
    "Connection failed"
  )
  expect_null(resp)
})

test_that("is_transient() recognises temporary errors", {
  expect_true(is_transient(mock_response(429L)))
  expect_true(is_transient(mock_response(503L)))
  expect_false(is_transient(mock_response(200L)))
  expect_false(is_transient(NULL))
})

test_that("request_with_retry() tries again and then gives up", {
  calls <- 0
  local_mock_api(\(url, headers) {
    calls <<- calls + 1
    mock_response(if (calls < 3) 503L else 200L)
  })
  expect_equal(request_with_retry("url", list())$status_code, 200L)
  expect_equal(calls, 3)

  calls <- 0
  expect_equal(request_with_retry("url", list(), max_tries = 2)$status_code, 503L)
  expect_equal(calls, 2)
})

test_that("retry_delay() doubles and pace_requests() fills the interval", {
  expect_equal(retry_delay(1:3), c(1, 2, 4))
  started <- proc.time()[["elapsed"]]
  pace_requests(started, interval = 0.1)
  expect_gte(proc.time()[["elapsed"]] - started, 0.09)
  expect_lt(system.time(pace_requests(started - 10))[["elapsed"]], 0.1)
})
