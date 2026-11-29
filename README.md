# MT5 Bot

A native MQL5 Expert Advisor. The entry point is
[`MQL5/Experts/Mt5Bot/Mt5Bot.mq5`](MQL5/Experts/Mt5Bot/Mt5Bot.mq5).
The starter EA has an empty `OnTick` handler. Add shared headers under
`MQL5/Include/Mt5Bot/` as the EA grows.

## Build on Linux

Install Docker with access to its daemon and GNU Make on an x86-64 Linux
machine. Edit the MQL5 files in your usual editor and run the build from the
repository root.

```sh
make build
```

The first build downloads MetaTrader 5 from MetaQuotes and installs it under
Wine 11. Docker caches the compiler and MQL5 standard library for later builds.
Compilation runs headlessly against a read-only mount of your source and
works without network access or a trading account. The command prints a
new output directory under `build/` for each run.

- `Mt5Bot.ex5` and `SHA256SUMS` are produced on success. Copy the EA to
  `MQL5/Experts/Mt5Bot/` in your MT5 terminal's data folder to load it.
- `compile.log` contains MetaEditor diagnostics when available.
  `metaeditor-output.log` contains Wine and launcher output.
- `toolchain.txt` records the Wine version and compiler checksum. A clean
  image build fetches the version currently served by the MetaQuotes installer.

## GitHub Actions

The [MT5 workflow](.github/workflows/mt5.yml) runs `make build` on pull requests
and pushes to `main`. The **Compile EA** check requires MetaEditor to report
zero errors and produce a fresh EX5. Available build output is uploaded even
when compilation fails. Image provisioning errors appear in the job log.

To require a passing compile before merge, select **Compile EA** as a
required status check in the GitHub ruleset for `main`.

The local research notes in `MT5-EA-research.md` cover the Strategy Tester
setup for the later backtest and regression-testing milestone.
