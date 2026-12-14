# assets

Only original, committable assets go here.

Third-party PSX packs go in `assets/thirdparty/<author>-<pack>/`, which is git-ignored. Several pack licences
(for example Isberg PSX Military Base) ban redistributing the raw files and this repo is public, so those files
must never be committed or pushed. Shipping them inside exported game builds is allowed. The gate fails if any
third-party or model file is tracked or staged. Code that loads them must check `ResourceLoader.exists()` first
so a fresh clone still runs on graybox geometry.

The local source for the packs is `C:\Users\ethan\kinetic-refs\assets-psx\` (see INDEX.md there for licences).
