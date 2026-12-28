#' Create or refresh cache of BANC meta information
#'
#' @description
#' `banc_meta_create_cache()` builds or refreshes an in-memory cache of
#' BANC metadata for efficient repeated lookups. The default `source =
#' "gcs"` reads the public compiled meta feather
#' (`gs://lee-lab_brain-and-nerve-cord-fly-connectome/compiled_data/banc_888/banc_888_meta.feather`)
#' and needs no authentication beyond network access. The main accessor
#' [banc_meta()] always reads from the most recently created cache.
#'
#' @details
#' BANC meta queries can be slow; caching avoids repeated database access.
#' Rerun whenever labels are updated upstream.
#'
#' Three sources are supported:
#' \itemize{
#'   \item `"gcs"` (default): downloads `banc_888_meta.feather` from the
#'     public bucket (cached under `tools::R_user_dir("bancr", "cache")`).
#'     This is the recommended path for almost all users; it does not
#'     require BANC CAVE or SeaTable credentials.
#'   \item `"cave"`: builds the cache live from
#'     [banc_cell_info()] + [banc_codex_annotations()]. Requires
#'     authenticated BANC CAVE access. Use this when you need fresher
#'     annotations than the latest GCS snapshot. The first coconatfly query
#'     will then need a minute or so to map ids to the version in use.
#'   \item `"seatable"`: pulls the in-progress draft `banc_meta` SeaTable.
#'     **Restricted to the BANC production team** (requires a
#'     `BANCTABLE_TOKEN`); the rest of the `banctable_*` family is in the
#'     same category.
#' }
#'
#' @param source Character. Where to read the meta from. One of `"gcs"`
#'   (default), `"cave"`, `"seatable"`. See **Details**.
#' @param overwrite Logical. If `TRUE` and `source = "gcs"`, re-download
#'   the feather even if a cached copy exists.
#' @param use_seatable Deprecated. If supplied, `TRUE` maps to
#'   `source = "seatable"` and `FALSE` (the old default) maps to
#'   `source = "cave"` (the previous default before GCS).
#' @param return Logical; if `TRUE`, return the cache tibble; otherwise
#'   invisible `NULL`.
#' @family coconatfly
#' @return Invisibly returns the cache (data.frame) if `return=TRUE`;
#'   otherwise invisibly `NULL`.
#' @export
#'
#' @examples
#' \dontrun{
#' # Default: download once, cache locally, then look up
#' banc_meta_create_cache()
#' result <- banc_meta()
#'
#' # Live from CAVE (needs BANC CAVE auth)
#' banc_meta_create_cache(source = "cave")
#'
#' # SeaTable (production team only; needs BANCTABLE_TOKEN)
#' banc_meta_create_cache(source = "seatable")
#'
#' # Use the cache to drive a coconatfly plot
#' library(coconatfly)
#' register_banc_coconat()
#' cf_cosine_plot(cf_ids('/type:LAL0(08|09|10|42)',
#'                       datasets = c("banc", "hemibrain")))
#' }
banc_meta_create_cache <- NULL # Placeholder, assigned below

#' Query cached BANC meta data
#'
#' @description
#' Returns results from the in-memory cache, filtered by `ids` if given.
#' Cache must be created first using [banc_meta_create_cache()].
#'
#' @details
#' `banc_meta()` never queries databases directly.
#' If `ids` are given, filters the meta table by root_id.
#'
#' With the default `source = "gcs"` cache, ids are those of the public release
#' (version 888).
#'
#' @param ids Vector of neuron/root IDs to select, or `NULL` for all.
#' @param version Optional materialisation version. When given, ids in the
#'   metadata are mapped to that version. The default of `NULL` leaves them as
#'   they are in the cache.
#' @return tibble/data.frame, possibly filtered by ids.
#' @export
#' @seealso [banc_meta_create_cache()]
#'
#' @examples
#' \dontrun{
#' banc_meta_create_cache() # build the cache
#' all_meta <- banc_meta()  # retrieve all
#' }
banc_meta <- NULL # Placeholder, assigned below

