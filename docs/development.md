# Development

## Set up a development host

Run setup from a checkout on Debian 13 (trixie) or Ubuntu 24.04 (noble) on
amd64. Ubuntu 24.04 matches the GitHub Actions runner.

```sh
./scripts/setup.sh
```

Setup installs WineHQ 11.0 and the other system dependencies through APT when
needed, then installs and checks MetaTrader 5 as your regular user. This
requires network access and `sudo` for the APT step, which enables i386 packages
and adds the WineHQ repository. On a managed host, an administrator can run
`./scripts/setup.sh dependencies` as root first. The MT5 installation lives at
`${XDG_DATA_HOME:-$HOME/.local/share}/mt5-bot`. Set `MT5_HOME` in your
environment to use a different directory for setup, build, and test.

## Compile the EA

```sh
make build
```

MetaEditor runs headlessly under Wine in a temporary directory. Compilation
works without a trading account or network access. Each run creates a fresh
directory under `build/` for the `Mt5Bot.ex5` binary, its checksum, compiler
diagnostics, and the Wine version and MT5 binary checksums. To load the EA,
copy the EX5 to `MQL5/Experts/Mt5Bot/` in your MT5 terminal's data folder.

Add shared headers under `MQL5/Include/Mt5Bot/` as the EA grows.

## Run the Strategy Tester

Set `MT5_LOGIN`, `MT5_PASSWORD`, and `MT5_SERVER` in your shell environment
for an MT5 demo account that offers `EURUSD` and its January 2024 history.
Then run the smoke test.

```sh
make test
```

This compiles the checkout and runs the fresh EX5 in the native MT5 Strategy
Tester using EURUSD M1 and one-minute OHLC from January 8 to 9, 2024. The tester
uses the network for demo login and price history. A passing run needs an HTML
report and a successful tester journal entry with generated ticks and bars.
The current EA has no trading logic, so this test checks that the EA runs to
completion. Settings are in [tester.ini](../tests/strategy/tester.ini), and the
report and available journals are saved under `strategy/` in the run directory.
