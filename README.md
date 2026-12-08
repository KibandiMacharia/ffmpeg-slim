# ffmpeg-slim

Minimal, unmodified, LGPL Windows x64 `ffmpeg.exe` built only for what a yt-dlp based downloader needs:
stream-copy muxing (mp4/mkv/webm) and audio conversion to MP3, M4A/AAC, Opus, OGG (Vorbis), FLAC and WAV.
No ffprobe (yt-dlp falls back to ffmpeg). Built by GitHub Actions from `scripts/build.sh`.

Run the "build-ffmpeg-slim" workflow (or push a `v*` tag) to build, test with yt-dlp and publish a release.
See `NOTICE.txt` for licences and `SOURCE.md` (shipped inside each release zip) for the source offer.