# hidden
banc_meta <- local({
  .banc_meta_cache <- NULL
  # the version of the ids in the cache (NULL if unknown) and copies of the
  # cache with ids mapped to other versions, named by version
  .cache_version <- NULL
  .mapped <- list()

  .read_gcs <- function(overwrite = FALSE) {
    # nb the root_id column includes edits made after the release version
    root_col <- paste0("root_", banc_release_version)
    banc_gcs_meta_feather(paste0("banc_", banc_release_version),
                          overwrite = overwrite) %>%
      dplyr::transmute(
        id = as.character(.data[[root_col]]),
        supervoxel_id = as.character(.data$supervoxel_id),
        size = .data$l2_nodes,
        class = .data$super_class,
        type = .data$cell_type,
        side = .data$side,
        subclass = .data$cell_class,
        subsubclass = .data$cell_sub_class
      ) %>%
      dplyr::distinct(.data$id, .keep_all = TRUE)
  }

  .read_seatable <- function() {
    banc.meta <- banctable_query(
      "SELECT root_id, supervoxel_id, super_class, side, cell_type, cell_class, cell_sub_class from banc_meta"
    )
    banc.meta %>%
      dplyr::transmute(
        id = as.character(.data$root_id),
        supervoxel_id = as.character(.data$supervoxel_id),
        class = .data$super_class,
        type = .data$cell_type,
        side = .data$side,
        subclass = .data$cell_class,
        subsubclass = .data$cell_sub_class
      )
  }

  .read_cave <- function() {
    message("Fetching banc_cell_info()")
    bci <- banc_cell_info(source = "cave")
    # latest CAVEclient turns this into a logical value
    bci <- if(is.logical(bci$valid))
      bci %>% dplyr::filter(valid)
    else
      bci %>% dplyr::filter(valid == 't')

    banc.community.meta <- bci %>%
      dplyr::arrange(pt_root_id, tag) %>%
      dplyr::distinct(pt_root_id, tag2, tag, .keep_all = TRUE) %>%
      dplyr::group_by(pt_root_id, tag2) %>%
      dplyr::summarise(
        tag = {
          if (length(tag) > 1 && any(grepl("?", tag, fixed = TRUE))) {
            usx = unique(sub("?", "", tag, fixed = TRUE))
            if (length(usx) < length(tag)) tag = usx
          }
          paste0(tag, collapse = ";")
        },
        .groups = 'drop'
      ) %>%
      tidyr::pivot_wider(
        id_cols = pt_root_id,
        names_from = tag2,
        values_from = tag,
        values_fill = ""
      ) %>%
      dplyr::select(
        id = pt_root_id,
        class = `primary class`,
        type = `neuron identity`,
        side = `soma side`,
        subclass = `anterior-posterior projection pattern`
      ) %>%
      dplyr::mutate(
        class = gsub(" ","_", class),
        id = as.character(id),
        supervoxel_id = as.character(bci$pt_supervoxel_id)[
          match(id, as.character(bci$pt_root_id))]
      )

    message("Fetching banc_codex_annotations()")
    banc.codex.meta <- banc_codex_annotations(source = "cave") %>%
      dplyr::distinct(pt_root_id, .keep_all = TRUE) %>%
      dplyr::select(
        id = pt_root_id,
        supervoxel_id = pt_supervoxel_id,
        class = super_class,
        type = cell_type,
        side = side,
        subclass = cell_class,
        subsubclass = cell_sub_class
      ) %>%
      dplyr::mutate(id = as.character(id),
                    supervoxel_id = as.character(supervoxel_id))

    dplyr::bind_rows(
      banc.codex.meta,
      banc.community.meta
    ) %>%
      dplyr::distinct(id, .keep_all = TRUE) %>%
      dplyr::mutate(id = as.character(id))
  }

  .refresh_cache <- function(source = "gcs", overwrite = FALSE) {
    switch(source,
           gcs      = .read_gcs(overwrite = overwrite),
           cave     = .read_cave(),
           seatable = .read_seatable(),
           stop("Unknown banc_meta source: ", source,
                ". Must be one of 'gcs', 'cave', 'seatable'."))
  }

  # the cache with ids mapped to a materialisation version (NULL => as is)
  .at_version <- function(version = NULL) {
    if (is.null(version) || identical(version, .cache_version))
      return(.banc_meta_cache)
    key <- as.character(version)
    if (is.null(.mapped[[key]]))
      .mapped[[key]] <<- banc_map_meta(.banc_meta_cache, version)
    .mapped[[key]]
  }

  # these columns are only needed for mapping ids between versions
  .public <- function(meta)
    dplyr::select(meta, -dplyr::any_of(c("supervoxel_id", "size")))

  list(
    create_cache = function(source = c("gcs", "cave", "seatable"),
                            overwrite = FALSE,
                            use_seatable = NULL,
                            return = FALSE) {
      if (!is.null(use_seatable)) {
        warning("`use_seatable` is deprecated; use `source` instead.",
                call. = FALSE)
        source <- if (isTRUE(use_seatable)) "seatable" else "cave"
      } else {
        source <- match.arg(source)
      }
      meta <- .refresh_cache(source = source, overwrite = overwrite)
      .banc_meta_cache <<- meta
      .cache_version <<- if (source == "gcs") banc_release_version
      .mapped <<- list()
      if (return) .public(meta) else invisible()
    },
    get_meta = function(ids = NULL, version = NULL) {
      if (is.null(.banc_meta_cache)){
        message("No BANC meta cache loaded. Creating from GCS via banc_meta_create_cache()")
        banc_meta_create_cache()
      }
      if (!is.null(version)) version <- banc_get_version(version)
      meta <- .public(.at_version(version))
      if (!is.null(ids)) {
        ids <- extract_ids(unname(unlist(ids)))
        ids <- tryCatch(banc_ids(ids), error = function(e) NULL)
        meta %>% dplyr::filter(.data$id %in% ids)
      } else {
        meta
      }
    },
    # metadata for all the versions used so far
    loaded = function() lapply(c(list(.banc_meta_cache), .mapped), .public)
  )
})

