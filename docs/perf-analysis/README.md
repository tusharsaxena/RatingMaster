# Perf analysis — Ka0s Rating Master

The standing store of **in-game** performance captures (performance-§8). Each capture is a frozen
bundle `docs/perf-analysis/<YYYYMMDD-HHMMSS>/`, stamped in local time from the record's own
timestamp, holding three artifacts:

- `report.md`: the report the player copied out of the client after `/rtm perf finish`;
- `dump.json`: the verbatim one-line JSON capture from the same run (`RatingMasterPerfDB`; schema:
  LibKa0s-Perf-1.0's capture contract, `docs/api/Perf` in the LibKa0s repo);
- `ANALYSIS.md`: the write-up.

Bundles are produced by `/dev-copilot:wow-perf-analysis` from a real client paste, never assembled
from the offline scenarios or the source, and never edited after they are written. Offline runs live
in [`docs/automated-tests/`](../automated-tests/README.md) (automated-tests-§7).

## Taking a capture

In game: `/rtm perf` shows the steps; start, play the scenario, then `/rtm perf finish` and copy the
report and the dump out of the panel.

## Capture index

No capture has been taken yet.

| Stamp | Addon version | Label | What it measured | Bundle |
|---|---|---|---|---|
