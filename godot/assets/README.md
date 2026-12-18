# assets

Only original, committable assets go here.

Third-party packs stay in `assets/thirdparty/<author>-<pack>/`, which is git-ignored. Several pack licences
ban redistributing the raw files and this repo is public, so those files must never be committed or pushed.
Existing local packs may remain in exported builds subject to their licences, but the hub no longer loads them.
The gate fails if any third-party or model file is tracked or staged.

Keep each local pack licence with its source files and preserve required attribution in CREDITS.md.
