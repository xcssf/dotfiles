-- Hammerspoon glue for Amethyst.
--
-- Problem: some apps disappear from the screen on Cmd+Q, but Amethyst can miss
-- the window-close/app-quit accessibility event. The layout then keeps a stale
-- slot until Amethyst is forced to rescan windows.
--
-- Fix: when an app terminates, wait briefly for macOS to finish removing its
-- windows, then press Amethyst's "reevaluate-windows" shortcut.

local amethystReevaluateModifiers = { "cmd", "alt" }
local amethystReevaluateKey = "z" -- Amethyst's reevaluate-windows is keycode 13 = "z" on AZERTY (⌘⌥Z)
local reevaluateDelaysSeconds = { 0.2, 1.0 } -- second press catches slow window teardown

-- Enable the `hs` command-line tool to talk to this running Hammerspoon config.
-- This is useful for `hs -c 'hs.reload()'` after editing the file.
hs.ipc.cliInstall()

local reevaluateTimers = {}
local function reevaluateAmethyst()
  -- Debounce: several events (e.g. quitting an app with many windows) -> one burst of keypresses.
  for _, t in ipairs(reevaluateTimers) do t:stop() end
  reevaluateTimers = {}
  for _, delay in ipairs(reevaluateDelaysSeconds) do
    table.insert(reevaluateTimers, hs.timer.doAfter(delay, function()
      hs.eventtap.keyStroke(amethystReevaluateModifiers, amethystReevaluateKey, 0)
    end))
  end
end

local appWatcher = hs.application.watcher.new(function(_, eventType)
  if eventType == hs.application.watcher.terminated then
    reevaluateAmethyst()
  end
end)

appWatcher:start()

-- Open new windows on the screen the mouse is on (where you currently are),
-- instead of the screen the window was last closed on.
local newWindowFilter = hs.window.filter.new(nil)
newWindowFilter:subscribe(hs.window.filter.windowCreated, function(win)
  if not win or not win:isStandard() then return end
  local target = hs.mouse.getCurrentScreen()
  if target and win:screen():id() ~= target:id() then
    win:moveToScreen(target, false, true)
  end
end)

-- Closing a window without quitting the app (e.g. System Settings) never fires
-- the terminated event above, so retile on window close too.
newWindowFilter:subscribe(hs.window.filter.windowDestroyed, reevaluateAmethyst)

hs.notify.new({ title = "Hammerspoon", informativeText = "Config loaded", withdrawAfter = 3 }):send()
