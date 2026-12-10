#!/bin/sh
# Build every optional library of the "full" sox_ng builds as static libraries
# from pinned upstream source tarballs (SHA-256 verified) into one prefix.
#
#   scripts/build-deps.sh PREFIX [HOST]
#
#   PREFIX  absolute install prefix (on Windows a mixed path like D:/a/x) (headers, lib/*.a, lib/pkgconfig/*.pc)
#   HOST    optional autoconf host triplet for cross builds, e.g.
#           aarch64-apple-darwin, x86_64-apple-darwin, x86_64-w64-mingw32.
#           Leave empty for a native build (Alpine/musl, MSYS2 UCRT64).
#
# Environment (all optional): CC, CFLAGS, CPPFLAGS, LDFLAGS (e.g. on macOS
# CC="clang -arch arm64 -mmacosx-version-min=11.0"), JOBS, DEPS_WORK (scratch
# dir, default $PREFIX.work), DEPS_DL (download cache, default $DEPS_WORK/dl).
#
# Only the Linux build links ALSA (alsa-lib); the Windows build additionally
# builds libgnurx (regex for libmagic).  Needs: sh, curl, tar (+gzip, xz,
# bzip2), make, pkg-config (pkgconf), a C compiler, and sha256sum or shasum.
#
# This file is the source of truth for the library versions in the full builds.
# The key is also hashed for the CI cache, so any edit rebuilds everything.
set -eu

