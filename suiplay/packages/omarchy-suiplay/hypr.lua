-- SuiPlay0X1: the panel is mounted in portrait, and Hyprland does not read the
-- kernel's panel orientation. Touch follows the screen by itself.
--
-- 1920x1200 at 1.5 is a 1280x800 desktop on 7 inches. A scale or rotation
-- chosen in Omarchy's display panel loads later and wins.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.5, transform = 3 })
