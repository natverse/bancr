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

# version 900 has a new root for b and no longer has c
local_fake_banc <- function(env = parent.frame()) {
  op <- options(bancr.version = NULL)
  cache <- environment(banc_meta)
  old <- mget(c(".banc_meta_cache", ".cache_version", ".mapped"), envir = cache)
  withr::defer({
    options(op)
    list2env(old, envir = cache)
  }, envir = env)
  local_mocked_bindings(
    banc_gcs_meta_feather = fake_release,
    banc_version_timestamp = function(version) version,
    banc_islatest = function(x, timestamp, ...) {
      if (timestamp >= 900) x %in% c(a, b_new) else x %in% c(a, b, c)
    },
    banc_rootid = function(x, version, ...) {
      ifelse(x == "76000000000000002", if (version >= 900) b_new else b, a)
    },
    banc_latestid = function(rootid, version, ...) {
      if (version >= 900) sub(b, b_new, rootid) else sub(b_new, b, rootid)
    },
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
  # no mapping needed
  expect_silent(m <- banc_meta(version = 888))
  expect_identical(m, banc_meta())
})

test_that("banc_meta maps ids to another version", {
  local_fake_banc()
  expect_message(m <- banc_meta(version = 900), "Mapping 2 BANC metadata ids")
  # c has no supervoxel so cannot be mapped
  expect_identical(m$id, c(a, b_new))
  expect_identical(m$type, c("typeA", "typeB"))
  # second time comes from the cache
  expect_silent(banc_meta(version = 900))
  # and the release version is still there
  expect_identical(banc_meta()$id, c(a, b, c))
})

test_that("neurons that merge in another version keep a type", {
  local_fake_banc()
  # the largest, except that a row with a type wins
  meta <- dplyr::tibble(id = c("1", "2", "3", "4"),
                        supervoxel_id = c("11", "12", "13", "14"),
                        size = c(40, 20, 30, 10),
                        type = c(NA, "typeC", "typeB", ""))
  local_mocked_bindings(banc_rootid = function(x, ...) rep(b_new, length(x)),
                        .package = "bancr")
  suppressMessages(m <- banc_map_meta(meta, 900))
  expect_identical(m$id, b_new)
  expect_identical(m$type, "typeB")

  # no sizes for other sources of metadata
  m <- suppressMessages(banc_map_meta(dplyr::select(meta, -"size"), 900))
  expect_identical(m$type, "typeC")

  meta$type <- NA_character_
  expect_equal(nrow(suppressMessages(banc_map_meta(meta, 900))), 1)
})

# partners as returned by the server at a version: a connects to b and to an
# unannotated fragment
fake_partners <- function(rootids, partners, threshold, version, ...) {
  other <- c(if (version >= 900) b_new else b, "720575940000000555")
  res <- dplyr::tibble(query = rep(rootids, each = 2),
                       partner = rep(other, length(rootids)),
                       weight = threshold + 1L)
  names(res)[2] <- if (partners == "outputs") "post_id" else "pre_id"
  res
}

test_that("coconatfly ids, metadata and partners use the same version", {
  local_fake_banc()
  used <- NULL
  local_mocked_bindings(banc_partner_summary = function(rootids, version, ...) {
    used <<- list(ids = rootids, version = version)
    fake_partners(rootids, version = version, ...)
  }, .package = "bancr")

  expect_identical(coconat_banc_ids("/type:typeB"), b)
  expect_identical(coconat_banc_meta(b)$side, "R")
  p <- coconat_banc_partners(a, partners = "outputs", threshold = 3L)
  expect_identical(used, list(ids = a, version = 888L))
  # leave metadata to coconatfly, which adds more columns
  expect_named(p, c("query", "post_id", "weight"))
  expect_identical(p$post_id[1], b)

  expect_identical(coconat_banc_partners(a, partners = "outputs", threshold = 3L,
                                         version = 888), p)

  # another version for one call; types still found with session's metadata
  p <- coconat_banc_partners(a, partners = "outputs", version = 900)
  expect_identical(used$version, 900L)
  expect_identical(p$post_id[1], b_new)
  # we have metadata for that version, so only the fragment needs checking
  checked <- NULL
  local_mocked_bindings(banc_latestid = function(rootid, ...) {
    checked <<- c(checked, rootid)
    rootid
  }, .package = "bancr")
  m <- coconat_banc_meta(p$post_id)
  expect_identical(checked, "720575940000000555")
  expect_identical(m$id, b_new)
  expect_identical(m$type, "typeB")
  expect_identical(banc_get_version(), 888L)

  suppressMessages({
    banc_set_version(900)
    expect_identical(coconat_banc_ids("/type:typeB"), b_new)
    expect_identical(coconat_banc_meta(b_new)$type, "typeB")
    p <- coconat_banc_partners(a, partners = "outputs")
  })
  expect_identical(used$version, 900L)
  expect_identical(p$post_id[1], b_new)
})

test_that("ids from another version are replaced with a message", {
  local_fake_banc()
  expect_silent(expect_identical(coconat_banc_ids(c(a, b)), c(a, b)))
  expect_message(ids <- coconat_banc_ids(c(b_new, a)), "Replaced 1/2 BANC ids")
  expect_identical(ids, c(b, a))
})

test_that("metadata and partners are given for the ids supplied", {
  local_fake_banc()
  local_mocked_bindings(banc_partner_summary = fake_partners, .package = "bancr")
  expect_silent(m <- coconat_banc_meta(c(b_new, a, "720575940000000555")))
  expect_identical(m$id, c(b_new, a))
  expect_identical(m$type, c("typeB", "typeA"))

  expect_message(p <- coconat_banc_partners(c(a, b_new), partners = "outputs"),
                 "Replaced 1/2")
  expect_identical(p$query, rep(c(a, b_new), each = 2))
  # both ids are the same neuron at this version
  suppressMessages(p <- coconat_banc_partners(c(b, b_new), partners = "inputs"))
  expect_identical(p$query, rep(c(b, b_new), each = 2))
})

test_that("ids with no equivalent are an error in queries", {
  local_fake_banc()
  lost <- "720575940000000777"
  for (res in list("0", NA_character_, list(character()))) {
    local_mocked_bindings(banc_latestid = function(...) res, .package = "bancr")
    expect_error(coconat_banc_ids(c(a, lost)),
                 "Unable to find these BANC ids at version 888.*777")
    # but they just have no metadata
    expect_silent(m <- coconat_banc_meta(c(lost, a)))
    expect_identical(m$id, a)
  }
})

test_that("partner queries work when metadata is unavailable", {
  local_fake_banc()
  assign(".banc_meta_cache", NULL, envir = environment(banc_meta))
  local_mocked_bindings(banc_partner_summary = fake_partners,
                        banc_gcs_meta_feather = function(...) stop("offline"),
                        .package = "bancr")
  p <- suppressMessages(coconat_banc_partners(a, partners = "outputs"))
  expect_identical(p$query, c(a, a))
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
  # as read, and mapped to the version in use
  expect_identical(banc_meta()$id, c(b_new, a))
  suppressMessages(expect_identical(coconat_banc_ids("/type:typeB"), b))
})
