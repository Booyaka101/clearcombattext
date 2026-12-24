<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/banner-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset=".github/assets/banner-light.svg">
    <img alt="ClearCombatText: Readable scrolling combat text under the secret-value API with attribution, grouping, and clear crits." src=".github/assets/banner-light.svg" width="100%">
  </picture>

  <br><br>

  <a href="#quick-start"><picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/btn-1-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset=".github/assets/btn-1-light.svg">
    <img alt="Quick Start" src=".github/assets/btn-1-light.svg" height="34">
  </picture></a>&nbsp;
  <a href="https://github.com/Booyaka101/clearcombattext/releases/latest"><picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/btn-2-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset=".github/assets/btn-2-light.svg">
    <img alt="Release v0.4.1" src=".github/assets/btn-2-light.svg" height="34">
  </picture></a>&nbsp;
  <a href="#commands"><picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/assets/btn-3-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset=".github/assets/btn-3-light.svg">
    <img alt="Commands" src=".github/assets/btn-3-light.svg" height="34">
  </picture></a>

  <br><br>

  <a href="https://github.com/Booyaka101/clearcombattext/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/Booyaka101/clearcombattext/ci.yml?branch=main&style=flat-square&label=CI&labelColor=181816&color=1f6f4a"></a>
  <a href="https://github.com/Booyaka101/clearcombattext/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/Booyaka101/clearcombattext?style=flat-square&label=RELEASE&labelColor=181816&color=c24d2c"></a>
  <a href="#reference"><img alt="WoW Interface" src="https://img.shields.io/badge/INTERFACE-16001%20%7C%20120100%20%7C%20120105-5c5a54?style=flat-square&labelColor=181816"></a>
  <a href="LICENSE"><img alt="License MIT" src="https://img.shields.io/badge/LICENSE-MIT-5c5a54?style=flat-square&labelColor=181816"></a>

  <br><br>

  <sub>
    <a href="#quick-start">Quick Start</a>&nbsp;&middot;&nbsp;<a href="#pipeline">Pipeline</a>&nbsp;&middot;&nbsp;<a href="#secret-safety">Secret Safety</a>&nbsp;&middot;&nbsp;<a href="#telemetry">Telemetry</a>&nbsp;&middot;&nbsp;<a href="#commands">Commands</a>&nbsp;&middot;&nbsp;<a href="#reference">Reference</a>
  </sub>
</div>

<br>

ClearCombatText uses Blizzard's `C_CombatText` API to display incoming combat text for your player or vehicle. It separates damage taken from heals and gains, keeps crits readable, and never reads the combat log, reconstructs outgoing per-spell damage, or bypasses secret-value restrictions.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/demo-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/demo-light.svg">
  <img alt="ClearCombatText terminal test replay" src=".github/assets/demo-light.svg" width="100%">
</picture>

<br><br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/divider-light.svg">
  <img alt="" src=".github/assets/divider-light.svg" width="100%">
</picture>

## Quick Start

