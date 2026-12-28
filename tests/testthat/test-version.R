# offline tests of the version used for coconatfly queries

test_that("banc_set_version sets the version used by banc_get_version", {
  op <- options(bancr.version = NULL)
  on.exit(options(op))
  expect_identical(banc_get_version(), 888L)
  old <- banc_set_version(626)
  expect_null(old$bancr.version)
  expect_identical(banc_get_version(), 626L)
  expect_identical(banc_get_version(850), 850L)
  banc_set_version()
  expect_identical(banc_get_version(), 888L)

  expect_error(banc_set_version("v2"), "single materialisation version")
  expect_error(banc_set_version(c(626, 888)), "single materialisation version")
  expect_identical(banc_get_version(), 888L)
})

test_that("latest is looked up on the server each time", {
  op <- options(bancr.version = NULL)
  on.exit(options(op))
  newest <- 953L
  local_mocked_bindings(banc_cave_client = function()
    list(materialize = list(version = newest)), .package = "bancr")
  expect_identical(banc_version(), 953L)
  # does not change the version in use
  expect_identical(banc_get_version(), 888L)
  banc_set_version("latest")
  expect_identical(banc_get_version(), 953L)
  newest <- 954L
  expect_identical(banc_get_version(), 954L)
})
