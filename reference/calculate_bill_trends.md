# Calculate Legislative Bill Trends and Metrics

Calculates various trend metrics for legislative bills, including bills
per meeting and bills per day, by joining bill and meeting statistics
across terms.

## Usage

``` r
calculate_bill_trends(stats)
```

## Arguments

- stats:

  A list containing Legislative Yuan statistics with the following
  structure:

  bill\$terms

  :   Data frame containing bill information:

      term

      :   Legislative term number

      count

      :   Number of bills in that term

      start_date, end_date

      :   Optional observation-period dates, as Date, POSIXct, or ISO
          date strings. Both are needed to calculate bills per day.

  meet\$terms

  :   Data frame containing meeting information:

      term

      :   Legislative term number

      count

      :   Number of meetings in that term

      max_meeting_date

      :   Last meeting date of the term

## Value

A data frame containing the following columns:

- term:

  Legislative term number

- bills:

  Total number of bills in term

- meetings:

  Total number of meetings in term

- bills_per_meeting:

  Average number of bills per meeting

- bills_per_day:

  Average number of bills per day

## Details

Daily rates use the inclusive observation period supplied in
`stats$bill$terms$start_date` and `stats$bill$terms$end_date`. They are
`NA` when these dates are unavailable, missing, or reversed.
[`get_tly_stat()`](https://davidycliao.github.io/legisTaiwan/reference/get_tly_stat.md)
does not currently supply a bill observation period, so its daily rates
are `NA`. The last meeting dates of adjacent terms are not used to infer
bill observation periods. Bills per meeting is `NA` when the meeting
count is zero or unavailable.

## Examples

``` r
if (FALSE) { # \dontrun{
# Get statistics and calculate trends
stats <- get_tly_stat()
trends <- calculate_bill_trends(stats)

# View trend analysis
print("Bill processing trends:")
print(trends)

# Analyze specific metrics
print("Average bills per meeting by term:")
print(trends[c("term", "bills_per_meeting")])
} # }
```
