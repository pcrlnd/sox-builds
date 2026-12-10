# sox-builds

GitHub Actions builds of [sox_ng](https://codeberg.org/sox_ng/sox_ng), the
maintained fork of SoX, as self-contained binaries published as GitHub
release assets.

They exist for the hdsync app, which downloads them by fixed name. There are
two variants of every platform build:

- **Minimal** (`sox-windows-x86_64.exe`, `sox-linux-x86_64`,
  `sox-macos-universal`): what hdsync needs. It only uses sox in pipes
  (raw/WAV on stdin/stdout, effects `speed`, `tempo`, `rate`), so the build has
  sox's built-in formats (WAV, raw, AIFF, ...) and all effects, but no optional
  format/device libraries (no libsndfile, mad, lame, flac, ogg, opus, png,
  magic, ao, alsa, pulse, coreaudio, OpenMP, ffmpeg). The binaries have no
  runtime dependencies beyond the OS.
- **Full** (`*-full`): everything that can be linked statically, for general
  use of sox: MP3/FLAC/Ogg/Opus/... read and write directly, PNG spectrograms,
  FFT-based effects, audio devices. Still self-contained (see below).

## Release assets

| Asset | Notes |
| --- | --- |
| `sox-windows-x86_64.exe` | minimal; static, imports only Windows system DLLs |
| `sox-linux-x86_64` | minimal; fully static (musl), runs on any x86_64 Linux |
| `sox-macos-universal` | minimal; arm64 + x86_64 (`lipo`), macOS 11+, system libraries only, ad-hoc signed |
| `sox-windows-x86_64-full.exe` | full; same properties as the minimal one, GPL-3.0-or-later (see Licences) |
| `sox-linux-x86_64-full` | full; fully static (musl) |
| `sox-macos-universal-full` | full; arm64 + x86_64, macOS 11+, system libraries and frameworks only, ad-hoc signed |
| `SHA256SUMS` | `sha256sum` format, covers the six binaries |

Both Windows builds use the Universal C Runtime (MSYS2 UCRT64), which is part
of Windows 10 and later.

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
`speed`/`stat` pipe), and the release job publishes the assets. The full
builds first build their libraries with `scripts/build-deps.sh` (cached per
platform, keyed on the hash of that script), then configure sox_ng with every
wanted library forced on (`--with-xxx=yes`, so configure fails instead of
silently skipping one), fail if the configure summary shows a wanted feature
as `no` (`scripts/check-configure-summary.sh`), and run
`scripts/smoke-full.sh` (round trips through FLAC, Ogg, Opus, MP3, MP2,
WavPack, AMR-NB, libsndfile formats and a PNG spectrogram). The configure
summaries are uploaded as workflow artifacts (`configure-summary-*`).

## The full builds

`scripts/build-deps.sh PREFIX [HOST]` is the source of truth for what is in
them: it downloads pinned upstream tarballs (SHA-256 verified), builds them
static-only into one prefix with their own build systems, and is shared by
the Linux (Alpine/musl), Windows (MSYS2 UCRT64) and macOS (one prefix per
architecture, `--host` plus `-arch` flags) jobs. Libraries (versions as
pinned in the script):

| Library | Version | Used for | Licence |
| --- | --- | --- | --- |
| zlib | 1.3.1 | PNG, id3tag | zlib |
| libogg | 1.3.6 | Ogg container | BSD-3-Clause |
| libvorbis | 1.3.7 | Ogg Vorbis read/write | BSD-3-Clause |
| FLAC | 1.5.0 | FLAC read/write | BSD-3-Clause (libFLAC) |
| Opus | 1.5.2 | Opus codec | BSD-3-Clause |
| opusfile | 0.12 | Opus read | BSD-3-Clause |
| libopusenc | 0.2.1 | Opus write | BSD-3-Clause |
| LAME | 3.100 | MP3 write (and its decoder) | LGPL-2.0-or-later |
| TwoLAME | 0.4.0 | MP2 write | LGPL-2.1-or-later |
| libmad | 0.15.1b | MP3/MP2 read | GPL-2.0-or-later |
| libid3tag | 0.15.1b | ID3 tags | GPL-2.0-or-later |
| mpg123 | 1.32.10 | MPEG inside libsndfile | LGPL-2.1 |
| WavPack | 5.8.1 | WavPack read/write | BSD-3-Clause |
| opencore-amr | 0.1.6 | AMR-NB read/write, AMR-WB read | Apache-2.0 |
| libsndfile | 1.2.2 | `sndfile` formats (CAF, W64, MAT, ...) | LGPL-2.1-or-later |
| libpng | 1.6.47 | `spectrogram -o x.png` | libpng licence |
| file / libmagic | 5.46 | file type detection | BSD-2-Clause |
| FFTW | 3.3.10 | FFT-based effects (double precision) | GPL-2.0-or-later |
| speexdsp | 1.2.1 | `speexdsp` effect | BSD-3-Clause |
| alsa-lib | 1.2.14 | ALSA devices (Linux only) | LGPL-2.1-or-later |
| libgnurx | 2.5.1 | regex for libmagic (Windows only) | LGPL-2.1-or-later |

sox_ng's own gsm, lpc10, dolbyb and ebur128 code is in-tree and always on.
Devices: Windows waveaudio (winmm), macOS CoreAudio (system framework), Linux
ALSA and OSS. No OpenMP, no shared libraries, no dlopen of formats.

Left out on purpose:

- **PulseAudio, libao, sndio**: not linkable statically / not self-contained.
- **LADSPA**: sox_ng only enables it with libltdl (dlopen of plugin
  libraries), which a static binary cannot do on Linux and macOS.
- **AMR-WB writing**: sox_ng can only write AMR-WB through the 3GPP reference
  library, which conflicts with opencore-amr (read only), so vo-amrwbenc could
  not be used and is not built. AMR-NB read and write work.

Runtime notes:

- `ffmpeg` (used for any format sox does not read itself), and `curl` or
  `wget` (URL inputs) are external programs found on `PATH`; nothing is
  bundled. The full builds enable sox's ffmpeg mode.
- libmagic needs a magic database on the system (looked up at
  `/usr/share/misc/magic.mgc`, on macOS `/usr/share/file/magic.mgc`, or via the
  `MAGIC` environment variable). Without one, file type detection by content is
  skipped (sox then relies on the file extension and header). Windows has none by default.
- ALSA uses the system's ALSA configuration (`/usr/share/alsa`). ALSA plugin
  libraries cannot be loaded by a static binary, so devices whose `default`
  needs a plugin (for example a PulseAudio or PipeWire bridge) may not work;
  use a `hw:`/`plughw:` device or the OSS driver then.

## Licences

sox_ng is GPL-2.0-or-later (parts LGPL), so the binaries are GPL. The source
for each release is the tarball linked in its release notes; see
https://codeberg.org/sox_ng/sox_ng and [LICENSE](LICENSE).

The **minimal** binaries contain only sox_ng itself (GPL-2.0-or-later).

The **full** binaries also contain the GPL (libmad, libid3tag, FFTW), LGPL
(LAME, TwoLAME, mpg123, libsndfile, alsa-lib, libgnurx), BSD-style and
Apache-2.0 (opencore-amr) libraries listed above. GPL-2.0-or-later code
combined with Apache-2.0 code can only be distributed under GPL-3.0, so the
full binaries are distributed under **GPL-3.0-or-later** terms. The source of
every library is the pinned tarball at the URL in `scripts/build-deps.sh`.
