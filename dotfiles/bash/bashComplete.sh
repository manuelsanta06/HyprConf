complete -cf nvrun

# makes pls works as sudo does
_comp_load sudo
complete -F _comp_cmd_sudo pls

_rwallpaper_complete(){
  local cur prev words cword
  _comp_initialize -- "$@" || return
  ((cword==1)) || return
  _comp_compgen -C "$HOME/resources/wallpapers" filedir 'jpg|jpeg|png|webp|gif'
}

complete -F _rwallpaper_complete rWallpaper.sh
