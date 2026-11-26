# MiniAddonNest Forever

A lightweight, minimalist minimap button collector for World of Warcraft: Forever.

> One nest. All your addon buttons. Nothing else.

Click the round four-diamond medallion near the minimap to open or close the flyout. MiniAddonNest collects visible LibDBIcon buttons and custom shortcuts named `<AddonName>MinimapButton` when the matching addon is loaded and owns a button directly on the minimap. The flyout shows up to 20 buttons in one view when space permits. Use the arrows when more pages are available. Collected buttons retain their clicks and tooltips. Dragging is disabled while a button is in the flyout.

Right-click the medallion to unlock it, then drag it with the left mouse button. Right-click again to lock it in place. Its position and lock state are saved across reloads.

During combat, you can open the flyout and browse the buttons already collected. The flyout stays open if combat starts while you are browsing. Collection and medallion movement resume out of combat.

Hidden buttons keep their owners' visibility settings. Protected controls, map pins and custom shortcuts with unrecognized names stay where their addons put them. See the [client test steps](../../docs/compatibility.md#test-multiple-buttons).

| Project | Value |
| --- | --- |
| Addon folder and TOC name | `MiniAddonNest` |
| Proposed CurseForge slug | `miniaddonnest-forever` |
| CurseForge category | Map & Minimap |
| Required dependencies | None |
| License | [MIT](../../LICENSE) |

See the [changelog](CHANGELOG.md) and the [development guide](../../docs/development.md).
