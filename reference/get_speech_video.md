# The Video Information of Meetings and Committees

Retrieves video records and information of legislative meetings and
committee sessions, including speech segments, meeting details, and
video URLs. Data is available in both JSON and CSV formats from the
historical and current official datasets.

## Usage

``` r
get_speech_video(
  term = NULL,
  session_period = NULL,
  start_date = NULL,
  end_date = NULL,
  verbose = TRUE,
  format = "json"
)
```

## Arguments

- term:

  numeric or NULL. Legislative term number (e.g., 10). Historical
  coverage varies by dataset. Default is NULL.

- session_period:

  numeric or NULL. Session period number (1-8). Default is NULL.

- start_date:

  character. Must be formatted in ROC calendar with forward slashes
  between year, month and day, e.g., "110/10/01".

- end_date:

  character. Must be formatted in ROC calendar with forward slashes
  between year, month and day, e.g., "110/10/30".

- verbose:

  logical. Whether to display download progress and detailed
  information. Default is TRUE.

- format:

  character. Data format to retrieve, either "json" or "csv". Default is
  "json".

## Value

A list containing:

- `title`:

  speech video records

- `query_time`:

  query timestamp

- `retrieved_number`:

  number of videos retrieved

- `term`:

  queried legislative term

- `session_period`:

  queried session period

- `start_date`:

  start date in ROC calendar

- `end_date`:

  end date in ROC calendar

- `format`:

  requested API data format ("json" or "csv")

- `url`:

  retrieved API or official CSV archive URL

- `api_url`:

  original API URL, included only when an archive is used

- `variable_names`:

  variables in the tibble dataframe

- `manual_info`:

  official manual URL

- `data`:

  a tibble dataframe containing:

  `term`

  :   Term number

  `sessionPeriod`

  :   Session period

  `meetingDate`

  :   Meeting date (Gregorian year)

  `meetingTime`

  :   Meeting time

  `meetingTypeName`

  :   Organizing unit

  `meetingName`

  :   Meeting name

  `meetingContent`

  :   Meeting subject

  `legislatorName`

  :   Legislator's name

  `areaName`

  :   Represented area

  `speechStartTime`

  :   Speech start time

  `speechEndTime`

  :   Speech end time

  `speechRecordUrl`

  :   Speech record URL

  `videoLength`

  :   Video length

  `videoUrl`

  :   Video URL

  `selectTerm`

  :   Term/session filtering criteria

## Details

The function retrieves video information from legislative meetings and
committee sessions. Earlier queries use the historical dataset (ID 148);
queries from the 10th term, 5th session onwards use the current dataset
(ID 421). The date parameters must use the ROC calendar format with
forward slashes. Data can be retrieved in either JSON or CSV format.
Explicit term/session filters select the dataset when possible.
Otherwise, dates select the dataset using the start of the 10th term,
5th session (111/02/25, or 2022-02-25). Ranges spanning that boundary
without sufficient term/session filters must be split into two calls at
that date, so no archive is silently omitted. Original date parameters
and returned columns are preserved. When the historical API returns a
genuinely empty result and both term and session are specified, the
function checks the official index for that exact term/session CSV
archive. Archive rows are filtered to the requested inclusive dates. The
requested `format` is retained, `url` identifies the actual CSV, and
`api_url` identifies the empty API query. Archive download, schema, and
date errors are reported explicitly; API failures or malformed responses
do not trigger archive retrieval. Unscoped queries do not download all
historical archives.

## Note

For more details about the data variables and API information, use
`get_variable_info("get_speech_video")` or visit:
<https://data.ly.gov.tw/getds.action?id=148> (historical) or
<https://data.ly.gov.tw/getds.action?id=421> (current). The 10th term
session dates are listed at
<https://npl.ly.gov.tw/do/www/appDate?status=0&expire=10&startYear=0>.

## See also

- `get_variable_info("get_speech_video")`

- Example API URL:
  <https://data.ly.gov.tw/odw/ID421Action.action?term=11&sessionPeriod=2&meetingDateS=113/10/01&meetingDateE=113/10/30&meetingTime=&legislatorName=&fileType=csv>

## Examples

``` r
if (FALSE) { # \dontrun{
# Query video information in JSON format
videos <- get_speech_video(
  term = 11,
  session_period = 2,
  start_date = "113/10/01",
  end_date = "113/10/30"
)

# Query in CSV format
videos_csv <- get_speech_video(
  term = 11,
  session_period = 2,
  start_date = "113/10/01",
  end_date = "113/10/30",
  format = "csv"
)

# Query without specifying term/session
videos <- get_speech_video(
  start_date = "113/10/01",
  end_date = "113/10/30"
)
} # }
```
