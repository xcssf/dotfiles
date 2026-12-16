-- Hammerspoon glue for Amethyst.
--
-- Problem: some apps disappear from the screen on Cmd+Q, but Amethyst can miss
-- the window-close/app-quit accessibility event. The layout then keeps a stale
-- slot until Amethyst is forced to rescan windows.
--
-- Fix: when an app terminates, wait briefly for macOS to finish removing its
-- windows, then press Amethyst's "reevaluate-windows" shortcut.

local amethystReevaluateModifiers = { "cmd", "alt" }
local amethystReevaluateKey = "z"
local reevaluateDelaySeconds = 0.25

-- Enable the `hs` command-line tool to talk to this running Hammerspoon config.
-- This is useful for `hs -c 'hs.reload()'` after editing the file.
hs.ipc.cliInstall()

local function reevaluateAmethyst()
  hs.timer.doAfter(reevaluateDelaySeconds, function()
    hs.eventtap.keyStroke(amethystReevaluateModifiers, amethystReevaluateKey, 0)
  end)
end

local appWatcher = hs.application.watcher.new(function(_, eventType)
  if eventType == hs.application.watcher.terminated then
    reevaluateAmethyst()
  end
end)

appWatcher:start()

hs.alert.show("Hammerspoon: Amethyst auto-reevaluate enabled")
