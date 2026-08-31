#!/bin/zsh
set -euo pipefail

project_root="${0:A:h:h}"
asset_tmp="/private/tmp/roguelike-runtime-assets"
effect_board="$project_root/assets/concepts/combat-effects-items-board-v1.png"
gameplay_board="$project_root/assets/concepts/gameplay-screen-v1.png"
screen_reference="/Users/fengxiong/Documents/ChatGPT Image 2026年8月30日 下午08_52_46.png"

mkdir -p "$asset_tmp"
mkdir -p "$project_root/assets/runtime/ui"
mkdir -p "$project_root/assets/runtime/portraits"
mkdir -p "$project_root/assets/runtime/icons/items"
mkdir -p "$project_root/assets/runtime/icons/skills"
mkdir -p "$project_root/assets/runtime/effects"

make_alpha_crop() {
  local source_path="$1"
  local output_path="$2"
  local crop_spec="$3"
  local width="$4"
  local height="$5"
  local low="$6"
  local high="$7"
  local asset_name="${output_path:t:r}"
  local crop_path="$asset_tmp/$asset_name-crop.png"
  local input_raw="$asset_tmp/$asset_name-in.rgba"
  local output_raw="$asset_tmp/$asset_name-out.rgba"

  ffmpeg -loglevel error -y -i "$source_path" -vf "crop=$crop_spec" "$crop_path"
  ffmpeg -loglevel error -y -i "$crop_path" -f rawvideo -pix_fmt rgba "$input_raw"
  node "$project_root/scripts/dark-luma-alpha.js" "$input_raw" "$output_raw" "$width" "$height" "$low" "$high"
  ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s "${width}x${height}" -i "$output_raw" -frames:v 1 -update 1 "$output_path"
}

# Gold title art from the supplied generated gameplay reference.
make_alpha_crop "$screen_reference" "$project_root/assets/runtime/ui/roguelite-logo.png" "430:180:0:0" 430 180 8 60

# Exact player portraits already composed for the HUD style.
ffmpeg -loglevel error -y -i "$screen_reference" -vf "crop=90:96:3:172" "$project_root/assets/runtime/portraits/white.png"
ffmpeg -loglevel error -y -i "$screen_reference" -vf "crop=90:96:3:277" "$project_root/assets/runtime/portraits/calico.png"
ffmpeg -loglevel error -y -i "$gameplay_board" -vf "crop=100:104:18:302" "$project_root/assets/runtime/portraits/maid.png"

# Individual inventory icons.  The luma-derived alpha removes the black board
# without baking neighbouring assets into each Godot button.
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/coins.png" "160:175:160:555" 160 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/cyan-crystal.png" "105:175:310:555" 105 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/violet-crystal.png" "105:175:410:555" 105 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/leaves.png" "120:175:500:555" 120 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/potion.png" "115:175:615:555" 115 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/paw-token.png" "120:175:740:555" 120 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/sword.png" "135:175:855:555" 135 175 6 58
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/items/shield.png" "135:175:1095:555" 135 175 6 58

# Three large circular skill emblems used by both the HUD and upgrade cards.
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/skills/gold-claw.png" "190:190:15:810" 190 190 5 54
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/skills/violet-vortex.png" "190:190:200:810" 190 190 5 54
make_alpha_crop "$effect_board" "$project_root/assets/runtime/icons/skills/ice-crystal.png" "190:190:385:810" 190 190 5 54

# Standalone rendered attack layers; these replace wide atlas guesses.
make_alpha_crop "$effect_board" "$project_root/assets/runtime/effects/gold-arc.png" "456:235:1080:0" 456 235 5 52
make_alpha_crop "$effect_board" "$project_root/assets/runtime/effects/violet-burst.png" "390:235:255:175" 390 235 5 52
make_alpha_crop "$effect_board" "$project_root/assets/runtime/effects/ice-burst.png" "470:270:720:165" 470 270 5 52

echo "Runtime image assets built under assets/runtime"
