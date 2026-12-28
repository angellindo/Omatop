-- Omarchy 4.0 "Quattro" Hyprland window rule for OmaTop
-- Copy or include from ~/.config/hypr/hyprland.lua (or default/hypr/apps/system.lua)
-- Recommended binding: Super + Shift + T (replaces default btop Activity Monitor)

o.windowrule({
  tag = "+floating-window",
  match = { class = "^(org\\.omarchy\\.omatop|omatop|OmaTop)$" },
  float = true,
  center = true,
  size = { 1080, 760 },
})