PREFIX=${1:?usage: build-deps.sh PREFIX [HOST]}
HOST=${2:-}
case $PREFIX in /*|[A-Za-z]:/*) ;; *) echo "PREFIX must be an absolute path" >&2; exit 2;; esac

WORK=${DEPS_WORK:-$PREFIX.work}
DL=${DEPS_DL:-$WORK/dl}
JOBS=${JOBS:-$( (nproc || sysctl -n hw.ncpu) 2>/dev/null || echo 2)}
mkdir -p "$PREFIX" "$WORK/src" "$DL"

# ---------------------------------------------------------------------------
# Pinned sources: name, URL, SHA-256
# ---------------------------------------------------------------------------
ZLIB_URL=https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz
ZLIB_SHA=9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23
LIBOGG_URL=https://downloads.xiph.org/releases/ogg/libogg-1.3.6.tar.xz
LIBOGG_SHA=5c8253428e181840cd20d41f3ca16557a9cc04bad4a3d04cce84808677fa1061
LIBVORBIS_URL=https://downloads.xiph.org/releases/vorbis/libvorbis-1.3.7.tar.xz
LIBVORBIS_SHA=b33cc4934322bcbf6efcbacf49e3ca01aadbea4114ec9589d1b1e9d20f72954b
FLAC_URL=https://downloads.xiph.org/releases/flac/flac-1.5.0.tar.xz
FLAC_SHA=f2c1c76592a82ffff8413ba3c4a1299b6c7ab06c734dee03fd88630485c2b920
OPUS_URL=https://downloads.xiph.org/releases/opus/opus-1.5.2.tar.gz
OPUS_SHA=65c1d2f78b9f2fb20082c38cbe47c951ad5839345876e46941612ee87f9a7ce1
OPUSFILE_URL=https://downloads.xiph.org/releases/opus/opusfile-0.12.tar.gz
OPUSFILE_SHA=118d8601c12dd6a44f52423e68ca9083cc9f2bfe72da7a8c1acb22a80ae3550b
LIBOPUSENC_URL=https://downloads.xiph.org/releases/opus/libopusenc-0.2.1.tar.gz
LIBOPUSENC_SHA=8298db61a8d3d63e41c1a80705baa8ce9ff3f50452ea7ec1c19a564fe106cbb9
LAME_URL=https://downloads.sourceforge.net/project/lame/lame/3.100/lame-3.100.tar.gz
LAME_SHA=ddfe36cab873794038ae2c1210557ad34857a4b6bdc515785d1da9e175b1da1e
TWOLAME_URL=https://downloads.sourceforge.net/project/twolame/twolame/0.4.0/twolame-0.4.0.tar.gz
TWOLAME_SHA=cc35424f6019a88c6f52570b63e1baf50f62963a3eac52a03a800bb070d7c87d
LIBMAD_URL=https://downloads.sourceforge.net/project/mad/libmad/0.15.1b/libmad-0.15.1b.tar.gz
LIBMAD_SHA=bbfac3ed6bfbc2823d3775ebb931087371e142bb0e9bb1bee51a76a6e0078690
LIBID3TAG_URL=https://downloads.sourceforge.net/project/mad/libid3tag/0.15.1b/libid3tag-0.15.1b.tar.gz
LIBID3TAG_SHA=63da4f6e7997278f8a3fef4c6a372d342f705051d1eeb6a46a86b03610e26151
MPG123_URL=https://downloads.sourceforge.net/project/mpg123/mpg123/1.32.10/mpg123-1.32.10.tar.bz2
MPG123_SHA=87b2c17fe0c979d3ef38eeceff6362b35b28ac8589fbf1854b5be75c9ab6557c
WAVPACK_URL=https://www.wavpack.com/wavpack-5.8.1.tar.xz
WAVPACK_SHA=7322775498602c8850afcfc1ae38f99df4cbcd51386e873d6b0f8047e55c0c26
OPENCORE_AMR_URL=https://downloads.sourceforge.net/project/opencore-amr/opencore-amr/opencore-amr-0.1.6.tar.gz
OPENCORE_AMR_SHA=483eb4061088e2b34b358e47540b5d495a96cd468e361050fae615b1809dc4a1
LIBSNDFILE_URL=https://github.com/libsndfile/libsndfile/releases/download/1.2.2/libsndfile-1.2.2.tar.xz
LIBSNDFILE_SHA=3799ca9924d3125038880367bf1468e53a1b7e3686a934f098b7e1d286cdb80e
LIBPNG_URL=https://downloads.sourceforge.net/project/libpng/libpng16/1.6.47/libpng-1.6.47.tar.xz
LIBPNG_SHA=b213cb381fbb1175327bd708a77aab708a05adde7b471bc267bd15ac99893631
FILE_URL=https://astron.com/pub/file/file-5.46.tar.gz
FILE_SHA=c9cc77c7c560c543135edc555af609d5619dbef011997e988ce40a3d75d86088
LIBGNURX_URL=https://downloads.sourceforge.net/project/mingw/Other/UserContributed/regex/mingw-regex-2.5.1/mingw-libgnurx-2.5.1-src.tar.gz
LIBGNURX_SHA=7147b7f806ec3d007843b38e19f42a5b7c65894a57ffc297a76b0dcd5f675d76
FFTW_URL=https://www.fftw.org/fftw-3.3.10.tar.gz
FFTW_SHA=56c932549852cddcfafdab3820b0200c7742675be92179e59e6215b340e26467
SPEEXDSP_URL=https://downloads.xiph.org/releases/speex/speexdsp-1.2.1.tar.gz
SPEEXDSP_SHA=8c777343e4a6399569c72abc38a95b24db56882c83dbdb6c6424a5f4aeb54d3d
ALSA_LIB_URL=https://www.alsa-project.org/files/pub/lib/alsa-lib-1.2.14.tar.bz2
ALSA_LIB_SHA=be9c88a0b3604367dd74167a2b754a35e142f670292ae47a2fdef27a2ee97a32
# GNU config.guess / config.sub (several of the old tarballs above predate
# aarch64-apple-darwin and friends); pinned commit of the GitHub mirror of
# git.savannah.gnu.org/config.git (savannah itself answers 502 too often for CI)
CONFIG_COMMIT=f56a7140386d08a531bcfd444d632b28c61a6329
CONFIG_SUB_SHA=deb02c26f43b2ea64276c9ede77ec0f53d08e6256710f3c0a12275712085c348
CONFIG_GUESS_SHA=1416b16261f1819a1b09fd78cba8c96c4f064967d7aae0959221596f1defda78

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
log() { printf '\n=== %s ===\n' "$*"; }

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

# fetch URL SHA256 [FILENAME] -> prints the path of the verified download
fetch() {
  _url=$1; _sha=$2; _name=${3:-$(basename "$1")}
  _file=$DL/$_name
  if [ ! -s "$_file" ] || [ "$(sha256_of "$_file")" != "$_sha" ]; then
    curl -fsSL --retry 5 --retry-delay 5 --retry-all-errors -o "$_file.part" "$_url"
    mv "$_file.part" "$_file"
  fi
  _got=$(sha256_of "$_file")
  if [ "$_got" != "$_sha" ]; then
    echo "SHA-256 mismatch for $_url" >&2
    echo "  expected $_sha" >&2
    echo "  got      $_got" >&2
    rm -f "$_file"
    exit 1
  fi
  echo "$_file"
}

# Fresh config.guess/config.sub, used to refresh every unpacked source tree.
CONFIG_BASE=https://raw.githubusercontent.com/gnu-mirror-unofficial/config/$CONFIG_COMMIT
CONFIG_SUB=$(fetch "$CONFIG_BASE/config.sub" "$CONFIG_SUB_SHA" config.sub)
CONFIG_GUESS=$(fetch "$CONFIG_BASE/config.guess" "$CONFIG_GUESS_SHA" config.guess)

# unpack NAME -> extracts <NAME>_URL into a clean dir; sets $SRC to that dir
unpack() {
  _var=$(echo "$1" | tr 'a-z-' 'A-Z_')
  eval "_url=\$${_var}_URL; _sha=\$${_var}_SHA"
  _tar=$(fetch "$_url" "$_sha")
  rm -rf "$WORK/src/$1"
  mkdir -p "$WORK/src/$1"
  tar -xf "$_tar" --no-same-owner -C "$WORK/src/$1" --strip-components=1
  SRC=$WORK/src/$1
  # Replace stale autoconf helper scripts.
  find "$SRC" -name config.sub -exec cp "$CONFIG_SUB" {} \;
  find "$SRC" -name config.guess -exec cp "$CONFIG_GUESS" {} \;
  chmod +x "$SRC"/config.sub "$SRC"/config.guess 2>/dev/null || true
}

# Host arguments for ./configure when cross compiling.
if [ -n "$HOST" ]; then
  HOST_ARGS="--host=$HOST --build=$(sh "$CONFIG_GUESS")"
else
  HOST_ARGS=
fi
HOST_CPU=${HOST%%-*}
[ -n "$HOST" ] || HOST_CPU=$(uname -m)
case ${HOST:-$(uname -s)} in
  *mingw*|MINGW*|MSYS*) TARGET_OS=windows;;
  *darwin*|Darwin) TARGET_OS=macos;;
  *) TARGET_OS=linux;;
esac

# Everything resolves against the prefix only, and pkg-config is told to list
# the private (static) dependencies.
export PKG_CONFIG_LIBDIR="$PREFIX/lib/pkgconfig"
unset PKG_CONFIG_PATH
export PKG_CONFIG="pkg-config --static"
export CPPFLAGS="-I$PREFIX/include${CPPFLAGS:+ $CPPFLAGS}"
export LDFLAGS="-L$PREFIX/lib${LDFLAGS:+ $LDFLAGS}"
# gnu17: several of these libraries break with the C23 default of GCC 15.
export CFLAGS="${CFLAGS:--O2} -std=gnu17"
# Static FLAC on Windows: otherwise its headers declare the functions dllimport.
[ "$TARGET_OS" != windows ] || CPPFLAGS="$CPPFLAGS -DFLAC__NO_DLL"

# autotools SRC-DIR-ALREADY-ENTERED [configure args...]: static-only build.
autotools() {
  # shellcheck disable=SC2086
  ./configure --prefix="$PREFIX" --disable-shared --enable-static \
    --disable-dependency-tracking $HOST_ARGS "$@"
  make -j"$JOBS"
  make install
  rm -f "$PREFIX"/lib/*.la
}

# ---------------------------------------------------------------------------
# One function per library (build order = dependency order)
# ---------------------------------------------------------------------------
build_zlib() {
  unpack zlib; cd "$SRC"
  # zlib's configure is not autotools; CHOST only matters for mingw cross builds.
  case $HOST in *mingw*) export CHOST=$HOST;; esac
  ./configure --prefix="$PREFIX" --static
  unset CHOST
  make -j"$JOBS"
  make install
}

build_libgnurx() {  # POSIX regex for libmagic on Windows
  unpack libgnurx; cd "$SRC"
  # Its makefile only builds a DLL; compile the one source file ourselves.
  ./configure --prefix="$PREFIX" $HOST_ARGS
  make regex.o
  "${HOST:+$HOST-}ar" rcs libgnurx.a regex.o
  "${HOST:+$HOST-}ranlib" libgnurx.a
  mkdir -p "$PREFIX/include" "$PREFIX/lib"
  cp regex.h "$PREFIX/include/"
  cp libgnurx.a "$PREFIX/lib/"
}

build_libogg() { unpack libogg; cd "$SRC"; autotools; }

build_libvorbis() {
  unpack libvorbis; cd "$SRC"
  # 1.3.7's configure adds -force_cpusubtype_ALL on darwin; current Apple ld rejects it.
  sed 's/-force_cpusubtype_ALL//g' configure >configure.tmp && cat configure.tmp >configure && rm configure.tmp
  if grep -q -- -force_cpusubtype_ALL configure; then echo "libvorbis patch failed" >&2; exit 1; fi
  autotools --disable-docs --disable-examples --disable-oggtest
}

build_flac() {
  unpack flac; cd "$SRC"
  autotools --disable-programs --disable-examples --disable-cpplibs \
    --disable-doxygen-docs --disable-thorough-tests
}

build_opus() { unpack opus; cd "$SRC"; autotools --disable-doc --disable-extra-programs; }

build_opusfile() { unpack opusfile; cd "$SRC"; autotools --disable-http --disable-doc --disable-examples; }

build_libopusenc() { unpack libopusenc; cd "$SRC"; autotools --disable-doc --disable-examples; }

build_lame() {  # MP3 encoder + its "hip" decoder (sox_ng uses both); no frontend
  unpack lame; cd "$SRC"
  autotools --disable-frontend --disable-gtktest --disable-nasm
}

build_twolame() { unpack twolame; cd "$SRC"; autotools --disable-sndfile; }

build_libmad() {  # MP3 decoder used by sox's mp3 reader
  unpack libmad; cd "$SRC"
  # Old configure adds GCC flags that no longer exist.
  sed -i.bak -e 's/-fforce-mem//' -e 's/-fthread-jumps//' -e 's/-fcse-follow-jumps//' \
    -e 's/-fcse-skip-blocks//' -e 's/-fregmove//' -e 's/-fexpensive-optimizations//' \
    -e 's/-fschedule-insns2//' configure
  case $HOST_CPU in
    x86_64|aarch64|arm64) fpm=64bit;;
    *) fpm=default;;
  esac
  autotools --enable-fpm=$fpm --disable-debugging
  # libmad ships no pkg-config file.
}

build_libid3tag() { unpack libid3tag; cd "$SRC"; autotools --disable-debugging; }

build_mpg123() {  # only needed by libsndfile (its MPEG support); plain C decoder
  unpack mpg123; cd "$SRC"
  autotools --disable-components --enable-libmpg123 --with-cpu=generic_fpu
}

build_wavpack() {
  unpack wavpack; cd "$SRC"
  # The x86-64 assembly is GNU/ELF flavoured; use plain C on macOS.
  asm=; [ "$TARGET_OS" != macos ] || asm=--disable-asm
  autotools --disable-apps $asm
}

# AMR-NB (decode + encode) and AMR-WB (decode only).  vo-amrwbenc is not built:
# sox_ng can only encode AMR-WB through the 3GPP reference library, which
# conflicts with opencore-amr, so the encoder could never be linked in.
build_opencore_amr() { unpack opencore_amr; cd "$SRC"; autotools --enable-compile-c; }

build_libsndfile() {
  unpack libsndfile; cd "$SRC"
  # FLAC, Ogg, Vorbis, Opus, MPEG (lame + mpg123) are all required here.
  autotools --disable-sqlite --disable-alsa --disable-full-suite \
    --enable-external-libs --enable-mpeg --disable-bow-docs
}

build_libpng() { unpack libpng; cd "$SRC"; autotools --disable-tests --disable-tools; }

build_file() {  # libmagic only (no magic.mgc: sox calls magic_load(NULL))
  unpack file; cd "$SRC"
  # The default database path is baked into libmagic; point it at the system's
  # database instead of the build prefix.  No database is built or installed,
  # so cross builds do not need a native `file` (only src/ is built).
  db=/usr/share/misc/magic
  [ "$TARGET_OS" != macos ] || db=/usr/share/file/magic
  extra=
  if [ "$TARGET_OS" = windows ]; then
    extra="LIBS=-lgnurx"
    # GCC 14+ rejects `long *` for `const time_t *` (64-bit time_t on mingw-w64).
    sed -i.bak 's/c = cdf_ctime(&ts.tv_sec, tbuf);/{ time_t sec_ = ts.tv_sec; c = cdf_ctime(\&sec_, tbuf); }/' src/readcdf.c
    grep -q 'sec_ = ts.tv_sec' src/readcdf.c
  fi
  ./configure --prefix="$PREFIX" --disable-shared --enable-static \
    --disable-dependency-tracking $HOST_ARGS \
    --disable-zlib --disable-bzlib --disable-xzlib --disable-zstdlib --disable-lzlib \
    --disable-libseccomp $extra
  make -C src -j"$JOBS" MAGIC="$db"
  make -C src install MAGIC="$db"
  rm -f "$PREFIX"/lib/*.la
}

build_fftw() {  # double precision (fftw3.h, -lfftw3), no threads/fortran
  unpack fftw; cd "$SRC"
  simd=
  case $HOST_CPU in x86_64) simd=--enable-sse2;; esac
  # Windows has no posix_memalign/memalign: use fftw's own aligned malloc.
  [ "$TARGET_OS" != windows ] || simd="$simd --with-our-malloc"
  autotools --disable-doc --disable-fortran $simd
}

build_speexdsp() { unpack speexdsp; cd "$SRC"; autotools --disable-examples; }

build_alsa_lib() {  # Linux only; plugin/config dir is the system's
  unpack alsa_lib; cd "$SRC"
  autotools --disable-python --disable-mixer --disable-rawmidi --disable-hwdep \
    --disable-seq --disable-ucm --disable-topology --disable-aload \
    --disable-old-symbols --with-configdir=/usr/share/alsa \
    --with-plugindir=/usr/lib/alsa-lib
}

# ---------------------------------------------------------------------------
log "building static libraries into $PREFIX (host: ${HOST:-native}, os: $TARGET_OS)"
# DEPS_STEPS="libsndfile file" rebuilds just those (debugging aid).
if [ -z "${DEPS_STEPS:-}" ]; then
  STEPS="zlib libogg libvorbis flac opus opusfile libopusenc lame twolame
    libmad libid3tag mpg123 wavpack opencore_amr libsndfile libpng
    file fftw speexdsp"
  case $TARGET_OS in
    linux) STEPS="$STEPS alsa_lib";;
    windows) STEPS=$(echo "$STEPS" | sed 's/\<file\>/libgnurx file/');;  # libmagic needs regex
  esac
else
  STEPS=$DEPS_STEPS
fi

# Per-library logs keep the Actions log readable; the tail of the failing one
# is printed on exit.  (No if/|| around the subshell: it would disable set -e.)
mkdir -p "$WORK/logs"
step=
trap 'rc=$?; if [ "$rc" != 0 ] && [ -n "$step" ]; then echo FAILED; tail -n 100 "$WORK/logs/$step.log"; fi' EXIT
for step in $STEPS; do
  printf '%s: building %s ... ' "$(date +%H:%M:%S)" "$step"
  ( "build_$step" ) > "$WORK/logs/$step.log" 2>&1
  echo done
done
step=

log "installed pkg-config modules"
pkg-config --list-all
echo "deps built in $PREFIX"
