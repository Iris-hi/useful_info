# GuiClickOutside

Closes a ScreenGui when the player clicks or taps anywhere outside it, with an optional close animation.

## Usage

Put the module in `StarterPlayerScripts` and require it from a LocalScript.

```luau
local GuiClickOutside = require(script.Parent.GuiClickOutside)
local playerGui = game.Players.LocalPlayer:WaitForChild("PlayerGui")

GuiClickOutside.register(playerGui:WaitForChild("Store"), "animate_up")
GuiClickOutside.register(playerGui:WaitForChild("Settings"))
```

## API

| Function | |
| --- | --- |
| `register(screenGui, closeType?)` | Start watching a gui. Calling it again changes the close type. |
| `unregister(screenGui)` | Stop watching it. This also happens automatically when the gui is destroyed. |
| `close(screenGui)` | Run the close animation yourself, for example from an X button. |
| `addCustomHandler(name, handler)` | Add your own close type. `handler(screenGui)` should set `Enabled = false` once it's done. |

## Close types

| Type | Effect |
| --- | --- |
| `default`, `instant` | Disables straight away |
| `animate_up`, `animate_down` | Slides off the top or bottom |
| `slide_left`, `slide_right` | Slides off the side |
| `scale_down` | Shrinks to nothing |
| `fade_out` | Fades out the frame and all of its children |

Animations play on the first `Frame` directly inside the ScreenGui. If there isn't one, the gui just gets disabled.

When the gui is disabled, the frame's position, size, rotation and transparency are put back to how they were before the animation, so it looks normal the next time it opens. This works for custom handlers too.

## Notes

- Clicks that another gui already handled (`gameProcessedEvent`), like pressing a button in a different menu, don't close anything.
- Mouse and touch both work.
