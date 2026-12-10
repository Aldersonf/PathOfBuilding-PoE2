# PoB2 licence review (for the distribution decision)

Reviewed: 2026-12-10 · Source: https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/blob/dev/LICENSE.md
Not legal advice. Re-check if LICENSE.md changes upstream.

## Main licence
Path of Building Community is MIT-licensed ("Copyright (c) 2016 David Gowor").
- You MAY: use, copy, modify, merge, publish, distribute, sublicense and sell copies, so a modified fork with the Wizard is allowed.
- You MUST: keep the copyright and permission notice in all copies or substantial portions.
- No warranty and no liability for the authors.

## Third-party components (bundled with PoB)
- Mostly MIT / BSD / ISC / similar: keep their notices when redistributing.
- BSD-style (re2, ANGLE, libjpeg-turbo), Apache 2.0 (abseil), libcurl: don't use their authors' names to endorse or promote your version.
- base64.lua is LGPL-style (copyleft). **Rule for this project: never modify it.** If it were modified, those changes would have to stay under its licence with source provided.
- Fonts (Bitstream Vera, Liberation): can be bundled, not sold on their own; don't modify or rename them.

## Game content
LICENSE.md covers only the software and its components. It says nothing about Grinding Gear Games' game data or assets. Don't treat
it as permission for anything game-related; that's a separate question for the distribution decision.

## Project rules that follow from this
1. Never edit or remove `LICENSE.md`; keep it in every copy and release.
2. Wizard code: add a short notice in `docs/` stating the Wizard additions and their licence (MIT recommended, to match PoB). User to confirm.
3. Never modify `base64.lua` or the bundled fonts.
4. Call the project an **unofficial** fork. Don't use PoB maintainers', GGG's or third-party authors' names in a way that implies endorsement.
5. Releases ship with the full original LICENSE.md.
