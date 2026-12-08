#!/usr/bin/env bash
# Cross-compiles a minimal LGPL ffmpeg.exe for Windows x64 on Linux (mingw-w64).
set -euo pipefail
ROOT="$PWD"; W="$ROOT/work"; P="$W/prefix"; mkdir -p "$W/src" "$P" "$ROOT/dist"
HOST=x86_64-w64-mingw32
export PKG_CONFIG_PATH="$P/lib/pkgconfig" PKG_CONFIG_LIBDIR="$P/lib/pkgconfig"
export CC=$HOST-gcc AR=$HOST-ar RANLIB=$HOST-ranlib STRIP=$HOST-strip
FFMPEG_REF="${FFMPEG_REF:-n8.0}"
LAME=3.100; OPUS=1.5.2; OGG=1.3.5; VORBIS=1.3.7

fetch() { curl -fsSL --retry 3 -o "$W/src/$2" "$1"; }
fetch "https://downloads.sourceforge.net/project/lame/lame/$LAME/lame-$LAME.tar.gz" lame.tgz
fetch "https://downloads.xiph.org/releases/opus/opus-$OPUS.tar.gz" opus.tgz
fetch "https://downloads.xiph.org/releases/ogg/libogg-$OGG.tar.gz" ogg.tgz
fetch "https://downloads.xiph.org/releases/vorbis/libvorbis-$VORBIS.tar.gz" vorbis.tgz
for f in lame opus ogg vorbis; do mkdir -p "$W/$f" && tar xzf "$W/src/$f.tgz" -C "$W/$f" --strip-components=1; done

cfg="--host=$HOST --prefix=$P --disable-shared --enable-static"
( cd "$W/lame" && ./configure $cfg --disable-frontend --disable-decoder --disable-gtktest && make -j"$(nproc)" && make install )
( cd "$W/ogg" && ./configure $cfg && make -j"$(nproc)" && make install )
( cd "$W/vorbis" && ./configure $cfg --disable-oggtest && make -j"$(nproc)" && make install )
( cd "$W/opus" && ./configure $cfg --disable-doc --disable-extra-programs && make -j"$(nproc)" && make install )

git clone -q --depth 1 --branch "$FFMPEG_REF" https://github.com/FFmpeg/FFmpeg.git "$W/ffmpeg"
FFCOMMIT=$(git -C "$W/ffmpeg" rev-parse HEAD)
cd "$W/ffmpeg"
./configure \
  --arch=x86_64 --target-os=mingw32 --cross-prefix=$HOST- --pkg-config=pkg-config \
  --prefix="$W/out" --extra-cflags="-I$P/include" --extra-ldflags="-L$P/lib -static" \
  --pkg-config-flags=--static \
  --disable-everything --disable-autodetect --disable-doc --disable-debug \
  --disable-network --disable-ffplay --disable-ffprobe --disable-avdevice \
  --disable-swscale --disable-postproc --enable-ffmpeg --enable-small \
  --disable-shared --enable-static \
  --enable-libmp3lame --enable-libopus --enable-libvorbis \
  --enable-protocol=file,pipe \
  --enable-demuxer=mov,matroska,ogg,flac,wav,mp3,aac,ffmetadata \
  --enable-muxer=mp4,ipod,mov,matroska,webm,ogg,opus,flac,wav,mp3,null,ffmetadata \
  --enable-parser=aac,aac_latm,opus,vorbis,flac,mpegaudio,h264,hevc,av1,vp8,vp9 \
  --enable-bsf=aac_adtstoasc,extract_extradata,h264_mp4toannexb,hevc_mp4toannexb,vp9_superframe,av1_frame_merge \
  --enable-decoder=aac,aac_latm,mp3,mp3float,opus,libopus,vorbis,flac,pcm_s16le,pcm_s24le,pcm_f32le \
  --enable-encoder=aac,libmp3lame,libopus,libvorbis,flac,pcm_s16le \
  --enable-filter=aresample,aformat,anull,null,volume
make -j"$(nproc)"
$STRIP ffmpeg.exe
cd "$ROOT"

# Package
mkdir -p stage && cp "$W/ffmpeg/ffmpeg.exe" stage/
cp "$W/ffmpeg/COPYING.LGPLv2.1" stage/
cp NOTICE.txt stage/
{
  echo "# Source offer and build info"
  echo
  echo "- FFmpeg: https://github.com/FFmpeg/FFmpeg tag $FFMPEG_REF, commit $FFCOMMIT (unmodified)"
  echo "- LAME $LAME, Opus $OPUS, libogg $OGG, libvorbis $VORBIS (unmodified, statically linked)"
  echo "- Build script: scripts/build.sh and .github/workflows/build.yml in this repository ($GITHUB_REPOSITORY, run $GITHUB_RUN_ID)"
  echo "- Complete corresponding source for this binary is the tarballs/tags above plus the build script; to rebuild, run scripts/build.sh."
  echo "- Because FFmpeg is LGPL and statically linked, you may request or obtain the object/source needed to relink with a modified FFmpeg: open an issue in the repository above."
  echo
  echo "## ffmpeg -buildconf"
  "$W/ffmpeg/ffmpeg.exe" -buildconf 2>/dev/null || true
} > stage/SOURCE.md
(cd stage && zip -9 -q ../dist/ffmpeg-slim-win64.zip *)
cp stage/ffmpeg.exe dist/ffmpeg.exe
( cd dist && 7z a -t7z -mx=9 -bso0 ffmpeg-slim-win64.7z ../stage/* && sha256sum * > SHA256SUMS.txt )
ls -l dist
