# The BANC release whose metadata and edge list are publicly available. Keep in
# step with the banc_<version> files read by banc_meta_create_cache().
banc_release_version <- 888L

#' Set or get the default BANC version
#'
#' @description `banc_set_version()` sets the default CAVE materialisation
#'   version for the BANC. `banc_get_version()` tells you what it is. At present
#'   this is only used for \href{https://natverse.org/coconatfly}{coconatfly}
#'   queries.
#'
#' @details The default is version 888, the public release, so that ids,
#'   metadata and connectivity all refer to the same segmentation and results do
#'   not change from day to day. Set the `bancr.version` option, e.g. in your
#'   `.Rprofile`, to change the default for every session.
#'
#'   With any other version, metadata is mapped to that version using supervoxel
#'   ids. This takes a minute or so the first time. `"latest"` follows ongoing
#'   proofreading, but the version changes daily and most are only kept for a
#'   few days.
#'
#'   Other bancr functions, such as [banc_partner_summary()], do not use this
#'   setting yet; use their `version` argument. [banc_version()] always gives the
#'   newest version on the server, whatever is set here.
#'
#' @param version A materialisation version number or `"latest"` for the newest
#'   version on the server. The default of `NULL` goes back to the public
#'   release for `banc_set_version()` and means the version currently set for
#'   `banc_get_version()`.
#' @return `banc_get_version()` returns an integer. `banc_set_version()`
#'   invisibly returns the previous value of the `bancr.version` option, in the
#'   form expected by [options()].
#' @family coconatfly
#' @seealso [register_banc_coconat()]
#' @export
#' @examples
#' banc_get_version()
#' \dontrun{
#' # the newest version on the server, the same as banc_version()
#' banc_get_version("latest")
#'
#' # follow ongoing proofreading in this session
#' banc_set_version("latest")
#' # go back to the public release
#' banc_set_version()
#' }
banc_set_version <- function(version = NULL) {
  if (!is.null(version) && !identical(version, "latest"))
    version <- banc_get_version(version)
  options(bancr.version = version)
}

#' @rdname banc_set_version
#' @export
banc_get_version <- function(version = NULL) {
  if (is.null(version))
    version <- getOption("bancr.version", banc_release_version)
  if (identical(version, "latest"))
    version <- banc_cave_client()$materialize$version
  res <- suppressWarnings(as.integer(version))
  if (length(res) != 1 || is.na(res) || res < 1)
    stop("`version` must be a single materialisation version number or \"latest\"")
  res
}
