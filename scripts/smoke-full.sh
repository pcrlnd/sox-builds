#!/bin/sh
# Smoke test for the "full" sox_ng binaries: format round trips, PNG spectrogram,
# the usual hdsync pipes.
#
#   scripts/smoke-full.sh PATH-TO-SOX [command prefix, e.g. "arch -x86_64"]
set -eu
sox=${1:?usage: smoke-full.sh SOX [PREFIX...]}
shift
s="$*${*:+ }$sox"
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT

$s --version

# hdsync-style pipes
$s -n -t wav - synth 1 sine 440 | $s -t wav - -t wav - speed 1.04 | $s -t wav - -n stat
$s -n -t wav - synth 1 sine 440 | $s -t wav - -t wav - tempo 1.04 rate 48000 | $s -t wav - -n stat

echo "--- formats and devices compiled in ---"
$s -h | sed -n '/AUDIO FILE FORMATS/,/^EFFECTS/p'

# 2 s stereo test signal (and mono 8k for AMR-NB)
$s -n -r 44100 -b 16 -c 2 "$t/in.wav" synth 2 sine 440 sine 660
$s "$t/in.wav" -r 8000 -c 1 "$t/in8k.wav"

# roundtrip IN OUT MIN-SAMPLES: encode, decode, and check the sample count
roundtrip() {
  in=$1; out=$2; min=$3
  $s "$in" "$out"
  test -s "$out"
  $s "$out" "$t/back.wav"
  n=$($s --info -s "$t/back.wav")
  echo "$out -> $n samples (need >= $min)"
  test "$n" -ge "$min"
  rm -f "$out" "$t/back.wav"
}

roundtrip "$t/in.wav"    "$t/o.flac"    80000
roundtrip "$t/in.wav"    "$t/o.ogg"     80000   # Ogg Vorbis
roundtrip "$t/in.wav"    "$t/o.opus"    80000   # libopusenc / opusfile
roundtrip "$t/in.wav"    "$t/o.mp3"     80000   # lame / libmad
roundtrip "$t/in.wav"    "$t/o.mp2"     80000   # twolame / libmad
roundtrip "$t/in.wav"    "$t/o.wv"      80000   # WavPack
roundtrip "$t/in8k.wav"  "$t/o.amr-nb"  14000   # opencore-amr (decode) + encoder
# sox_ng can only decode AMR-WB (with opencore-amr); there is no encoder to test with
$s --help-format amr-wb | grep -q 'Reads: yes'
# libsndfile-only formats
roundtrip "$t/in.wav"    "$t/o.caf"     80000
roundtrip "$t/in.wav"    "$t/o.w64"     80000
# libsndfile as the reader of a file type sox does not handle itself
$s "$t/in.wav" "$t/s.caf"
$s -t sndfile "$t/s.caf" -n stat

# PNG spectrogram (libpng)
$s "$t/in.wav" -n spectrogram -o "$t/x.png"
test -s "$t/x.png"
test "$(head -c 4 "$t/x.png" | tail -c 3)" = PNG

echo "full smoke test passed"
