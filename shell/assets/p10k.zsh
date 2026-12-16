# LegShell → Powerlevel10k: the zsh prompt in the shell's theme colors.
#
# In ~/.zshrc, after `source ~/.p10k.zsh`:
#   source ~/.config/quickshell/legshell/assets/p10k.zsh
#
# p10k configs (the wizard's too) color everything with the terminal's 256
# colors: numbers in POWERLEVEL9K_*_FOREGROUND / _BACKGROUND / _COLOR, and
# %123F / %F{123} codes in the other settings (the frame, separators,
# content expansions) and in my_git_formatter. The shell writes, for each of
# the 256, the theme's color with the same role to
# ~/.config/legshell/p10k-colors.zsh (services/AppThemes.qml,
# theme/AppTemplates.js p10k()); this swaps them in. ~/.p10k.zsh isn't
# changed: the values it set are kept here, and each new theme maps from them.
#
# Live: before each prompt it checks whether that file changed (another
# theme, light/dark) and, if so, maps again and runs `p10k reload`. When the
# file is gone (Configurações → Aplicativos → Tema dos apps → zsh off), it puts
# ~/.p10k.zsh's own colors back.

zmodload -F zsh/stat b:zstat 2>/dev/null

typeset -g  _legshell_p10k_file=${XDG_CONFIG_HOME:-$HOME/.config}/legshell/p10k-colors.zsh
typeset -g  _legshell_p10k_stamp=
typeset -gA _legshell_p10k_orig     # setting → its value from ~/.p10k.zsh
typeset -g  _legshell_p10k_git=     # my_git_formatter as ~/.p10k.zsh defined it

# $1 with its %123F / %123K / %F{123} / %K{123} codes swapped → $REPLY
function _legshell_p10k_swap() {
  emulate -L zsh -o extended_glob
  local s=$1
  s=${s//(#b)%([0-9]##)([FK])/%${match[2]}\{${legshell_p10k_colors[${match[1]}]:-${match[1]}}\}}
  s=${s//(#b)%([FK])\{([0-9]##)\}/%${match[1]}\{${legshell_p10k_colors[${match[2]}]:-${match[2]}}\}}
  REPLY=$s
}

function _legshell_p10k_apply() {
  emulate -L zsh -o extended_glob
  [[ -r $_legshell_p10k_file ]] && source $_legshell_p10k_file || return 1
  local name value
  # The first time: remember the settings that hold colors
  if (( ! ${#_legshell_p10k_orig} )); then
    for name in ${(k)parameters[(I)POWERLEVEL9K_*]}; do
      [[ ${parameters[$name]} == scalar* ]] || continue
      value=${(P)name}
      if [[ $name == *(FOREGROUND|BACKGROUND|COLOR) && $value == <0-255> ]] ||
         [[ $value == *%(<0-255>[FK]|[FK]\{<0-255>\})* ]]; then
        _legshell_p10k_orig[$name]=$value
      fi
    done
    (( $+functions[my_git_formatter] )) && _legshell_p10k_git=$functions[my_git_formatter]
  fi
  for name value in ${(kv)_legshell_p10k_orig}; do
    if [[ $value == <0-255> ]]; then
      typeset -g $name=${legshell_p10k_colors[$value]:-$value}
    else
      _legshell_p10k_swap $value
      typeset -g $name=$REPLY
    fi
  done
  if [[ -n $_legshell_p10k_git ]]; then
    _legshell_p10k_swap $_legshell_p10k_git
    functions[my_git_formatter]=$REPLY
  fi
}

# ~/.p10k.zsh's own values back
function _legshell_p10k_restore() {
  local name value
  for name value in ${(kv)_legshell_p10k_orig}; do typeset -g $name=$value; done
  [[ -n $_legshell_p10k_git ]] && functions[my_git_formatter]=$_legshell_p10k_git
}

# Before each prompt: the file changed → map again and reload p10k; the
# file is gone → p10k's own colors again
function _legshell_p10k_check() {
  local -a stamp
  if ! zstat -A stamp +mtime -- $_legshell_p10k_file 2>/dev/null; then
    if [[ -n $_legshell_p10k_stamp ]]; then
      _legshell_p10k_stamp=
      _legshell_p10k_restore
      (( $+functions[p10k] )) && p10k reload
    fi
    return 0
  fi
  [[ $stamp[1] == $_legshell_p10k_stamp ]] && return 0
  _legshell_p10k_stamp=$stamp[1]
  _legshell_p10k_apply || return 0
  # Loading ~/.zshrc p10k hasn't started yet: it reads the colors on its own
  (( _legshell_p10k_started )) && (( $+functions[p10k] )) && p10k reload
  return 0
}

_legshell_p10k_check
typeset -g _legshell_p10k_started=1
autoload -Uz add-zsh-hook
add-zsh-hook precmd _legshell_p10k_check
