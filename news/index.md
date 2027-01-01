# Changelog

## bancr 0.3.8 (development)

- [`banctable_update_rows()`](https://natverse.github.io/bancr/reference/banctable_query.md)
  and
  [`banctable_append_rows()`](https://natverse.github.io/bancr/reference/banctable_query.md)
  now delegate to seatabler’s `seatable_update_rows()` /
  `seatable_append_rows()`, which arrived in seatabler 0.2.0. Names,
  signatures and defaults are unchanged, including
  `append_allowed = FALSE` and `bigdata = FALSE`.
- Multiple-select columns are now detected from the table schema by
  seatabler rather than being comma-split by hand in bancr, so a value
  containing a comma is no longer silently broken into two options.
- New test covering the SeaTable Python path. bancr’s suite previously
  passed even when seatabler could not reach its Python dependencies,
  because nothing exercised that path.
- [`banctable_query()`](https://natverse.github.io/bancr/reference/banctable_query.md)
  now delegates to seatabler’s `seatable_query()`, which applies column
  types from the table schema as of seatabler 0.2.2. Reads are
  unchanged: same columns in the same order, same values, and `status`
  stays character. Five `number` count columns come back as `integer`
  rather than `numeric`, which has no effect on the values.
- bancr now requires seatabler (\>= 0.2.2) for that column coercion.
- [`banc_nuclei()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
  finds nuclei by id whether their ids arrive as integer, double or
  `integer64`, and when one of the soma tables has no match.
  `nucleus_id` is now always `integer64`. Round numbers such as `100000`
  also match.
- `banc_partners(details = TRUE)` sends and matches every synapse id
  exactly, whatever its type.

## bancr 0.3.7 (development)

- coconatfly queries now use one BANC version for ids, metadata and
  connectivity, by default the public release (888). Previously metadata
  was for version 888 but connectivity was for the newest version on the
  server, so many partner queries came back empty. You can still use
  root ids from other versions; they are matched to their equivalents,
  with a message.
- New
  [`banc_set_version()`](https://natverse.github.io/bancr/reference/banc_set_version.md)
  and
  [`banc_get_version()`](https://natverse.github.io/bancr/reference/banc_set_version.md)
  (and the `bancr.version` option) choose the version used by
  coconatfly. Use `banc_set_version("latest")` to follow ongoing
  proofreading. You can also choose a version for one call,
  e.g. `cf_partners(ids, MoreArgs = list(banc = list(version = 850)))`.
- [`banc_meta()`](https://natverse.github.io/bancr/reference/banc_meta.md)
  now returns the version 888 root ids. It used the `root_id` column of
  the release file, which has later edits, so about 10% of typed neurons
  had ids that do not exist at version 888. It also gains a `version`
  argument.
- `banc_meta_create_cache(source = "cave")` works again; it failed with
  “numbers of columns of arguments do not match”. It also now reads live
  annotations from CAVE as documented, rather than the public release
  files.
- bancr now depends on
  [seatabler](https://github.com/flyconnectome/seatabler), the generic
  SeaTable client, and the BANC server configuration lives in one place:
  [`banc_seatable_connection()`](https://natverse.github.io/bancr/reference/banc_seatable_connection.md).
  The `banctable_*` names and signatures are unchanged.
- [`banctable_columns()`](https://natverse.github.io/bancr/reference/banctable_columns.md),
  [`banctable_add_column()`](https://natverse.github.io/bancr/reference/banctable_columns.md),
  [`banctable_add_columns()`](https://natverse.github.io/bancr/reference/banctable_columns.md)
  and
  [`banctable_delete_column()`](https://natverse.github.io/bancr/reference/banctable_columns.md)
  are now exported rather than internal.
- [`banctable_set_token()`](https://natverse.github.io/bancr/reference/banctable_query.md)
  no longer appends a duplicate line to `~/.Renviron`, and correctly
  sets `BANCTABLE_TOKEN` for the current session. It previously set a
  variable called `banctable_TOKEN`, which nothing read.
- [`banctable_move_to_bigdata()`](https://natverse.github.io/bancr/reference/banctable_query.md)
  and `banctable_append_rows(bigdata = TRUE)` now go through seatabler’s
  REST transport rather than their own httr2 pipelines.
- bancr now requires seatabler (\>= 0.2.0). Earlier seatabler releases
  lack the generics the `banctable_*` wrappers call.

## bancr 0.3.6 (development)

- [`banc_read_neuron_meshes()`](https://natverse.github.io/bancr/reference/banc_read_neuron_meshes.md)
  now defaults to `format = "obj"` and emits an explicit error if the
  user requests `format = "ply"` while the suggested `Rvcg` package is
  missing. Previously the `.ply` path could return an empty `neuronlist`
  without warning when `Rvcg` was unavailable. Thanks to
  [@JiajunZhang-neu](https://github.com/JiajunZhang-neu) for the
  diagnosis ([\#17](https://github.com/natverse/bancr/issues/17)).
- New pkgdown article *“Front-leg sensorimotor loops”* under
  `vignettes/articles/` — walks through
  [`banc_codex_annotations()`](https://natverse.github.io/bancr/reference/banc_codex_annotations.md),
  [`banc_partner_summary()`](https://natverse.github.io/bancr/reference/banc_partner_summary.md)
  and
  [`banc_scene()`](https://natverse.github.io/bancr/reference/banc_scene.md)
  to identify single-leg-neuromere intrinsic neurons that close a
  monosynaptic loop between left front-leg sensory and motor neurons,
  then renders the three groups as a coloured public Neuroglancer scene
  and as a 3 × 2 nat.ggplot panel of mesh renderings (one column per
  group, two VNC views). Lives at
  <https://natverse.github.io/bancr/articles/front_leg_sensorimotor.html>
  after the next pkgdown deploy.
- Exported `banc_rotation_matrices` and
  [`banc_shorturl()`](https://natverse.github.io/bancr/reference/banc_shorturl.md)
  so user code (including the new article) can compose multi-panel
  ggplots in canonical BANC views and shorten Neuroglancer URLs via the
  `nglstate` server without dropping into `bancr:::`.
- Updated all in-package BANC paper references to the Nature publication
  (Bates et al. 2026, <doi:10.1038/s41586-026-10735-w>); the bioRxiv
  preprint is retained as a secondary reference. README gains a
  consolidated **Citation** section at the very end explaining that
  users should cite **both** the BANC paper and the package’s
  per-release Zenodo deposit, and adds a prominent hyperlink to the
  Nature paper from the opening BANC description.
- `banc_datastack_name()` now auto-detects whether a user’s CAVE token
  grants access to the production `brain_and_nerve_cord` datastack and
  silently falls back to the read-only public
  `brain_and_nerve_cord_public` for the session if it does not (with a
  one-shot warning). `options(bancr.datastack=)` overrides the
  auto-selection.

## bancr 0.3.2

- CAVE-table accessors now default to a public GCS snapshot
  (`neuron_annotations/v888/*.parquet`). Each of
  [`banc_cell_info()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md),
  [`banc_codex_annotations()`](https://natverse.github.io/bancr/reference/banc_codex_annotations.md),
  [`banc_nuclei()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md),
  [`banc_backbone_proofread()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md),
  [`banc_proofreading_notes()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md),
  [`banc_neck_connective_neurons()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
  and
  [`banc_peripheral_nerves()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
  gains:

  - `source = c("gcs", "cave")` — default `"gcs"`. Reads the v888
    parquet snapshot under
    `gs://lee-lab_brain-and-nerve-cord-fly-connectome/neuron_annotations/v888/`
    (cached locally; no BANC authentication required).
  - `fallback = TRUE` — on primary-source failure, automatically retry
    against the other source with a warning. Pass `fallback = FALSE` to
    surface the original error instead.
  - [`banc_cell_info()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
    and
    [`banc_proofreading_notes()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
    now actually honour the `rootids` argument (previously declared but
    unused); filter applies in both GCS and CAVE branches.

- On first call with a given source, the function emits a one-shot
  message describing where data is coming from and how to switch.
  Subsequent calls in the same session are silent (rlang’s
  `.frequency = "once"` mechanism).

- Three new GCS-only accessors:

  - [`banc_metrics()`](https://natverse.github.io/bancr/reference/banc_metrics.md)
    — per-neuron cable / volume / synapse-count metrics from
    `compiled_data/banc_888/banc_888_metrics.feather` (~7.5 MB).
  - `banc_edgelist_split(version = c("v2", "v3", "legacy"))` —
    compartment-resolved edgelist (axon / dendrite / etc.) from
    `compiled_data/banc_888/banc_888_edgelist_split_<version>.feather`.
  - `banc_synapses_enriched(version = c("v2", "v3"))` — lazy
    [`arrow::open_dataset()`](https://arrow.apache.org/docs/r/reference/open_dataset.html)
    handle over the per-synapse enriched parquet (~9.6 GB v2 / ~15 GB
    v3). Apply
    [`dplyr::filter()`](https://dplyr.tidyverse.org/reference/filter.html)
    and
    [`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html)
    to get a data frame.

- `safe_raw2nm_position()` now accepts either the character form
  returned by CAVE or the arrow `list<integer>` form returned by
  [`arrow::read_parquet()`](https://arrow.apache.org/docs/r/reference/read_parquet.html)
  on the GCS snapshots, so the GCS and CAVE branches share the same
  post-processing path.

- New internal helpers in `R/gcs_sources.R` (`banc_source_announce()`,
  `banc_with_fallback()`, `banc_gcs_annotation_parquet()`) and a
  `banc_gcs_compiled_path()` factored out from
  `banc_gcs_compiled_feather()` so lazy parquet consumers (like
  [`banc_synapses_enriched()`](https://natverse.github.io/bancr/reference/banc_synapses_enriched.md))
  can share the cached download path.

- [`banc_edgelist()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
  now defaults to `source = "gcs"`, reading the pre-computed
  `compiled_data/banc_888/banc_888_edgelist_simple_<version>.feather`
  from the public bucket (no auth needed; ~285 MB for v2, ~336 MB for
  v3, cached locally). New `version = c("v2", "v3")` argument selects
  paper-version synapses (`v2`, default) vs the updated `synapses_v3`
  edgelist. `source = "cave"` preserves the previous CAVE materialised
  view query for callers who need live data; the auto-derived view name
  is
  `synapses_<version>_backbone_proofread_and_peripheral_nerves_counts`,
  overridable via `edgelist_view`. Returned schema follows the source:
  `pre, post, count, norm, post_count, pre_count` from GCS;
  `pre_pt_root_id, post_pt_root_id, n` from CAVE.

- [`banc_meta_create_cache()`](https://natverse.github.io/bancr/reference/banc_meta_create_cache.md)
  now defaults to `source = "gcs"`, reading the public compiled meta
  feather at
  `gs://lee-lab_brain-and-nerve-cord-fly-connectome/compiled_data/banc_888/banc_888_meta.feather`.
  This needs no BANC authentication and avoids the slow CAVE union of
  [`banc_cell_info()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md) +
  [`banc_codex_annotations()`](https://natverse.github.io/bancr/reference/banc_codex_annotations.md).

  - `source = "cave"` keeps the previous CAVE-derived behaviour for
    callers who need labels fresher than the GCS snapshot.
  - `source = "seatable"` reads the draft `banc_meta` SeaTable and is
    restricted to the BANC production team. The dead SQL bug in this
    branch (renaming `super_class` despite never selecting it) is fixed.
  - The `use_seatable` argument is kept as a deprecated alias.

- [`franken_meta()`](https://natverse.github.io/bancr/reference/banctable_query.md)
  likewise defaults to `source = "gcs"`, reading per-dataset compiled
  feathers from `compiled_data/<slug>/<slug>_meta.feather` (`fafb_783`,
  `manc_121`, `hemibrain_121`, `malecns_09`). `source = "seatable"`
  (formerly the `"split"` default) and `source = "legacy"` remain for
  production-team callers.

- New internal helper `banc_gcs_meta_feather()` (downloads + caches a
  compiled meta feather under `tools::R_user_dir("bancr", "cache")`).
  Adds a soft dependency on the `arrow` package, already in `Suggests`.

- README: new “Getting BANC meta data” section advertising the GCS
  feather as the main route for almost all users, and clarifying that
  the `banctable_*` family is for the BANC production team only.

## bancr 0.3.1

- Repository moved from `flyconnectome/bancr` to `natverse/bancr`. The
  old URL continues to redirect, but please update local clones with
  `git remote set-url origin git@github.com:natverse/bancr.git` and any
  `Remotes:` lines in downstream packages.
- [`banc_all_synapses()`](https://natverse.github.io/bancr/reference/banc_all_synapses.md)
  retargeted to
  `gs://lee-lab_brain-and-nerve-cord-fly-connectome/neuron_connectivity/v888/`
  with a new `version` argument (defaults to `"v2"`; `"v1"` is
  deprecated, `"v3"` is in testing). The dead `rawcoords` and `min_size`
  arguments have been dropped and the help page now documents each
  version’s CAVE coordinate space.
- New `inst/CITATION` with the BANC paper (Bates et al. 2025, bioRxiv
  2025.07.31.667571) and the natverse paper.
- `License` field updated to `GPL (>= 3)` via
  [`usethis::use_gpl3_license()`](https://usethis.r-lib.org/reference/licenses.html).

## bancr 0.3.0

- new
  [`banc_lm_scene()`](https://natverse.github.io/bancr/reference/banc_lm_scene.md)
  for overlaying precomputed light-microscopy image layers on top of a
  public BANC Neuroglancer scene, with optional shortened-URL POST to
  `nglstate/api/v1/post`.
- new
  [`banc_influence()`](https://natverse.github.io/bancr/reference/banc_influence.md)
  family (`banc_influence_arrow`, `banc_influence_duckdb`,
  `banc_influence_path`) for connectome influence scoring against
  parquet snapshots in GCS.
- read from BANC `synapses_v3`; with `details = TRUE`, `banc_synapses()`
  now returns neurotransmitter prediction scores.
- [`bancsee()`](https://natverse.github.io/bancr/reference/bancsee.md)
  gains a `clean_segments` option and surfaces NBLAST scores alongside
  synapse data; assorted scene-building fixes.
- read NBLAST match CAVE tables via
  [`banc_nblast_matches()`](https://natverse.github.io/bancr/reference/banc_nblast_matches.md).
- fix a Linux PATH_MAX crash in the Neuroglancer URL encoder when the
  scene JSON is long.
- internal: rework CI to use system Python via `actions/setup-python`
  (the reticulate miniconda env no longer ships pip), and clean up
  `R CMD check` Rd cross-reference / `\usage` warnings.

**Full Changelog**:
<https://github.com/flyconnectome/bancr/compare/v0.2.1>…v0.3.0

## bancr 0.2.1

- fixes for
  [`bancr::register_banc_coconat()`](https://natverse.github.io/bancr/reference/register_banc_coconat.md)
  so that coconatfly can use new banc dataset.

**Full Changelog**:
<https://github.com/flyconnectome/bancr/compare/v0.2.0>…v0.2.1

## bancr 0.2.0

- first tagged release after BANC preprint

**Full Changelog**:
<https://github.com/flyconnectome/bancr/commits/v0.2.0>
