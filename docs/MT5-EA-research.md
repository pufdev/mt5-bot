# MT5 Expert Advisor repositories and CI

Reviewed November 29, 2026.

For a new MT5-only EA, start with Leviathan’s layout. For the Linux runner, study how EA31337 provisions Wine and launches the Strategy Tester, then use the report-handling code in mt5-backtesting-lab as a second reference. The closest public CI precedent is EA31337’s passing Ubuntu MT5 job. It downloads an existing `.ex5`. This project compiles its own EA from the checkout and feeds that fresh binary to the Strategy Tester. [Leviathan MQL5 tree](https://github.com/santiquiroz/leviathan/tree/master/mql5) · [EA31337 MT5 CI job](https://github.com/EA31337/ansible-role-mt-runner/actions/runs/35081241473/job/104745484063) · [mt5-backtesting-lab](https://github.com/MT5-Automation-Labs/mt5-backtesting-lab)

## Expert Advisor project structure

| Repository | License | What to inspect |
| --- | --- | --- |
| [santiquiroz/leviathan](https://github.com/santiquiroz/leviathan) | MIT | A native MQL5 EA with one `.mq5` entry point and separate `.mqh` modules for signals, risk, execution, and other concerns. It also has a Python reference backtester, sample data, and a Python test job. [MQL5 layout](https://github.com/santiquiroz/leviathan/tree/master/mql5) · [Python CI](https://github.com/santiquiroz/leviathan/blob/master/.github/workflows/ci.yml) |
| [EarnForex/PositionSizer](https://github.com/EarnForex/PositionSizer) | Apache-2.0 | An alternative layout with the entry point, headers, resources, and translations together under one EA directory. The source tree mirrors the install location. [MT5 EA tree](https://github.com/EarnForex/PositionSizer/tree/master/MQL5/Experts/Position%20Sizer) |
| [EA31337/EA31337](https://github.com/EA31337/EA31337) | GPL-3.0 | A larger multi-strategy system with separate framework, strategy, and indicator dependencies. The build workflow shows recursive submodule checkout, compilation, and artifact upload. [Submodules](https://github.com/EA31337/EA31337/blob/master/.gitmodules) · [Build workflow](https://github.com/EA31337/EA31337/blob/master/.github/workflows/compile.yml) |

## Testing and runner references

| Repository | License | What to inspect |
| --- | --- | --- |
| [nschlimm/MQL5Unit](https://github.com/nschlimm/MQL5Unit) | MIT | Native MQL5 assertions and test suites with setup and teardown. Use the example to see how to test EA logic independently of a profitability report. [Example suite](https://github.com/nschlimm/MQL5Unit/blob/main/SimpleTestSuite.mq5) |
| [EA31337/ansible-role-mt-runner](https://github.com/EA31337/ansible-role-mt-runner) | GPL-3.0 | Strongest CI precedent. A GitHub-hosted Ubuntu job ran the Docker-backed `mt5-ea` scenario successfully. The scenario downloads a release EA and sets a fixed EURUSD test window. The role launches the terminal under Wine with Xvfb, checks logs, and parses the tester report. [Passing job](https://github.com/EA31337/ansible-role-mt-runner/actions/runs/35081241473/job/104745484063) · [Scenario](https://github.com/EA31337/ansible-role-mt-runner/blob/a38a955437e95148d6312454a6848e4b368fd0fb/molecule/mt5-ea/converge.yml) · [Runner code](https://github.com/EA31337/ansible-role-mt-runner/blob/a38a955437e95148d6312454a6848e4b368fd0fb/tasks/main.yml#L140-L298) |
| [MT5-Automation-Labs/mt5-backtesting-lab](https://github.com/MT5-Automation-Labs/mt5-backtesting-lab) | MIT | A Wine workflow that compiles source, clears relevant tester caches, launches MT5, and parses trade reports. The repo’s regular Rust CI tests fixtures. Its MT5 integration scripts live under `tests/manual/`. [Troubleshooting](https://github.com/MT5-Automation-Labs/mt5-backtesting-lab/blob/main/docs/TROUBLESHOOTING.md) · [Manual tests](https://github.com/MT5-Automation-Labs/mt5-backtesting-lab/tree/main/tests/manual) |
| [marketcalls/meta-docker](https://github.com/marketcalls/meta-docker) | MIT | The closest Dockerfile starting point. It sets up Debian, WineHQ, Xvfb, and an unprivileged user. Its startup script installs MT5 on first boot using `/auto`. The VNC and API bridge are desktop and integration features. [Dockerfile](https://github.com/marketcalls/meta-docker/blob/main/docker/Dockerfile) · [Startup script](https://github.com/marketcalls/meta-docker/blob/main/docker/start.sh) |
| [davalillo/mt5-docker](https://github.com/davalillo/mt5-docker) | MIT | An alternative provisioning pattern. Generate a Wine prefix with MT5 installed, then copy it into the image. The project’s prefix-generation script includes a GUI installation step. [Dockerfile](https://github.com/davalillo/mt5-docker/blob/main/Dockerfile) · [Prefix generator](https://github.com/davalillo/mt5-docker/blob/main/scripts/generate-prefix.sh) |
| [FX31337/MQL-Compile-Action](https://github.com/FX31337/MQL-Compile-Action) | MIT | Useful for studying compiler invocation and log handling. Its example workflow provisions MetaTrader separately, and the latest public run of that workflow I checked failed. [Example workflow](https://github.com/FX31337/MQL-Compile-Action/blob/master/.github/workflows/action.yml) · [Run](https://github.com/FX31337/MQL-Compile-Action/actions/runs/34752593740) |
| [EA31337/EA-Tester](https://github.com/EA31337/EA-Tester) | MIT | Useful for Docker backtest orchestration. The sample `mt5-tester.ini` covers MT5, while the repository’s `Tests-MQL` workflow exercises MT4. [MT5 configuration](https://github.com/EA31337/EA-Tester/blob/master/conf/mt5-tester.ini) · [MQL test jobs](https://github.com/EA31337/EA-Tester/blob/master/.github/workflows/tests-mql.yml) |

Two other repositories are worth reading for specific details. **FX31337/MQL-Tester-Action** has a dedicated Ubuntu MT5 job, whose latest public run I checked failed. **YEBICHU/metatrader5-compiler** shows Alpine, Wine, and Xvfb compiling MQL5, then explicitly removes the trading terminal from its compiler image. GitHub’s license endpoint returned no license for the YEBICHU repository, so treat it as a public reference when evaluating reuse. [MT5 job result](https://github.com/FX31337/MQL-Tester-Action/actions/runs/25774399758/job/75703945602) · [YEBICHU Dockerfile](https://github.com/YEBICHU/metatrader5-compiler/blob/master/Development/Dockerfile)

## Project layout and CI

```text
MQL5/
  Experts/Mt5Bot/Mt5Bot.mq5
tests/
  strategy/tester.ini
scripts/
.github/workflows/mt5.yml
```

Keep the EA event handlers in the entry point. Add headers under `MQL5/Include/Mt5Bot/` as the strategy, risk, and order execution modules grow. The build stages the project's `MQL5/` tree with the standard library in a temporary portable MT5 directory. [Leviathan layout](https://github.com/santiquiroz/leviathan/tree/master/mql5) · [MetaTrader data and startup configuration](https://www.metatrader5.com/en/terminal/help/start_advanced/start)

Development on Linux and GitHub Actions on Ubuntu 24.04 call the same setup script and run Wine directly. CI caches the verified MT5 binaries and standard headers between runs. The compile check requires a fresh EX5 and a zero-error MetaEditor log. The Strategy Tester smoke test on `main` uses a demo account and fixed EURUSD M1 dates. Success requires generated ticks and bars, a passing tester journal entry, and an HTML report. [Project setup and checks](development.md) · [GitHub Actions](ci.md) · [MetaEditor command line](https://www.metatrader5.com/en/metaeditor/help/beginning/integration_ide) · [Tester modes](https://www.metatrader5.com/en/terminal/help/algotrading/testing)

The smoke test uses broker-provided history. MT5 custom symbols with imported bars or ticks are a candidate for regression tests that require fixed market data. [Custom tick history](https://www.mql5.com/en/docs/customsymbols/customticksreplace)
