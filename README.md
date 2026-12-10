# sox-builds

GitHub Actions builds of [sox_ng](https://codeberg.org/sox_ng/sox_ng), the
maintained fork of SoX, as self-contained binaries published as GitHub
release assets.

They exist for the hdsync app, which downloads them by fixed name. hdsync
only uses sox in pipes (raw/WAV on stdin/stdout, effects `speed`, `tempo`,
`rate`), so the build is minimal: sox's built-in formats (WAV, raw, AIFF, ...)
and all effects, but no optional format/device libraries (no libsndfile, mad,
lame, flac, ogg, opus, png, magic, ao, alsa, pulse, coreaudio, OpenMP, ffmpeg).
The binaries have no runtime dependencies beyond the OS.

## Release assets

| Asset | Notes |
| --- | --- |
| `sox-windows-x86_64.exe` | static, imports only Windows system DLLs |
| `sox-linux-x86_64` | fully static (musl), runs on any x86_64 Linux |
| `sox-macos-universal` | arm64 + x86_64 (`lipo`), macOS 11+, system libraries only, ad-hoc signed |
| `SHA256SUMS` | `sha256sum` format, covers the three binaries |

The release tag is the sox_ng version (for example `14.9.0.1`), the release
name is `sox_ng <version>`, and the body links the source and gives the build
date. The binary is the upstream `sox_ng` program under the name `sox-<platform>`.

## Building a release

Actions -> Build -> Run workflow, and optionally enter the `version` input
(the sox_ng release tag, with or without the `sox_ng-` prefix, e.g. `14.9.0.1`).
The default is the latest stable (non-prerelease, non-git-snapshot) sox_ng
release at the time the workflow was written; update it in
`.github/workflows/build.yaml` when a new one comes out. Running it again for
the same version updates that release.

The workflow downloads the release tarball from Codeberg, builds each platform
with autotools, smoke-tests each binary (`--version` plus a WAV
`speed`/`stat` pipe), and the release job publishes the assets.

## Licence

sox_ng is GPL-2.0-or-later (parts LGPL), so the binaries are GPL. The source
for each release is the tarball linked in its release notes; see
https://codeberg.org/sox_ng/sox_ng and [LICENSE](LICENSE).
