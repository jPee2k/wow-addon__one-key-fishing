# Third-party libraries

Unchanged copies of third-party code, each from its library's own repository (never from another addon's files),
loaded first in `OneKeyFishing.toc`, below the addon's own layers (constitution 1.8.0). The addon uses them only
through their public functions, with every call that can raise an error guarded. Each file is kept byte for byte as
its source has it (`.gitattributes` keeps their line endings); an update copies the new files whole and changes the
commit below.

| Library | Files | Source | Commit | License |
|---|---|---|---|---|
| LibStub (minor 2) | `LibStub/LibStub.lua` | the copy in LibAHTab's repository, `LibStub/LibStub.lua` (github.com/Auctionator/LibAHTab) | `2ddbec58c8be37b2cd911bee7512d597e7dfdfe1` (2026-10-02) | Public domain, stated in the file's own header ("LibStub is hereby placed in the Public Domain"); no separate license file exists |
| LibAHTab-1-0 (minor 5) | `LibAHTab/LibAHTab.lua`, `LibAHTab/LICENSE` | github.com/Auctionator/LibAHTab, `LibAHTab.lua` and `LICENSE` | `2ddbec58c8be37b2cd911bee7512d597e7dfdfe1` (2026-10-02, "Update for changed Forever constants") | MIT, Copyright (c) 2022 plusmouse (`LibAHTab/LICENSE`) |

Not copied: the library's own `LibAHTab.toc` (it holds the packager keyword `@project-version@`) and `LibAHTab.xml`
(it only loads `LibAHTab.lua`, which the addon's TOC lists itself).

Used by `UI/AuctionTab.lua` (spec 038): the "Fish" tab on the auction house, in the same row as Auctionator's tabs,
which share the one LibAHTab instance through LibStub.
