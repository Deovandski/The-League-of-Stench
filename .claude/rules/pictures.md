---
paths:
  - "public/**"
  - "src/assets/**"
  - "src/components/**"
  - "src/content/**"
  - "src/pages/**/*.astro"
  - "tools/strip-gps.ts"
  - "tools/photos-resize.ts"
---
# Pictures and photos

## Pictures are clickable
Every picture opens bigger when pressed, in the one photo viewer (`src/components/reusable/PhotoViewer.astro`, already in `Base.astro`). Nothing to wire up: any `<img>` with alt text opens by itself, and so does a link straight to an image file. The same standard is in Deovandski/Deovandski, HusbandOutWorld, Vraki-West-March-Campaign-D-D and sinoi-the-fisherman.
- **Give every content picture real alt text.** The alt is the viewer's caption (and is translated). `alt=""` means decorative, and those don't open.
- **Dates:** the viewer shows the date, in the page's language, when it knows one: `data-date="YYYY-MM-DD"` (or `data-date-label="Circa 2013"`) on the picture, or a `YYYY-MM-DD` at the start of its file name.
- **Bigger copy:** pass `data-full` with a large `getImage()` copy when the page only ships a small size; otherwise the viewer uses the largest size in the srcset.
- **Galleries:** give each thumbnail button `data-gallery`, `data-full` and `data-alt` (and `data-date`), and ‹ › step through that gallery.
- **Opt out** with `data-no-zoom` on a picture or its container (game sprites, decorations). Pictures in links, buttons, the header and maps are already skipped.

## Photos aren't bigger than the site shows them
A phone photo is 4000 px wide and the site never shows more than about 1800. **`npm run photos:resize`** (`tools/photos-resize.ts`, from Deovandski/Deovandski) shrinks every JPEG over 2400 px in `src/`, `public/` and `content/`, in place, and keeps the date taken. Run it before `photos:strip-gps`.
- It leaves PNGs alone, and never looks in an author's originals (`Legacy/` and the like) unless you name the folder after `--`.
- Git keeps the big copy once it's committed, so run it before.

## Photos carry no location
No picture in the repo or on the site says where it was taken (Deo's rule, Deovandski/Deovandski#373). Phones save GPS in every photo, and **git keeps the old copy even after the file is fixed**, so do this *before* committing a picture:
- **`npm run photos:strip-gps`** (`tools/strip-gps.ts`) takes the location out of every picture git has or would add: JPEG, PNG, WebP, HEIC, AVIF, TIFF, DNG, GIF, JPEG XL, PSD and SVG, in EXIF and XMP. It doesn't re-encode the picture, and the date taken stays. It's the one edit to an author's original that's allowed. Add file or folder names after `--` to do only those.
- **What it can't strip safely** it lists by name (compressed details, the video inside a motion photo). Save that picture again without its location, or leave it out.
- **CI fails** while a picture carries a location ("No photo carries a location"), and so does the Website workflow, so it's never deployed.
- **If one was already committed,** tell Deo before merging. Stripping it in a new commit leaves the old copy in the branch's history: put the clean picture on a fresh branch, and delete the old branch. GitHub keeps a pull request's old commits even then; only GitHub Support can remove them.
- **Not covered:** videos, and places written as words (a caption, a file name) or visible in the picture. Look for those yourself.