# Map the ids in a metadata table to a materialisation version. Ids that were
# not current at that version are looked up from their supervoxel; rows without
# a usable supervoxel are dropped. When several rows have the same root at that
# version, we keep the largest one with a type (or the first if there is no
# size column, as for the cave and seatable sources).
banc_map_meta <- function(meta, version) {
  stale <- !(banc_islatest(meta$id, timestamp = banc_version_timestamp(version)) %in% TRUE)
  if (any(stale)) {
    message("Mapping ", sum(stale), " BANC metadata ids to version ", version)
    meta$id[stale] <- banc_svid2rootid(meta$supervoxel_id[stale], version)
  }
  meta %>%
    dplyr::filter(!is.na(.data$id) & .data$id != "0") %>%
    dplyr::mutate(row = dplyr::row_number()) %>%
    dplyr::arrange(is.na(.data$type) | .data$type == "",
                   dplyr::desc(dplyr::pick(dplyr::any_of("size")))) %>%
    dplyr::distinct(.data$id, .keep_all = TRUE) %>%
    dplyr::arrange(.data$row) %>%
    dplyr::select(-"row")
}

banc_version_timestamp <- function(version) {
  with_banc(fafbseg::flywire_timestamp(version = version))
}

# root ids at a version for supervoxels, NA if there is no supervoxel
banc_svid2rootid <- function(svids, version) {
  res <- rep(NA_character_, length(svids))
  ok <- !is.na(svids) & !svids %in% c("", "0")
  if (any(ok))
    res[ok] <- as.character(banc_rootid(svids[ok], version = version))
  res
}

# Exported user-friendly functions
banc_meta_create_cache <- banc_meta$create_cache
banc_loaded_meta <- banc_meta$loaded
banc_meta <- banc_meta$get_meta

