#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-
#
# Porter-Duff is the intuitive opacity blend-mode.
# It's thus also the default for CSS/SVG.


function porter_duff_source_over_rgba255 () {
  local -A DST=() SRC=()
  local CH= # color channel
  for CH in r g b a ; do DST[$CH]="${1:-0}"; shift || true; done
  local SRC_W= DST_W= W_SUM= # W = weight
  local W_RUP= # RUP = "round up" = half divisor, to save 2 divisions.
  while [ "$#" -ge 4 ]; do
    for CH in r g b a ; do SRC[$CH]="${1:-0}"; shift || true; done
    # Straight (non-premultiplied) source-over.
    # SRC_W and DST_W are the source and destination weights in the output
    # alpha, scaled by 255 so the color division stays exact.
    #   outA = ( SRC_W + DST_W ) / 255
    #   outC = ( Cs * SRC_W + Cd * DST_W ) / ( SRC_W + DST_W )
    [ "${SRC[a]}" -ge 1 ] || continue
    (( SRC_W = SRC[a] * 255 , DST_W = DST[a] * ( 255 - SRC[a] ) ,
      W_SUM = SRC_W + DST_W, W_RUP = W_SUM / 2 , 1 ))
    for CH in r g b ; do
      (( DST[$CH] = ( SRC[$CH]*SRC_W + DST[$CH]*DST_W + W_RUP ) / W_SUM , 1 ))
      : 'Reviewers: If you need a quick check whether bash understands:' ||
        ( function f () { local KEY='foo'; local -A DICT=( [$KEY]=4 );
          (( DICT[$KEY] = 80 / DICT[$KEY] , 1 )); unset KEY; local -p; }; f )
        # -> DICT=([foo]="20" ) -> works.
    done
    (( DST[a] = ( W_SUM + 127 ) / 255 , 1 ))
  done
  echo "${DST[r]} ${DST[g]} ${DST[b]} ${DST[a]}"
}


function porter_duff_source_over_rgba255__test () {
  local BLK='  0   0   0 255' # black
  local SKY=' 64 128 255 255' # skyblue
  local WHT='255 255 255 255' # white
  local FOG='128 128 128  64' # grey, 1/4 opacity
  local ARA=' 32   0  64 128' # arachnid-view tint
  local PPM_BUF='P3:8 6:255'
  local LIST=(
    BLK
    BLK+FOG
    BLK+FOG+FOG
    BLK+FOG+FOG+FOG
    WHT
    WHT+ARA
    WHT+ARA+ARA
    WHT+ARA+ARA+ARA
    .
    SKY
    SKY+FOG
    SKY+FOG+FOG
    SKY+FOG+FOG+FOG
    ARA
    ARA+ARA
    ARA+ARA+ARA
    ARA+ARA+ARA+ARA
    .
    FOG
    FOG+FOG
    FOG+FOG+FOG
    FOG+FOG+FOG+FOG
    FOG+FOG+SKY+FOG
    FOG+FOG+FOG+SKY
    FOG+FOG+BLK+FOG
    FOG+FOG+FOG+BLK
    .
    )
  set -- "${LIST[@]}"
  LIST=()
  local RGBA_LINE='%- 3u %- 3u %- 3u % 3u\n'
  local FORMULA= VAL= COLOR_BUF= ALPHA_BUF= PX_SEP='   '
  while [ "$#" -ge 1 ]; do case "$1" in
    '#'* ) echo "$1"; shift;;
    [A-Za-z]* )
      FORMULA="$1"; shift
      eval VAL='"$'"${FORMULA//+/' $'}"'"'
      VAL="$( "${FUNCNAME%__*}" $VAL )"
      VAL="$(printf -- "$RGBA_LINE" $VAL)"
      COLOR_BUF+="${VAL:0:12}$PX_SEP"
      VAL="${VAL:11}"
      ALPHA_BUF+="$PX_SEP$VAL$VAL$VAL" # write as grey, white = opaque.
      ;;
    . )
      VAL=":${COLOR_BUF%$PX_SEP }:${ALPHA_BUF#$PX_SEP }"
      PPM_BUF+=":$VAL"; echo "${VAL//:/$'\n'}"
      COLOR_BUF=; ALPHA_BUF=; shift;;
    * ) echo E: "Unexpedted test case: '$1'" >&2; return 4;;
  esac; done

  local SAVE="tmp.$FUNCNAME.ppm"
  echo "${PPM_BUF//:/$'\n'}" >"$SAVE"
  [ -z "$DISPLAY" ] || : >(
    exec display -interpolate nearest -filter point -resize 5000% -- "$SAVE")
  sleep 0.2s
}








[ "$#" == 0 ] && porter_duff_source_over_rgba255__test ||
  porter_duff_source_over_rgba255 "$@"; exit $?
