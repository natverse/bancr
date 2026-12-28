# offline tests of the version used for coconatfly queries

# three neurons at the release version (888). The root_id column of the release
# file has later edits: here neuron b has changed.
fake_release <- function(...) {
  dplyr::tibble(
    root_id = c("720575940000000001", "720575940000000092", "720575940000000003"),
    root_888 = c("720575940000000001", "720575940000000002", "720575940000000003"),
    supervoxel_id = c("76000000000000001", "76000000000000002", ""),
    l2_nodes = c(10, 20, 30),
    super_class = "central_brain_intrinsic",
    cell_type = c("typeA", "typeB", "typeC"),
    side = c("left", "right", "left"),
    cell_class = "k", cell_sub_class = "s")
}
a <- "720575940000000001"
b <- "720575940000000002"
c <- "720575940000000003"
b_new <- "720575940000000092"

local_fake_banc <- function(env = parent.frame()) {
  cache <- environment(banc_meta)
  old <- mget(".banc_meta_cache", envir = cache)
  withr::defer(list2env(old, envir = cache), envir = env)
  local_mocked_bindings(banc_gcs_meta_feather = fake_release,
                        .package = "bancr", .env = env)
  banc_meta_create_cache()
}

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

test_that("banc_meta has ids for the release version", {
  local_fake_banc()
  expect_identical(banc_meta()$id, c(a, b, c))
  expect_identical(banc_meta(b)$type, "typeB")
  expect_named(banc_meta(),
               c("id", "class", "type", "side", "subclass", "subsubclass"))
})

test_that("the cave source reads live annotations", {
  local_fake_banc()
  sources <- NULL
  id64 <- bit64::as.integer64
  local_mocked_bindings(
    banc_cell_info = function(source = "gcs", ...) {
      sources <<- c(sources, source)
      dplyr::tibble(
        pt_root_id = id64(rep(a, 4)), pt_supervoxel_id = id64("76000000000000001"),
        valid = "t", tag = c("central brain", "typeX", "left", "local"),
        tag2 = c("primary class", "neuron identity", "soma side",
                 "anterior-posterior projection pattern"))
    },
    banc_codex_annotations = function(source = "gcs", ...) {
      sources <<- c(sources, source)
      dplyr::tibble(
        pt_root_id = id64(b_new), pt_supervoxel_id = id64("76000000000000002"),
        super_class = "sensory", cell_type = "typeB", side = "right",
        cell_class = "k", cell_sub_class = "s")
    }, .package = "bancr")
  suppressMessages(banc_meta_create_cache(source = "cave"))
  expect_identical(sources, c("cave", "cave"))
  expect_identical(banc_meta()$id, c(b_new, a))
  expect_identical(banc_meta()$type, c("typeB", "typeX"))
})