# banc_coconat.R
# These all use the version set by banc_set_version(), except that
# coconat_banc_partners() can be given another one for a single call
coconat_banc_meta <- function(ids) {
  version <- banc_get_version()
  ids <- extract_ids(ids)
  if(is.character(ids) && length(ids)==1 && !fafbseg:::valid_id(ids))
    ids <- coconat_banc_ids(ids)
  if(length(ids) > 0) {
    # keep the ids we were given, so that the caller can match them up
    given <- unique(banc_ids(ids, integer64 = FALSE))
    meta <- banc_meta(version = version)
    found <- dplyr::filter(meta, .data$id %in% given)
    # ids for another version, e.g. partners when a version was given for one
    # call. We usually have metadata for that already; if not, ask the server
    for (other in banc_loaded_meta())
      found <- dplyr::bind_rows(
        found, dplyr::filter(other, .data$id %in% setdiff(given, found$id)))
    rest <- setdiff(given, found$id)
    if (length(rest) > 0) {
      rows <- match(banc_ids_at_version(rest, version, must_work = FALSE),
                    meta$id, incomparables = NA)
      extra <- meta[rows[!is.na(rows)], ]
      extra$id <- rest[!is.na(rows)]
      found <- dplyr::bind_rows(found, extra)
    }
    tres <- found[match(intersect(given, found$id), found$id), ]
  } else tres <- banc_meta(ids, version = version)
  tres$side=substr(toupper(tres$side),1,1)
  tres
}

# hidden
coconat_banc_ids <- function(ids=NULL) {
  if(is.null(ids)) return(NULL)
  version <- banc_get_version()
  # extract numeric ids if possible
  ids <- extract_ids(ids)
  if(is.character(ids) && length(ids)==1 && !fafbseg:::valid_id(ids)) {
    # query
    metadf=banc_meta(version = version)
    if(isTRUE(ids=='all')) return(banc_ids(metadf$id, integer64 = F))
    if(isTRUE(ids=='neurons')) {
      ids <- metadf %>%
        dplyr::filter(is.na(class) | class!='glia') %>%
        dplyr::pull(.data$id)
      return(banc_ids(ids, integer64 = F))
    }
    if(isTRUE(substr(ids, 1, 1)=="/"))
      ids=substr(ids, 2, nchar(ids))
    else warning("All BANC queries are regex queries. ",
                 "Use an initial / to suppress this warning!")
    if(!grepl(":", ids)) ids=paste0("type:", ids)
    qsplit=stringr::str_match(ids, pattern = '[/]{0,1}(.+):(.+)')
    field=qsplit[,2]
    value=qsplit[,3]
    if(!field %in% colnames(metadf)) {
      stop("BANC queries only work with these fields: ",
                paste(colnames(metadf)[-1], collapse = ','))
    }
    ids <- metadf %>%
      dplyr::filter(grepl(value, .data[[field]])) %>%
      dplyr::pull(.data$id)
  } else if(length(ids)>0) {
    ids <- banc_ids_at_version(ids, version)
  }
  return(banc_ids(ids, integer64 = F))
}

#' Bring explicit root ids to a materialisation version
#'
#' @details Ids in the metadata for that version are already right, so only the
#'   others are checked on the server. If the metadata is unavailable then they
#'   are all checked.
#' @param must_work Whether ids with no equivalent at that version are an error.
#'   When `FALSE` they become `NA` and there is no message about replaced ids.
#' @return A character vector of the same length as `ids`.
#' @noRd
banc_ids_at_version <- function(ids, version, must_work = TRUE, max_show = 10L) {
  ids <- banc_ids(ids, integer64 = FALSE)
  known <- tryCatch(banc_meta(version = version)$id, error = function(e) NULL)
  check <- !ids %in% known
  if (!any(check)) return(ids)
  new <- ids
  # flywire_latestid() can give "0", NA or an empty element when it finds nothing
  new[check] <- vapply(as.list(banc_latestid(ids[check], version = version)),
                       function(x) if (length(x) == 1) as.character(x) else NA_character_,
                       character(1))
  new[new %in% "0" & !ids %in% "0"] <- NA
  if (!must_work) return(new)
  changed <- which(new != ids)
  failed <- ids[is.na(new)]
  show <- function(x) {
    if (length(x) > max_show)
      x <- c(x[seq_len(max_show)], paste("... and", length(x) - max_show, "more"))
    paste(x, collapse = "\n  ")
  }
  if (length(failed))
    stop("Unable to find these BANC ids at version ", version,
         " (see banc_set_version()):\n  ", show(failed), call. = FALSE)
  if (length(changed))
    message("Replaced ", length(changed), "/", length(ids),
            " BANC ids to match version ", version,
            " (see banc_set_version()):\n  ",
            show(paste(ids[changed], "->", new[changed])))
  new
}

