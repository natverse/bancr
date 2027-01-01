bigid <- "72903925003878701"

nuclei <- function(ids) data.frame(
  id = ids, valid = rep("t", length(ids)),
  pt_root_id = bit64::as.integer64(rep(bigid, length(ids))),
  pt_position = I(rep(list(1:3), length(ids))))

test_that("banc_nuclei finds nuclei by id whatever type CAVE returns", {
  for (ids in list(c(7L, 100000L), c(3e9, 100000),
                   bit64::as.integer64(c(bigid, "100000")))) {
    sent <- NULL
    local_mocked_bindings(banc_cave_query = function(table, filter_in_dict, ...) {
      sent <<- filter_in_dict$id
      nuclei(ids)[2:1, ]
    })
    chids <- nat.utils::id2char(ids)
    for (query in list(ids, chids)) {
      res <- banc_nuclei(nucleus_ids = query, table = "somas_v1a",
                         source = "cave", fallback = FALSE, rawcoords = TRUE)
      expect_identical(as.character(sent), chids)
      expect_s3_class(res$nucleus_id, "integer64")
      expect_setequal(as.character(res$nucleus_id), chids)
      expect_equal(nrow(res), 2L)
    }
  }
})

test_that("banc_nuclei copes when one of the soma tables has no matches", {
  # as somas_v1b usually does
  local_mocked_bindings(banc_cave_query = function(table, ...) {
    if (table == "somas_v1b") nuclei(integer())[0, ] else nuclei(7L)
  })
  res <- banc_nuclei(nucleus_ids = 7, source = "cave", fallback = FALSE,
                     rawcoords = TRUE)
  expect_identical(as.character(res$nucleus_id[!is.na(res$nucleus_id)]), "7")
})

test_that("banc_gcs_filter matches round nucleus ids", {
  df <- data.frame(id = c(100000L, 7L))
  for (query in list(1e5, 100000L, "100000"))
    expect_identical(banc_gcs_filter(df, nucleus_ids = query)$id, 100000L)
})
