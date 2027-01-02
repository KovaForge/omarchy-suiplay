-- SuiPlay0X1: the panel is mounted in portrait, and Hyprland does not read the
-- kernel's panel orientation. Touch does not follow the screen by itself, so it
-- gets the same turn. After choosing another rotation, change it here too.
--
-- 1920x1200 at 2 is a 960x600 desktop on a panel 151 mm wide, so a 44 px button
-- is 7 mm, about what phones use. At 1.5 it would be 5 mm. A scale or rotation
-- chosen in Omarchy's display panel loads later and wins. A rule for eDP-1 in
-- ~/.config/hypr/monitors.lua loads earlier and does not.

-- Do nothing on any other computer.
local file = io.open("/sys/class/dmi/id/product_name", "r")
local product = file and file:read("*l")
if file then
  file:close()
end

if product == "SuiPlay0X1" then
  hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 2, transform = 3 })
  hl.config({ input = { touchdevice = { transform = 3, output = "eDP-1" } } })
  -- A restart while dimmed would otherwise start dim.
  hl.on("hyprland.start", function()
    hl.exec_cmd("omarchy-suiplay-dim restore")
  end)
  -- The Quick Access button (F24), by key code: layouts name that key differently.
  -- Over a full screen app, which hides the top bar, it offers to close that app
  -- first, if the menu has that short menu: ours in Omarchy's file, or the owner's.
  -- On the lock screen it brings the on-screen keyboard up, should the pad be gone.
  hl.bind("code:202", hl.dsp.exec_cmd("omarchy-suiplay-dim restore; if [ \"$(omarchy-shell lock isLocked)\" = true ]; then busctl --user call sm.puri.OSK0 /sm/puri/OSK0 sm.puri.OSK0 SetVisible b true; elif [ \"$(hyprctl activewindow -j | jq -r .fullscreen)\" = 2 ] && grep -qs '^ *\"fullscreen\"' /usr/share/omarchy/default/omarchy/omarchy-menu.jsonc ~/.config/omarchy/extensions/omarchy-menu.jsonc; then omarchy-menu toggle fullscreen; else omarchy-menu toggle root; fi"), { locked = true, description = "Omarchy menu" })

  -- RC (F22) shows or hides that keyboard, also on the lock screen.
  -- Omarchy reads the same key as "touchpad on", which this device does not have.
  -- A keyboard that was already up when an app went full screen stays behind it,
  -- while still counting as shown. Hyprland draws a newly shown one above the app,
  -- so RC hides that one and shows it again.
  local function covered_by_full_screen()
    local window = hl.get_active_window()
    if not window or window.fullscreen ~= 2 then
      return false
    end
    for _, layer in ipairs(hl.get_layers()) do
      if layer.namespace == "osk" and layer.mapped and not layer.above_fullscreen then
        return true
      end
    end
    return false
  end
  local function keyboard_button()
    local osk = "sm.puri.OSK0 /sm/puri/OSK0 sm.puri.OSK0"
    local toggle = "case $(busctl --user get-property " .. osk .. " Visible) in 'b true') show=false ;; *) show=true ;; esac; busctl --user call " .. osk .. " SetVisible b $show"
    local again = "busctl --user call " .. osk .. " SetVisible b false; sleep 0.5; busctl --user call " .. osk .. " SetVisible b true"
    hl.exec_cmd("omarchy-suiplay-dim restore; " .. (covered_by_full_screen() and again or toggle))
  end
  hl.unbind("XF86TouchpadOn")
  hl.bind("code:200", keyboard_button, { locked = true, description = "On-screen keyboard" })

  -- Over a full screen app Hyprland draws that app alone, without the keyboard's
  -- layer. An app that is not quite opaque turns this shortcut off, so while the
  -- keyboard is up a full screen app is 99.9% opaque, and otherwise untouched.
  local see_through = hl.window_rule({ match = { fullscreen = true }, opacity = "0.999 override 0.999 override 0.999 override" })
  -- A reload of these settings can happen while the keyboard is up.
  local up = false
  for _, layer in ipairs(hl.get_layers()) do
    up = up or (layer.namespace == "osk" and layer.mapped)
  end
  see_through:set_enabled(up)
  hl.on("layer.opened", function(layer)
    if layer.namespace == "osk" then
      see_through:set_enabled(true)
    end
  end)
  hl.on("layer.closed", function(layer)
    if layer.namespace == "osk" then
      see_through:set_enabled(false)
    end
  end)

  -- Cordial starts full screen and counts as a game, so the screen stays awake.
  -- Idle is set here too, because Omarchy's rule for the game tag loads earlier.
  hl.window_rule({ match = { class = "^Cordial$" }, fullscreen = true, tag = "+game", idle_inhibit = "fullscreen" })

  -- The on-screen keyboard (squeekboard, namespace "osk") is shown above the lock
  -- screen and takes touches there (2), so the password can be typed. The rule
  -- is Omamobile's.
  hl.layer_rule({ match = { namespace = "^osk$" }, above_lock = 2, no_anim = true })
  -- Programs tell the keyboard about a text field through Wayland, not fcitx5.
  hl.env("INPUT_METHOD", "none")
  hl.env("QT_IM_MODULE", "wayland")
  hl.env("SDL_IM_MODULE", "none")
  hl.env("XMODIFIERS", "@im=none")
end
