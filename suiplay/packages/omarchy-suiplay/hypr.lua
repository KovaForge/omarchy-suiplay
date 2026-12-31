-- SuiPlay0X1: the panel is mounted in portrait, and Hyprland does not read the
-- kernel's panel orientation. Touch follows the screen by itself.
--
-- 1920x1200 at 1.5 is a 1280x800 desktop on 7 inches. A scale or rotation
-- chosen in Omarchy's display panel loads later and wins. A rule for eDP-1 in
-- ~/.config/hypr/monitors.lua loads earlier and does not.

-- The trial system lives on an external disk that can start other computers.
local file = io.open("/sys/class/dmi/id/product_name", "r")
local product = file and file:read("*l")
if file then
  file:close()
end

if product == "SuiPlay0X1" then
  hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.5, transform = 3 })
end
