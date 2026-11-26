# MiniAddonNest Forever

Collect third-party minimap buttons in a single flyout. Use LibDBIcon registration and evidence of ownership for custom shortcuts. Preserve map pins, Blizzard controls and each addon's own visibility setting.

## Behavior

- Create one minimap button and a flyout that arranges collected icons automatically.
- Discover LibDBIcon buttons automatically. Discover custom buttons only when there is clear evidence that they belong to a third-party addon.
- Handle addons that load later. Deduplicate buttons and preserve their original clicks and tooltips.
- Leave Blizzard's own minimap elements alone. Defer unsafe changes until combat ends.

## Limits

- Keep configuration menus, profiles, statistics, telemetry and optional customization out of scope.
- Keep the addon focused on grouping minimap buttons. Require no runtime dependencies, including LibDBIcon.
- Avoid permanent `OnUpdate` scans and unnecessary changes to global APIs.