Install the latest stable release (`v0.4.1`) from [Releases](https://github.com/Booyaka101/clearcombattext/releases/latest) into your WoW `Interface/AddOns/ClearCombatText` folder (or install the `0.5.0` beta prerelease only if testing Forever Beta or Midnight changes).

```text
/cct config        # Open settings; edits save immediately and preview live
/cct test          # Preview sample events even while disabled
/cct anchor        # Unlock both scroll areas (repeat to lock both)
/cct blizz         # Explicitly toggle Blizzard's own floating combat text
```

> Turn Blizzard's own floating combat text off (`Interface > Combat`) or you will see both streams. ClearCombatText only modifies Blizzard settings when you explicitly run `/cct blizz`.

### What you get

- **Two independent scroll areas.** Damage taken and harmful effects start on the left; heals, resources, and other gains start on the right. Move either area separately and choose its scroll direction.
- **Public-value consolidation.** Repeats within 0.45 seconds of the first hit merge into a sum: three `340` hits become `1020 x3`. Secret amounts display individually and resource kinds consolidate separately.
- **Crits you can see.** Criticals render larger with a pop, in their own color.
- **Combat vocabulary.** Direct and periodic heals, shields, mitigation, avoidance, resource gains, aura gains and fades, and combat enter/leave.
- **Predictable spacing.** Vertical text stacks ahead of newer lines; horizontal text uses separate rows. Layout never measures widgets that displayed secrets.
- **Visual settings.** Font, outline, shadow, opacity, crit emphasis, and optional area colors, with previews and independent duration, travel, and spacing controls. The panel scales to fit the screen; hex color drafts survive unrelated edits (`Apply` saves, `Escape` discards).
- **Noise controls.** Toggle periodic damage/healing, resources, auras, avoidance, and combat-state notifications using public event categories.
- **Presets and profiles.** `Readable`, `Minimal`, and `Healer` presets retain positions. Up to ten named profiles also save both positions and directions; overwrite and delete require confirmation in the panel, while explicit slash commands act immediately.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/divider-light.svg">
  <img alt="" src=".github/assets/divider-light.svg" width="100%">
</picture>

## Pipeline

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/pipeline-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/pipeline-light.svg">
  <img alt="ClearCombatText architecture pipeline" src=".github/assets/pipeline-light.svg" width="100%">
</picture>

Every incoming event passes through public category filtering before touching payloads. `issecretvalue()` gates consolidation so only confirmed public values merge inside a fixed 0.45s window. Secret numeric amounts stay on static event colors because Blizzard marks `LuaColorCurveObject:Evaluate` and `EvaluateUnpacked` as `AllowedWhenUntainted`, while secret mitigation critical flags still use `C_CurveUtil.EvaluateColorFromBoolean` (`AllowedWhenTainted`) with zero Lua branching before entering the pooled incoming or gains stream.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/divider-light.svg">
  <img alt="" src=".github/assets/divider-light.svg" width="100%">
</picture>

## Secret Safety

```diff
- Raw incoming hits:   340, 340, 340 (within 0.45s, public)
+ Consolidated line:   1020 x3

- Unsafe Lua path:     compare, measure, or add secret payloads in Lua
+ ClearCombatText:     pass secrets straight to FontString, static amount colors, EvaluateColorFromBoolean for crit flags
```

| Payload type | Consolidation | Color selection | Layout measurement |
| --- | --- | --- | --- |
| Public numeric (`issecretvalue == false`) | Fixed 0.45s window sum (`1020 x3`) | Static, custom area, or resource token color | Fixed row/stack rules |
| Secret numeric (`issecretvalue == true`) | Display-only, never added | Static event colors (custom area override; `ColorCurve:Evaluate` is `AllowedWhenUntainted`) | Never measures secret widgets |
| Secret mitigation crit flag | Display-only | `C_CurveUtil.EvaluateColorFromBoolean` in C++ (static fallback) | Never branches in Lua |
| Missing `issecretvalue` (older beta) | Disabled globally (display-only) | Static event colors | Fixed row/stack rules |

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/divider-light.svg">
  <img alt="" src=".github/assets/divider-light.svg" width="100%">
</picture>

## Telemetry

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/metrics-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/metrics-light.svg">
  <img alt="ClearCombatText measured limits and test harness telemetry" src=".github/assets/metrics-light.svg" width="100%">
</picture>

Default capacity is 8 lines per area (configurable from 4 to 64, 128-line overall ceiling). At capacity, crits and supported low-health or low-mana messages can replace lower-priority lines in that area. Equal-priority overflow is skipped while existing public consolidation still updates without rewinding animation or extending a line indefinitely. The widget pool is reused, the update frame sleeps when idle, and settled crits do not rewrite their font size each frame.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/divider-light.svg">
  <img alt="" src=".github/assets/divider-light.svg" width="100%">
</picture>

## Commands

`/clearcombattext` works as an alias if another addon claims `/cct`.

<details><summary><strong>Slash command reference</strong></summary>

| Command | Action |
| --- | --- |
| `/cct config` | Open or close settings; changes save immediately and preview |
| `/cct test` | Preview styling with sample events, even when disabled |
| `/cct burst` | Run a five-second burst preview using current filters |
| `/cct toggle` | Enable or disable event display without changing Blizzard settings |
| `/cct anchor` | Show both boxes, or lock both if both are already visible |
| `/cct anchor incoming` / `gains` | Toggle one box; repeat to lock |
| `/cct direction incoming down` | Set stream direction (`incoming` or `gains`; `up`, `down`, `left`, or `right`) |
| `/cct reset` | Reset both positions and directions |
| `/cct blizz` | Explicitly toggle Blizzard's floating combat text |
| `/cct preset readable` | Apply `readable`, `minimal`, or `healer`, retaining positions |
| `/cct profile save My Raid` | Save or overwrite a named profile |
| `/cct profile load My Raid` | Restore settings, positions, and directions |
| `/cct profile delete My Raid` | Remove that saved profile only |
| `/cct profile list` | List saved profiles (case-sensitive, up to 32 letters, numbers, spaces, `_`, or `-`) |
| `/cct` | Status and command help |

Demo text is labeled `[Preview]` and always ranks below real events. Starting a new preview replaces the previous demo; closing settings stops its demo without removing live combat text.

</details>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset=".github/assets/divider-light.svg">
  <img alt="" src=".github/assets/divider-light.svg" width="100%">
</picture>

## Reference

<details><summary><strong>Compatibility and API behavior</strong></summary>

Built for the WoW Forever beta (interface `16001`) and Midnight retail (`12.1.0` / `120100` and `12.1.5` / `120105`). On clients without `C_CombatText` it stays inert. Missing event APIs are checked before use. Combat event handling uses no protected calls or per-event probe closures; a protected call remains for infrequent unit binding.

Secret payloads are passed to the text widget without length checks, comparisons against their contents, or arithmetic. `LuaColorCurveObject:Evaluate` and `EvaluateUnpacked` are marked `SecretArguments = "AllowedWhenUntainted"` by Blizzard and reject secret numbers from tainted addon code, so secret numeric amounts use static event colors (or custom area colors). When `C_CurveUtil.EvaluateColorFromBoolean` (`AllowedWhenTainted`) is available, secret mitigation critical flags are still styled without Lua branching, falling back to base mitigation color on older builds or when custom area colors are enabled. Consolidation only uses values confirmed public by `issecretvalue`. On older betas without that detector, all combat payloads are display-only and consolidation is disabled. Existing shared-anchor settings migrate to two separate positions on first login.

</details>

<details><summary><strong>Honest limits</strong></summary>

- The API does not supply spell identifiers for per-spell icons.
- Low-health, low-mana, and rune-readiness detection are not implemented.
- A partial mitigation line shows damage taken and the mitigated amount; secret critical flags are styled natively via `C_CurveUtil.EvaluateColorFromBoolean` when available (falling back to base mitigation color on older builds without `C_CurveUtil`) without ever branching in Lua.
- Resource colors are only selected when the resource token is public.
- The headless harness is not a native WoW secret/taint emulator. The `0.5.0` beta prerelease has not been verified in-game on Forever Beta or Midnight. Native verification remains required before a stable release; use `0.4.1` if you need the previous stable version.

</details>

<details><summary><strong>Development and testing</strong></summary>

Run `npm ci` followed by `npm test` to execute the pipeline and regression suites, plus fresh-VM startup fixtures for saved positions, edge/corner migration, and invalid settings.

- Coverage includes Blizzard-shaped heal payloads, secret display paths, vehicle binding, resource grouping, lock states, a 2,000-event burst, expiry, and pool reuse.
- Settings coverage includes profile snapshots, category filters before payload access, mixed-size spacing in all directions, priority replacement, preview termination, and UI callbacks.
- Review fixtures cover expiry before the next update, fixed consolidation windows, preview isolation, maximum-size row reuse, screen resizing, draft preservation, and profile confirmations.
- Curve styling fixtures assert that `ColorCurve:Evaluate` and `EvaluateUnpacked` are never called on secret numbers, while verifying `C_CurveUtil.EvaluateColorFromBoolean`, custom color override precedence, and graceful fallback across degraded/older builds.
- `npm run test:mutations` verifies that 16 deliberate regressions are rejected by the tests.

Payload mappings follow Blizzard's [combat-text handler](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_CombatText/Shared/CombatText.lua).

</details>

<br>

From the author of [wow-secret-lint](https://github.com/Booyaka101/wow-secret-lint) and [WhyHidden](https://github.com/Booyaka101/whyhidden). The dev tool tells addon authors which calls go dark, WhyHidden tells players what is hidden, and ClearCombatText makes what is *not* hidden readable again.

If ClearCombatText improves your combat text setup, you can support maintenance via [GitHub Sponsors](https://github.com/sponsors/Booyaka101).

## License

[MIT](LICENSE)
