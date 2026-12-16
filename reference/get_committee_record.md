# The Records of Reviewed Items in the Committees

The Records of Reviewed Items in the Committees

## Usage

``` r
get_committee_record(term = 10, session_period = NULL, verbose = TRUE)
```

## Arguments

- term:

  numeric or NULL. Data is available from the 10th term. The default is
  set to 10. Provides agenda items reviewed in committee meetings (from
  the 10th term, 1st session onwards).

- session_period:

  integer, numeric or NULL.
  [`review_session_info()`](https://davidycliao.github.io/legisTaiwan/reference/review_session_info.md)
  provides each session period's available options based on the Minguo
  (Taiwan) calendar.

- verbose:

  logical. This indicates whether `get_committee_record` should print a
  detailed output during data retrieval. Default is TRUE.

## Value

A list containing:

- `title`:

  Records of agenda items reviewed in committees

- `query_time`:

  Time of query

- `retrieved_number`:

  Total number of observations

- `retrieved_term`:

  Queried term

- `url`:

  Actual JSON or official CSV data source

- `api_url`:

  Original JSON query, included only when an archive was used

- `variable_names`:

  Variables of the tibble dataframe

- `manual_info`:

  Official manual, <https://data.ly.gov.tw/getds.action?id=46>; or use
  get_variable_info("get_committee_record")

- `data`:

  A tibble dataframe with variables:

  `term`

  :   Term number

  `sessionPeriod`

  :   Session

  `meetingNo`

  :   Meeting number

  `billNo`

  :   Bill number

  `billName`

  :   Bill name

  `docUrl`

  :   Related document URL

  `selectTerm`

  :   Term selection filter

## Details

`get_committee_record` provides a list which includes `title`,
`query_time`, `retrieved_number`, `retrieved_term`, `url`,
`variable_names`, `manual_info`, and `data`. When the JSON endpoint
returns an empty array and one term and session are explicitly
specified, the function checks the official dataset's usage page for
that exact CSV archive. It does not guess download URLs or combine
multipart archives. The archive is checked for schema, parsing and scope
errors. `url` identifies the actual data source; `api_url` is included
only when an archive was used, preserving the original JSON query as
provenance.

## Note

To access the user manual and more information about the data frame's
variables, please refer to `get_variable_info("get_committee_record")`
or check the API manual at <https://data.ly.gov.tw/getds.action?id=46>.
This provides agenda items reviewed in committee meetings (from the 10th
term, 1st session onwards).

## See also

`get_variable_info("get_committee_record")`,
[`review_session_info()`](https://davidycliao.github.io/legisTaiwan/reference/review_session_info.md)

## Author

David Yen-Chieh Liao

## Examples

``` r
if (FALSE) { # \dontrun{
## Query the committee record by term and session period.
get_committee_record(term = 10, session_period = 1)
} # }
```
