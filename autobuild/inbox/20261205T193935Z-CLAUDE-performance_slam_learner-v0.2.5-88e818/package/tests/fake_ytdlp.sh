#!/bin/sh
# fake_ytdlp.sh - a stand-in for yt-dlp in tests/test_ingest_youtube.rex.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
# Listing: vidA vidB vidBroken vidLong.  vidBroken downloads truncated
# (verification must reject it), vidLong is too long (plan must skip it),
# captions exist for vidA only (others answer HTTP 429, as YouTube did).
# Every real download appends the id to $FAKE_LOG.
out=""; url=""; mode=download
while [ $# -gt 0 ]; do
  case "$1" in
    --version) echo "2026.12.04-fake"; exit 0 ;;
    --flat-playlist) mode=list ;;
    --dump-json) mode=meta ;;
    --write-subs) mode=subs ;;
    -o) shift; out="$1" ;;
    -f|--sleep-requests|--sleep-subtitles|--sub-langs|--sub-format|--merge-output-format|--playlist-end) shift ;;
    http*) url="$1" ;;
  esac
  shift
done
id=${url##*v=}
case $mode in
  list) case "$url" in
          *watch*) echo "{\"id\":\"$id\",\"title\":\"Podcast $id\",\"duration\":6}" ;;
          *) echo '{"entries":[{"id":"vidA","title":"talk vidA","duration":6},{"id":"vidB","title":"talk vidB","duration":6},{"id":"vidBroken","title":"talk vidBroken","duration":6},{"id":"vidLong","title":"talk vidLong","duration":5000}]}' ;;
        esac ;;
  meta) echo "{\"id\":\"$id\",\"title\":\"talk $id\",\"duration\":6,\"license\":null,\"uploader\":\"fake\",\"channel\":\"fake\",\"upload_date\":\"20261204\"}" ;;
  subs) if [ "$id" = vidA ]; then cp "$FAKE_VTT" "$(echo "$out" | sed 's/%(ext)s/en.vtt/')"; else echo "ERROR: Unable to download video subtitles for 'en': HTTP Error 429: Too Many Requests" >&2; exit 1; fi ;;
  download)
    echo "$id" >> "$FAKE_LOG"
    dest=$(echo "$out" | sed 's/%(ext)s/mp4/')
    if [ "$id" = vidBroken ]; then head -c 4000 "$FAKE_SAMPLE" > "$dest"; else cp "$FAKE_SAMPLE" "$dest"; fi ;;
esac
exit 0
