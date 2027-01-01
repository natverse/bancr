# test_that("banc_partner_summary works", {
#   expect_s3_class(banc_partner_summary(banc_latestid("648518346494405175"), partners = 'outputs'),
#                   "data.frame")
# })

test_that("synapse details are matched to round ids of any type", {
  skip_if_not(reticulate::py_module_available("pandas"))
  # a CAVE client that only knows about two synapses, one of them round
  py <- reticulate::py_run_string(local = TRUE, convert = FALSE, "
import pandas as pd
from types import SimpleNamespace as NS
sent = []
def query_table(table, filter_in_dict, sent=sent, pd=pd):
    sent.append(list(filter_in_dict['target_id']))
    return pd.DataFrame({'target_id': [100000, 3000000000], 'value': [0.25, 0.75],
                         'tag': ['gaba', 'glutamate']})
fcc = NS(materialize=NS(query_table=query_table))
")
  fcc <- py$fcc
  for (ids in list(c(3e9, 100000), bit64::as.integer64(c("3000000000", "100000")))) {
    df <- data.frame(id = ids, size = 1:2)
    v3 <- .banc_attach_v3_scores(df, fcc)
    v2 <- .banc_attach_v2_nt(df, fcc)
    for (res in list(v2, v3)) {
      expect_equal(nrow(res), 2L)
      expect_identical(class(res$id), class(ids))
    }
    ix <- match(1:2, v3$size)
    expect_identical(v3$mean_score[ix], c(0.75, 0.25))
    expect_identical(v3$median_score[ix], c(0.75, 0.25))
    ix <- match(1:2, v2$size)
    expect_identical(v2$neurotransmitter_predicted[ix], c("glutamate", "gaba"))
  }
  sent <- reticulate::py_to_r(py$sent)
  expect_true(all(vapply(sent, identical, NA, c("3000000000", "100000"))))
})
