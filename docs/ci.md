# GitHub Actions

The [MT5 workflow](../.github/workflows/mt5.yml) runs the same setup and Make
commands directly on GitHub's Ubuntu 24.04 runner. APT supplies the runner's
system dependencies, including the pinned WineHQ release. The Actions cache
stores the installed MT5 binaries and standard headers. Setup verifies the
restored files before compiling. Runs on `main` populate the cache for reuse
by later runs, including pull requests. Changes to the setup or checksum
files create a new cache key.

The shared installer verifies the MT5 binaries against one complete checksum
manifest for build 6361, either [tagged](../scripts/mt5.sha256) or
[untagged](../scripts/mt5-untagged.sha256). The two variants differ in data
appended to the executable certificate table. Setup also checks the standard
headers against a pinned checksum. MetaQuotes serves its current release
through a web installer. If the release changes and the cache needs rebuilding,
setup fails until the new toolchain is verified and the checksums are updated.

Add Actions secrets named `MT5_LOGIN`, `MT5_PASSWORD`, and `MT5_SERVER` to enable
the Strategy Tester on `main`. If all three secrets are absent, the workflow
logs a skip notice and still checks compilation. Partial configuration fails
the tester step. Pull requests run the compile check. The **Compile EA** job
uploads the available files under `build/`, including logs from failed runs.
