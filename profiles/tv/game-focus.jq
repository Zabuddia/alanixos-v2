# Sway reports app_id for Wayland and window class for Xwayland.
first(.. | objects | select(.focused and (.type == "con" or .type == "floating_con"))) // {}
| (.app_id // .window_properties.class // "" | ascii_downcase) as $app
| (.name // "") as $title
| if $app | test("^steam_app_[0-9]+$") then
    "steam"
  elif $app | test("(^|[.])(dolphin-emu|eden)$") then
    # Only game titles contain the separator. Leave the library navigable.
    if $title | contains(" | ") then "native" else "desktop" end
  elif $app | test("(^|[.])(ryujinx|ryubing)$") then
    # Ryubing appends the game's title ID and architecture during emulation.
    if $title | test("[(][[:xdigit:]]{16}[)] [(][0-9]+-bit[)]$") then "guide" else "desktop" end
  # Fullscreen videos still need desktop controls. Hand off by app identity.
  elif $app | test("^(kodi|retroarch|steam|steamwebhelper|heroic|com[.]heroicgameslauncher[.]hgl|azahar|melonds)$") then
    "native"
  else
    "desktop"
  end
