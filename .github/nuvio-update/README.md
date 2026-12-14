# Patched tvOS releases

The workflow on `main` checks published GitHub releases in `bobsupra/NuvioTVOS` each hour at minute 23 UTC. The feed starts at 3.5.8, the first upstream release after the existing patched 3.5.7 checkout. It applies the numbered patches to the exact upstream tag. Conflicts fail the candidate and appear in the Actions log.

The build runs the tvOS unit suite, including last-source reuse tests, and dedicated Hebrew remote UI tests on an Apple TV simulator. The UI tests cover Home, the sidebar, Details, and both Search layouts. The smoke tests use the guest catalog and need working catalog/search services. Profiles, plugin-specific screens, IPTV and physical-device playback require their own fixtures to be exercised.

The package uses the existing unsigned build script and checks the original app and Top Shelf bundle IDs. TVSign applies its Apple signing credentials when installing. An in-place upgrade requires the same effective bundle ID and Apple team as the installed copy. Keep the existing TVSign app entry and signing configuration when switching its source. Set the repository to `https://github.com/yagelnissim/NuvioTVOS` and use the Stable channel. If a newer version has already shipped, a successful retry of an older version is published as a prerelease so TVSign Stable keeps following the newer build.

A candidate is uploaded only after its tests, archive and IPA verification succeed. Publication stages the IPA and SHA-256 checksum in a draft, then makes the release visible. The original upstream SHA and version of the patch stack are recorded in the release notes. Failed candidates can be retried on the next poll. A scheduled check records a commit on `main` after 30 days of inactivity to keep GitHub's public-repository schedule active.

## macOS runner availability

GitHub Actions queues three Apple Silicon lanes independently for each version. The primary lane uses `macos-26` with Xcode 26.5 and tvOS 26.5. The alternatives use `macos-15` with Xcode 26.3 and tvOS 26.2, and `xcode-27` with Xcode 27.1 and tvOS 27.0. Every lane preflights its Apple TV simulator and runs the same tests before packaging an IPA. The publisher chooses one successful lane in the order listed. GitHub may use shared capacity across its hosted images.

Run the workflow with **Use the dedicated self-hosted Mac mini for this run** for a preconfigured runner labeled `nuvio-tvos`. This optional run uses the Mac instead of the GitHub-hosted lanes. A Mac that is offline does not hold up the hourly hosted builds. The Mac needs Apple Silicon, at least 15 GiB free, Xcode 26 or later selected with `xcode-select`, an available Apple TV simulator and a logged-in user session for UI testing. Install the GitHub runner under a dedicated account or isolated VM and register it only after confirming you are comfortable executing upstream code from this public fork. No Apple signing secrets are needed on the runner.
