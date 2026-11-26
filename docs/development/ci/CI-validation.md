<p align="right">
  <a href="CI-validation.zh_CN.md">简体中文</a> · <strong>English</strong>
</p>

# Pull Request Validation

Two workflows validate pull requests: `.github/workflows/static-checks.yml` and
`.github/workflows/firmware-checks.yml`. Both run for pull requests, pushes to
`main`, and manual dispatch; local development and CI share `tools/validate.sh`.
They also check the latest stable MoonBit toolchain every Monday: static checks
at 02:17 UTC and firmware checks at 02:47 UTC. Both modes record
`moon version --all`. Scheduled workflows take effect on the default branch.

## Workflows

- **Static checks** (`static-checks.yml`): validates English-default bilingual
  Markdown, relative links, full-SHA Actions, issue forms, the dependency lock,
  conflict markers, and likely sensitive data; rejects `moonc` older than
  0.10.22; then checks, builds, packages, and tests the library, CLI, browser,
  independent consumer, and firmware adapter. It also runs `actionlint` and
  Python host tests. It runs on every pull request.
- **Firmware checks** (`firmware-checks.yml`): runs
  `./tools/validate.sh --firmware` for ESP32-C3 in a fresh isolated
  build/configuration directory, verifies the build and the merged `0x0` image
  contents/offsets, and retains the artifact for seven days.

## Path filtering

`firmware-checks.yml` ignores paths that cannot affect the firmware build:
`docs/**`, `plays/**`, `skills/**`, and `*.md`. A documentation-only pull request
therefore runs the static checks but skips the firmware build. `assets/**` is
intentionally **not** ignored: `assets/` holds reusable fonts, images, music, and
sound effects that may be embedded into the firmware, so any asset change must
trigger the firmware build.

## Path filtering vs required checks

A path-filtered workflow that is skipped produces no check run for that job. If
the firmware job is ever configured as a **required** status check, a
documentation-only pull request would have no firmware check to satisfy and could
block merging. Keep this in mind before marking the firmware job required; if it
is required, the path filter must be revisited (for example, split the job into a
documentation-only pass/fail stub, or use a single unconditional workflow).

Both workflows have only `contents: read` and use no repository secrets, so they
can validate fork pull requests. Every GitHub Action is pinned to a full commit
SHA.

## Reproduce locally

```bash
./tools/validate.sh --portable # library, CLI, browser, public-API consumer
./tools/validate.sh --static
source <path-to-esp-idf-v5.5.3>/export.sh
./tools/validate.sh --firmware
```

Follow the [environment bootstrap](../engineering/environment-setup.md) if ESP-IDF 5.5.3 is
not installed. Reproduce a CI failure with the same mode locally. Do not
maintain duplicate validation commands inside the workflow.

On Windows, the complete Native host runtime requires MSVC. Use `--portable`
for the WasmGC/JavaScript gate without a C compiler; a successful portable run
does not replace the complete static or firmware gates. See the
[compatibility record](../engineering/moonbit-compatibility.md).
