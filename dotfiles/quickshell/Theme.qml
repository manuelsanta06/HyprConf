pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton{
  id:root

  property color background:"#000000"
  property color foreground:"#ffffff"
  property color accent:    "#ffffff"
  property color accentFor: "#ffffff"
  property color accentAlt: "#ffffff"

  property color surface:"#1e1e2e"
  property color muted:"#a6adc8"
  property color outline:"#45475a"
  property color error:"#f38ba8"
  property color errorFor:"#11111b"
  property color accentAltFor:"#11111b"

  FileView{
    id:colorsFile

    path:Quickshell.env("HOME")+"/.config/quickshell/theme/matugen.json"

    watchChanges:true

    onFileChanged:reload()

    function applyColors(){
      try{
        const colors=JSON.parse(text())

        root.background = colors.background
        root.foreground = colors.foreground
        root.accent     = colors.accent
        root.accentFor  = colors.accent_foreground
        root.accentAlt  = colors.accent_alt
        root.surface=colors.surface??colors.background
        root.muted=colors.muted??colors.foreground
        root.outline=colors.outline??colors.foreground
        root.error=colors.error??"#f38ba8"
        root.errorFor=colors.on_error??colors.background
        root.accentAltFor=colors.on_accent_alt??colors.accent_foreground

      }catch(error){
        console.log("Theme: error loading colors:",error)
      }
    }

    onLoaded:applyColors()
    onTextChanged:applyColors()
  }
}
