#!/bin/sh
# Fail if a feature the full builds must have is not "yes" in the sox_ng
# configure summary.
#
#   scripts/check-configure-summary.sh SUMMARY-FILE linux|windows|macos
#
# SUMMARY-FILE is the "BUILD OPTIONS" ... "Configure finished" part of the
# configure output.  `--with-xxx=yes` already makes configure abort for most
# libraries; this also catches the ones that cannot be forced (opusenc, lame
# id3tag, the mp3 umbrella, ...), and checks that nothing is silently off.
set -eu
file=${1:?usage: check-configure-summary.sh SUMMARY-FILE linux|windows|macos}
os=${2:?}

# One summary label per line.  Summary lines look like "flac.......................yes".
common='amrnb
amrwb
flac
gsm
lpc10
mp1/mp2/mp3
oggvorbis
opus
opusenc
sndfile
wavpack
id3tag
lame
lame id3tag
mad
twolame
dolbyb support
ebur128 support
ffmpeg support
magic support
png support
FFTW support
speexdsp support'
case $os in
  linux) devices='alsa (Linux)
oss';;
  windows) devices='waveaudio (MS-Windows)';;
  macos) devices='coreaudio (Mac OS X)';;
  *) echo "unknown os $os" >&2; exit 2;;
esac

bad=0
# Labels in the summary are indented by one space for sub-items.
printf '%s\n%s\n' "$common" "$devices" | while IFS= read -r name; do
  pat=$(printf '%s' "$name" | sed 's/[][\.*^$()+?{}|]/\\&/g')
  if ! grep -Eq "^ ?${pat}\.+yes" "$file"; then
    echo "NOT ENABLED: $name"
    echo bad >> "$file.bad"
  fi
done
if [ -e "$file.bad" ]; then
  rm -f "$file.bad"
  echo "configure summary check FAILED"
  exit 1
fi
echo "configure summary OK: all wanted features are enabled"
