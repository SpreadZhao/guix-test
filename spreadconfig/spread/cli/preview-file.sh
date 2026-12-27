#!/usr/bin/env bash
set -euo pipefail

# Shared file and directory previewer for fzf, fzf-tab, lf, and cliphist.

tmp_img=""
trap 'rm -f -- "$tmp_img"' EXIT

file="$1"
width="${2:-${FZF_PREVIEW_COLUMNS:-80}}"
height="${3:-${FZF_PREVIEW_LINES:-24}}"

if [[ ! -e $file ]]; then
  exit 0
fi

if [[ -d $file ]]; then
  # eza sorts the entire subtree before printing, so bound depth and wall time.
  if ! timeout 1s eza --tree --level=2 --color=always -- "$file" | head -n 200; then
    pipe_status=("${PIPESTATUS[@]}")
    if [[ ${pipe_status[0]} -eq 124 ]]; then
      eza -1 --color=always -- "$file" | head -n 200 || [[ ${PIPESTATUS[0]} -eq 141 && ${PIPESTATUS[1]} -eq 0 ]]
    elif [[ ${pipe_status[0]} -ne 141 || ${pipe_status[1]} -ne 0 ]]; then
      exit 1
    fi
  fi
  exit 0
fi

show_by_chafa() {
  local img="$1" w="$2" h="$3" bg="${4:-black}"
  chafa -f sixel -s "${w}x${h}" \
    --animate off \
    --polite on \
    -t 1 \
    --bg "$bg" \
    "$img"
}

is_svg_file() {
  local target="$1"
  local detected_mime
  detected_mime="$(file -b --mime-type -- "$target" 2>/dev/null || true)"
  case "$detected_mime" in
    image/svg+xml) return 0 ;;
  esac
  case "${target##*.}" in
    svg | SVG) LC_ALL=C grep -qi '<svg[[:space:]>]' "$target" 2>/dev/null ;;
    *) return 1 ;;
  esac
}

preview_thumbnail() {
  local target="$1" w="$2" h="$3"
  tmp_img="$(mktemp --suffix=.png)"
  if ffmpegthumbnailer -i "$target" -o "$tmp_img" -s 0 2>/dev/null; then
    show_by_chafa "$tmp_img" "$w" "$h"
  fi
}

preview_webp() {
  local target="$1" w="$2" h="$3"
  tmp_img="$(mktemp --suffix=.png)"
  if command -v magick >/dev/null 2>&1; then
    if magick "${target}[0]" "$tmp_img" 2>/dev/null; then
      show_by_chafa "$tmp_img" "$w" "$h"
    fi
  elif command -v convert >/dev/null 2>&1; then
    if convert "${target}[0]" "$tmp_img" 2>/dev/null; then
      show_by_chafa "$tmp_img" "$w" "$h"
    fi
  else
    file -b -- "$target"
  fi
}

preview_7z() {
  local target="$1"
  if command -v 7z >/dev/null 2>&1; then
    7z l -- "$target"
  elif command -v 7zz >/dev/null 2>&1; then
    7zz l -- "$target"
  else
    file -b -- "$target"
  fi
}

preview_bat() {
  local target="$1" w="$2"
  local term_w=$((w > 6 ? w - 3 : w))
  bat --force-colorization \
    --paging=never \
    --style=changes,numbers \
    --terminal-width "$term_w" \
    -- "$target"
}

preview_default() {
  local target="$1" w="$2" h="$3"
  if file -b --extension -- "$target" | tr '/' '\n' | grep -qx ts; then
    preview_thumbnail "$target" "$w" "$h"
    exit 0
  fi
  preview_bat "$target" "$w"
}

if command -v xdg-mime >/dev/null 2>&1; then
  mime_type="$(xdg-mime query filetype "$file" 2>/dev/null || file -b --mime-type -- "$file" 2>/dev/null || echo application/octet-stream)"
else
  mime_type="$(file -b --mime-type -- "$file" 2>/dev/null || echo application/octet-stream)"
fi

case "$mime_type" in
  *application/pdf*)
    pdftoppm -singlefile -png -r 100 "$file" 2>/dev/null | show_by_chafa - "$width" "$height"
    ;;
  *application/x-7z-compressed*)
    preview_7z "$file"
    ;;
  *application/x-tar* | *application/x-compressed-tar* | *application/x-*-compressed-tar*)
    tar -tvf "$file"
    ;;
  *application/vnd.rar* | *application/x-rar*)
    unrar l -- "$file"
    ;;
  *application/zip*)
    unzip -l -- "$file"
    ;;
  *image/svg+xml*)
    show_by_chafa "$file" "$width" "$height" white
    ;;
  *image/webp*)
    preview_webp "$file" "$width" "$height"
    ;;
  *image/*)
    show_by_chafa "$file" "$width" "$height"
    ;;
  *video/* | *audio/*)
    preview_thumbnail "$file" "$width" "$height"
    ;;
  *application/xml* | *application/xhtml+xml* | text/*)
    if is_svg_file "$file"; then
      show_by_chafa "$file" "$width" "$height" white
    else
      preview_default "$file" "$width" "$height"
    fi
    ;;
  *)
    preview_default "$file" "$width" "$height"
    ;;
esac
