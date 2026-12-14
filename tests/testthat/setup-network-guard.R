# Setup runs after testthat's suite teardown scope exists, including test_local().
local_ly_network_guard(.env = testthat::teardown_env())
