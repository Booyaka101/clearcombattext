# Changelog

## 0.5.0-beta.3 - 2026-12-25

### Fixed

- **Removed tainted `ColorCurve` evaluation on secret combat payloads (#7).** Blizzard marks both `LuaColorCurveObject:Evaluate` and `EvaluateUnpacked` as `SecretArguments = "AllowedWhenUntainted"`, so `v0.5.0-beta.2` threw on every secret hit and heal. Secret numeric amounts now use static `TYPES` colors (or custom area colors), while `C_CurveUtil.EvaluateColorFromBoolean` (`AllowedWhenTainted`) remains for secret mitigation critical flags.
- **Updated curve tests and docs (`test/harness/curves.lua`, `test/harness/run.js`, `README.md`, `.github/readme-spec.json`).** Stubs now reject secret arguments on `ColorCurve:AddPoint`, `Evaluate`, and `EvaluateUnpacked`, assert zero `CreateColorCurve` calls on secret numbers, and verify `customColors` skips `EvaluateColorFromBoolean` (16/16 mutations).

## 0.5.0-beta.2 - 2026-12-20

### Added

- **Zero-branch native C++ curve styling (`ClearCombatText.lua`).** Uses `C_CurveUtil.CreateColorCurve()` (`Enum.LuaCurveType.Linear`) to tint secret numeric damage and healing payloads by magnitude and `C_CurveUtil.EvaluateColorFromBoolean()` to style secret critical flags on partial mitigation events without any Lua branching or inspection. Curves are lazily cached per `(C_CurveUtil.CreateColorCurve, CreateColor)` function identity, respect `customColors` overrides and periodic `dim` alpha, support both `Evaluate` and `EvaluateUnpacked`, and fall back cleanly to static `TYPES` colors on older builds without `C_CurveUtil`.
- **Curve styling test suite and mutation checks (`test/harness/curves.lua`, `test/harness/run.js`).** Covers strict throwing secret sentinels, linear curve evaluation, `EvaluateColorFromBoolean`, `EvaluateUnpacked`, custom color precedence, dynamic API availability/restoration, degraded/missing fallback, and 2 new mutation checks (16/16 total).

## 0.5.0-beta.1 - 2026-11-01

- Added visual settings UI (`Options.lua`, `Config.lua`), category filters, presets, named profiles, and mutation harness.

## 0.4.1 - 2026-10-16

- Guarded optional `C_CombatText` APIs and added native Combat category in `.toc`.

## 0.4.0 - 2026-10-16

- Fixed secret combat event handling and added independent incoming/gains scroll areas.