coconat_banc_partners <- function(ids,
                                  partners = c("outputs", "inputs"),
                                  threshold = 1L,
                                  version = NULL,
                                  ...) {
  partners <- match.arg(partners)
  version <- banc_get_version(version)
  given <- unique(banc_ids(extract_ids(ids), integer64 = FALSE))
  ids <- banc_ids_at_version(given, version)
  tres <- banc_partner_summary(unique(ids),
                               partners = partners,
                               threshold = threshold-1L,
                               version = version,
                               ...)
  # nb coconatfly looks after adding metadata; coconat_banc_meta() finds the
  # right rows even if these ids are for a different version
  if (!isTRUE(nrow(tres) > 0) || identical(given, ids)) return(tres)
  # give results for the ids we were given, so that the caller can match them up
  rows <- split(seq_len(nrow(tres)), as.character(tres$query))[ids]
  tres <- tres[unlist(rows), ]
  tres$query <- rep(given, lengths(rows))
  tres
}

#' Use BANC data with coconat for connectivity similarity
#'
#' @description Register the BANC dataset for use with
#'   \href{https://natverse.org/coconatfly}{coconatfly} across dataset
#'   connectome analysis.
#'
#' @details `register_banc_coconat()` registers `bancr`-backed functionality for
#'   use with \href{https://natverse.org/coconatfly}{coconatfly},
#'   \href{https://natverse.org}{natverse} R package providing a consistent
#'   interface to core connectome analysis functions across datasets. This
#'   includes within and between dataset connectivity comparisons using cosine
#'   similarity.
#'
#'   All coconatfly queries use one version of the BANC, by default the public
#'   release (version 888), so ids, metadata and connectivity always match. See
#'   [banc_set_version()] to use a different version.
#'
#'   To use another version for one call, pass e.g. `MoreArgs =
#'   list(banc = list(version = 850))` to `cf_partners()` or
#'   `cf_partner_summary()`. Connections and partner ids are then for that
#'   version, but your query neurons keep the ids you supplied. The first call
#'   for each version takes a minute or so.
#'
#'   You can use root ids from another version. `cf_ids()` replaces them with
#'   their equivalents, with a message. Other functions look up the equivalents
#'   but give results for the ids you supplied.
#'
#' @param showerror Logical: error-out silently or not.
#' @export
#' @family coconatfly
#'
#' @examples
#' \dontrun{
#' library(coconatfly)
#' # once per session
#' register_banc_coconat()
#'
#' # once per session or if you think there have been updates
#' banc_meta_create_cache()
#' # source = "seatable" if you are on the BANC production team and want
#' # the bleeding-edge draft labels (needs BANCTABLE_TOKEN)
#' banc_meta_create_cache(source = "seatable")
#'
#' # examples of within dataset analysis
#' dna02meta <- cf_meta(cf_ids(banc='/DNa02'))
#' cf_partner_summary(dna02meta, partners = 'out', threshold = 10)
#' cf_ids(banc='/type:DNa.+')
#'
#' # an example of across dataset cosine similarity plot
#' cf_cosine_plot(cf_ids('/type:LAL0(08|09|10|42)', datasets = c("banc", "hemibrain")))
#' }
register_banc_coconat <- function(showerror=TRUE){
  if (!requireNamespace("coconatfly", quietly = showerror)) {
    if(!showerror) return(invisible())
    stop("Package 'coconatfly' is required for this function. Install it with:\n  devtools::install_github('natverse/coconatfly')")
  }
  coconat::register_dataset(
    name = 'banc',
    shortname = 'bc',
    namespace = 'coconatfly',
    sex = "F",
    metafun = coconat_banc_meta,
    idfun = coconat_banc_ids,
    partnerfun = coconat_banc_partners
  )
}
