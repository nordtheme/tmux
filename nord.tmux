# Copyright (c) 2016-present Sven Greb <development@svengreb.de>
# This source code is licensed under the MIT license found in the license file.

NORD_TMUX_COLOR_THEME_FILE=src/nord.conf
NORD_TMUX_VERSION=0.3.0
NORD_TMUX_STATUS_CONTENT_FILE="src/nord-status-content.conf"
NORD_TMUX_STATUS_CONTENT_NO_PATCHED_FONT_FILE="src/nord-status-content-no-patched-font.conf"
NORD_TMUX_STATUS_CONTENT_OPTION="@nord_tmux_show_status_content"
NORD_TMUX_STATUS_CONTENT_DATE_FORMAT="@nord_tmux_date_format"
NORD_TMUX_NO_PATCHED_FONT_OPTION="@nord_tmux_no_patched_font"
_current_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

__cleanup() {
  unset -v NORD_TMUX_COLOR_THEME_FILE NORD_TMUX_VERSION
  unset -v NORD_TMUX_STATUS_CONTENT_FILE NORD_TMUX_STATUS_CONTENT_NO_PATCHED_FONT_FILE
  unset -v NORD_TMUX_STATUS_CONTENT_OPTION NORD_TMUX_NO_PATCHED_FONT_OPTION
  unset -v NORD_TMUX_STATUS_CONTENT_DATE_FORMAT
  unset -v _current_dir
  unset -f __set_alert_reversed __load __cleanup
  tmux set-environment -gu NORD_TMUX_STATUS_TIME_FORMAT
  tmux set-environment -gu NORD_TMUX_STATUS_DATE_FORMAT
  tmux set-environment -gu NORD_TMUX_WINDOW_BG
  tmux set-environment -gu NORD_TMUX_TRANSITION_COLOR
}

__set_alert_reversed() {
  local alert_style=$(tmux show-option -gqv "$1")
  if [ -z "$alert_style" ] || [[ "$alert_style" == *"reverse"* ]]; then
    tmux set-option -gq "$2" 1
  else
    tmux set-option -gq "$2" 0
  fi
}

__load() {
  tmux source-file "$_current_dir/$NORD_TMUX_COLOR_THEME_FILE"

  local status_content=$(tmux show-option -gqv "$NORD_TMUX_STATUS_CONTENT_OPTION")
  local no_patched_font=$(tmux show-option -gqv "$NORD_TMUX_NO_PATCHED_FONT_OPTION")
  local date_format=$(tmux show-option -gqv "$NORD_TMUX_STATUS_CONTENT_DATE_FORMAT")

  # Any of these three can be set as "reverse" which flips the fg/bg colors
  __set_alert_reversed "window-status-activity-style" "@nord_tmux_activity_reversed"
  __set_alert_reversed "window-status-bell-style" "@nord_tmux_bell_reversed"
  __set_alert_reversed "window-status-silence-style" "@nord_tmux_silence_reversed"

  # This will be "1" if there is any alert (activity, bell, or silence)
  local alert_check='#{?window_activity_flag,1,#{?window_bell_flag,1,#{?window_silence_flag,1,0}}}'

  # These will be "1" if their flag is "1" and they are set as "reverse"
  local activity_reversed='#{?window_activity_flag,#{@nord_tmux_activity_reversed},0}'
  local bell_reversed='#{?window_bell_flag,#{@nord_tmux_bell_reversed},0}'
  local silence_reversed='#{?window_silence_flag,#{@nord_tmux_silence_reversed},0}'

  # If any of the three styles is "reversed", this will be "1".
  local alert_reversed="#{?${activity_reversed},1,#{?${bell_reversed},1,#{?${silence_reversed},1,0}}}"
  local window_bg="#{?${alert_check},#{?${alert_reversed},black,brightblack},brightblack}"
  local transition_color="#{?${alert_check},#{?${alert_reversed},white,black},black}"

  tmux set-environment -g NORD_TMUX_WINDOW_BG "$window_bg"
  tmux set-environment -g NORD_TMUX_TRANSITION_COLOR "$transition_color"

  if [ "$(tmux show-option -gqv "clock-mode-style")" == '12' ]; then
    tmux set-environment -g NORD_TMUX_STATUS_TIME_FORMAT "%I:%M %p"
  else
    tmux set-environment -g NORD_TMUX_STATUS_TIME_FORMAT "%H:%M"
  fi

  if [ -z "$date_format" ]; then
    tmux set-environment -g NORD_TMUX_STATUS_DATE_FORMAT "%Y-%m-%d"
  else
    tmux set-environment -g NORD_TMUX_STATUS_DATE_FORMAT "$date_format"
  fi

  if [ "$status_content" != "0" ]; then
    if [ "$no_patched_font" != "1" ]; then
      tmux source-file "$_current_dir/$NORD_TMUX_STATUS_CONTENT_FILE"
    else
      tmux source-file "$_current_dir/$NORD_TMUX_STATUS_CONTENT_NO_PATCHED_FONT_FILE"
    fi
  fi
}

__load
__cleanup
