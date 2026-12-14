test_that("bill_to_network errors when required columns are missing", {
  bad_df <- data.frame(billTitle = c("a", "b"), stringsAsFactors = FALSE)
  expect_error(bill_to_network(bad_df),
               "The data frame must contain at least one of the 'billProposer' or 'billCosignatory' columns")
})

test_that("bill_to_network returns the expected structure", {
  result <- bill_to_network(sample_bills, verbose = FALSE)

  expect_type(result, "list")
  expect_named(result, c("nodes", "links", "named_links", "cooc_matrix",
                          "full_graph", "igraph", "all_nodes"))

  expect_s3_class(result$nodes, "data.frame")
  expect_s3_class(result$all_nodes, "data.frame")
  expect_true(all(c("name", "connections", "total_cooc",
                     "degree_cent", "betweenness_cent",
                     "eigenvector_cent", "importance") %in% colnames(result$all_nodes)))

  expect_true(is.matrix(result$cooc_matrix))
  expect_equal(nrow(result$cooc_matrix), ncol(result$cooc_matrix))

  expect_s3_class(result$full_graph, "igraph")
  expect_s3_class(result$igraph, "igraph")
})

test_that("bill_to_network respects top_n", {
  result <- bill_to_network(sample_bills, top_n = 2, verbose = FALSE)
  expect_lte(nrow(result$nodes), 2)
  expect_equal(nrow(result$all_nodes), 3)
})

test_that("bill_to_network use_all returns every legislator", {
  result <- bill_to_network(sample_bills, use_all = TRUE, verbose = FALSE)
  expect_equal(nrow(result$nodes), nrow(result$all_nodes))
  expect_equal(igraph::vcount(result$igraph), nrow(result$all_nodes))
})

test_that("bill_to_network uses collaboration strength as inverse distance", {
  bills <- data.frame(billProposer = c(rep("A;B", 10), rep("B;C", 10), "A;C"))
  result <- bill_to_network(bills, use_all = TRUE, verbose = FALSE)
  centrality <- result$all_nodes$betweenness_cent
  names(centrality) <- result$all_nodes$name

  # The strong A-B-C path is shorter than the weak direct A-C collaboration.
  expect_equal(centrality[c("A", "B", "C")], c(A = 0, B = 1, C = 0))
  expect_equal(result$cooc_matrix["A", "B"], 10)
  expect_equal(result$cooc_matrix["A", "C"], 1)
  expect_equal(result$all_nodes$name[which.max(result$all_nodes$importance)], "B")
})

test_that("bill_to_network returns empty graphs for empty or absent participants", {
  inputs <- list(
    data.frame(billProposer = character()),
    data.frame(billProposer = c(NA_character_, "", " ; ")),
    data.frame(billCosignatory = c(NA_character_, ""))
  )
  for (bills in inputs) {
    for (use_all in c(FALSE, TRUE)) {
      result <- bill_to_network(bills, use_all = use_all, verbose = FALSE)
      expect_equal(igraph::vcount(result$full_graph), 0)
      expect_equal(igraph::vcount(result$igraph), 0)
      expect_equal(dim(result$cooc_matrix), c(0L, 0L))
      expect_equal(nrow(result$nodes), 0)
      expect_equal(nrow(result$named_links), 0)
      expect_named(result$links, c("source", "target", "value"))
    }
  }
})

test_that("bill_to_network defines finite centrality for one or two legislators", {
  single <- bill_to_network(data.frame(billProposer = "A"), verbose = FALSE)
  expect_equal(single$all_nodes$degree_cent, 0)
  expect_equal(single$all_nodes$betweenness_cent, 0)
  expect_equal(single$all_nodes$eigenvector_cent, 0)
  expect_equal(single$all_nodes$importance, 0)
  expect_equal(igraph::vcount(single$igraph), 1)

  pair <- bill_to_network(data.frame(billProposer = "A;B"), verbose = FALSE)
  expect_equal(pair$all_nodes$degree_cent, c(1, 1))
  expect_equal(pair$all_nodes$betweenness_cent, c(0, 0))
  expect_equal(pair$all_nodes$importance, c(0.7, 0.7), tolerance = 1e-8)

  isolated <- bill_to_network(data.frame(billProposer = c("A", "B", "C")), verbose = FALSE)
  expect_equal(isolated$all_nodes$importance, c(0, 0, 0))
})

test_that("bill_to_network validates top_n before selecting nodes", {
  for (top_n in list(0, -1, 1.5, NA_real_, Inf, numeric(), c(1, 2), "2")) {
    expect_error(bill_to_network(sample_bills, top_n = top_n, verbose = FALSE),
                 "top_n must be a positive integer")
  }
})
