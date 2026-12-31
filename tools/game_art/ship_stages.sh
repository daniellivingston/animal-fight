#!/bin/sh
# ship_stages.sh [scene] names...: builds and ships stages, four at a time ("scene": only the .tscn and .tres)
cd "$(dirname "$0")" || exit 1
export GAME="${GAME:-$(cd ../.. && pwd)}"
mode=
[ "$1" = scene ] && { mode=scene; shift; }
[ $# = 0 ] && set -- serengeti arctic himalaya outback yellowstone angkor tokyo fenway
mkdir -p mesh out glb
# The scenery comes from the concept scenes.
for f in ../concept_art/mesh/*.npz; do [ -e "mesh/${f##*/}" ] || ln -s "../$f" mesh/; done
printf '%s\n' "$@" | xargs -P4 -I{} sh -c "${PYTHON:-python} stage_build.py $mode {} > out/b_{}.txt 2>&1 || tail -5 out/b_{}.txt"
