#!/usr/bin/env bash
set -euo pipefail

# Shared file/directory previewer for fzf, fzf-tab and lf.
# Optional media preview tools (chafa, ffmpegthumbnailer, pdftoppm, magick) are
# used automatically once installed in later desktop stages.

tmp_img=""
trap 'rm -f -- "$tmp_img"' EXIT

file="$1"
width="${2:-${FZF_PREVIEW_COLUMNS:-80}}"
height="${3:-${FZF_PREVIEW_LINES:-24}}"

if [[ ! -e $file ]]; then
  exit 0
fi

if [[ -d $file ]]; then
  if ! timeout 1s eza --tree --level=2 --color=always -- "$file" | head -n 200; then
    pipe_status=("${PIPESTATUS[@]}")
    if [[ ${pipe_status[0]} -eq 124 ]]; then
      eza -1 --color=always -- "$file" | head -n 200 || [[ ${pipe_status[0]} -eq 141 && ${pipe_status[1]} -eq 0 ]]
    elif [[ ${pipe_status[0]} -ne 141 || ${pipe_status[1]} -ne 0 ]]; then
      exit 1
    fi
  fi
  exit 0
fi

show_by_chafa() {
  local img="$1" w="$2" h="$3" bg="${4:-black}"
  if command -v chafa >/dev/null 2>&1; then
    chafa -f sixel -s "${w}x${h}" --animate off --polite on -t 1 --bg "$bg" "$img"
  else
    file -b -- "$file"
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

mime_type="$(file -b --mime-type -- "$file" 2>/dev/null || echo application/octet-stream)"

case "$mime_type" in
  application/pdf)
    if command -v pdftoppm >/dev/null 2>&1 && command -v chafa >/dev/null 2>&1; then
      pdftoppm -singlefile -png -r 100 "$file" 2>/dev/null | show_by_chafa - "$width" "$height"
    else
      file -b -- "$file"
    fi
    ;;
  application/x-7z-compressed)
    if command -v 7z >/dev/null 2>&1; then 7z l -- "$file"; else file -b -- "$file"; fi
    ;;
  application/x-tar | application/gzip | application/x-xz | application/zstd | application/x-bzip2)
    if tar -tvf "$file" 2>/dev/null; then :; else file -b -- "$file"; fi
    ;;
  application/zip)
    if command -v unzip >/dev/null 2>&1; then unzip -l -- "$file"; else file -b -- "$file"; fi
    ;;
  application/vnd.rar | application/x-rar)
    if command -v unrar >/dev/null 2>&1; then unrar l -- "$file"; else file -b -- "$file"; fi
    ;;
  image/svg+xml)
    show_by_chafa "$file" "$width" "$height" white
    ;;
  image/webp)
    if command -v magick >/dev/null 2>&1 && command -v chafa >/dev/null 2>&1; then
      tmp_img="$(mktemp --suffix=.png)"
      magick "${file}[0]" "$tmp_img" 2>/dev/null && show_by_chafa "$tmp_img" "$width" "$height"
    else
      file -b -- "$file"
    fi
    ;;
  image/*)
    show_by_chafa "$file" "$width" "$height"
    ;;
  video/* | audio/*)
    if command -v ffmpegthumbnailer >/dev/null 2>&1 && command -v chafa >/dev/null 2>&1; then
      tmp_img="$(mktemp --suffix=.png)"
      ffmpegthumbnailer -i "$file" -o "$tmp_img" -s 0 2>/dev/null && show_by_chafa "$tmp_img" "$width" "$height"
    else
      file -b -- "$file"
    fi
    ;;
  text/* | application/json | application/xml | application/javascript | application/x-shellscript | inode/x-empty)
    preview_bat "$file" "$width"
    ;;
  *)
    file -b -- "$file"
    ;;
esac
