# Set or get the default BANC version

`banc_set_version()` sets the default CAVE materialisation version for
the BANC. `banc_get_version()` tells you what it is. At present this is
only used for [coconatfly](https://natverse.org/coconatfly) queries.

## Usage

``` r
banc_set_version(version = NULL)

banc_get_version(version = NULL)
```

## Arguments

- version:

  A materialisation version number or `"latest"` for the newest version
  on the server. The default of `NULL` goes back to the public release
  for `banc_set_version()` and means the version currently set for
  `banc_get_version()`.

## Value

`banc_get_version()` returns an integer. `banc_set_version()` invisibly
returns the previous value of the `bancr.version` option, in the form
expected by [`options()`](https://rdrr.io/r/base/options.html).

## Details

The default is version 888, the public release, so that ids, metadata
and connectivity all refer to the same segmentation and results do not
change from day to day. Set the `bancr.version` option, e.g. in your
`.Rprofile`, to change the default for every session.

With any other version, metadata is mapped to that version using
supervoxel ids. This takes a minute or so the first time. `"latest"`
follows ongoing proofreading, but the version changes daily and most are
only kept for a few days.

Other bancr functions, such as
[`banc_partner_summary()`](https://natverse.github.io/bancr/reference/banc_partner_summary.md),
do not use this setting yet; use their `version` argument.
[`banc_version()`](https://natverse.github.io/bancr/reference/banc_cave_tables.md)
always gives the newest version on the server, whatever is set here.

## See also

[`register_banc_coconat()`](https://natverse.github.io/bancr/reference/register_banc_coconat.md)

Other coconatfly:
[`banc_meta_create_cache()`](https://natverse.github.io/bancr/reference/banc_meta_create_cache.md),
[`register_banc_coconat()`](https://natverse.github.io/bancr/reference/register_banc_coconat.md)

## Examples

``` r
banc_get_version()
#> [1] 888
if (FALSE) { # \dontrun{
# the newest version on the server, the same as banc_version()
banc_get_version("latest")

# follow ongoing proofreading in this session
banc_set_version("latest")
# go back to the public release
banc_set_version()
} # }
```
