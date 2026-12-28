# Query cached BANC meta data

Returns results from the in-memory cache, filtered by `ids` if given.
Cache must be created first using
[`banc_meta_create_cache()`](https://natverse.github.io/bancr/reference/banc_meta_create_cache.md).

## Usage

``` r
banc_meta(ids = NULL, version = NULL)
```

## Arguments

- ids:

  Vector of neuron/root IDs to select, or `NULL` for all.

- version:

  Optional materialisation version. When given, ids in the metadata are
  mapped to that version. The default of `NULL` leaves them as they are
  in the cache.

## Value

tibble/data.frame, possibly filtered by ids.

## Details

`banc_meta()` never queries databases directly. If `ids` are given,
filters the meta table by root_id.

With the default `source = "gcs"` cache, ids are those of the public
release (version 888).

## See also

[`banc_meta_create_cache()`](https://natverse.github.io/bancr/reference/banc_meta_create_cache.md)

## Examples

``` r
if (FALSE) { # \dontrun{
banc_meta_create_cache() # build the cache
all_meta <- banc_meta()  # retrieve all
} # }
```
