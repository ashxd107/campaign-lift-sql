# Did the ads work? Campaign lift analysis on 14 million users (SQL)

An automated SQL pipeline that loads a real advertising experiment, checks the data, measures what the ads caused,
and writes an Excel dashboard. Personal project, built with Claude Code.

**Data:** [Criteo Uplift Prediction Dataset v2.1](https://huggingface.co/datasets/criteo/criteo-uplift), 13,979,592 users, for non-commercial use.
85% were in the advertised group and 15% were held back. User features are anonymised.
**Tools:** DuckDB SQL, Python (runs the pipeline), Excel.

## Findings
1. **The ads worked, but less than the raw numbers say.** Raw lift in visits was 1.03 points. The groups were not identical
   before the campaign, so I compared similar users: the lift is **0.75 points** (18% more visits, 38% more conversions).
   The raw number was 39% too high.
2. **The common shortcut is badly wrong.** Comparing people who saw the ad with people who did not overstates the
   effect on conversions by **2.3x**, because who sees an ad is not random.
3. **10% of users give 80% of the extra visits.** Users were ranked on half the data and checked on the other half.
   Recommendation: test spending on this group first.

## Pipeline
load -> 4 data quality checks (stops on failure) -> group similar users -> 7 SQL analyses -> Excel dashboard with chart

## Limits
- Features are anonymised, so the best group cannot be described in business terms.
- Matching only corrects for differences the features capture. A finer version (3,601 groups instead of 220) gave 0.74 points.
- There is no cost or revenue data, so this measures extra visits and conversions, not profit.

## Run it
```
pip install duckdb openpyxl
python run.py
```
Save `criteo-research-uplift-v2.1.csv.gz` as `data/criteo.csv.gz` first. The first run takes about 3 minutes, later runs under 1.
