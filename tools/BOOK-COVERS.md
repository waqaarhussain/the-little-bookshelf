# Book covers

Write a separate art brief and choose a dominant cover colour for each book. The artwork should also read as a different colour at thumbnail size. Keep the character designs specific to their story. Vary the illustration treatment and composition when two books have similar subjects. The collection name determines the shelf grouping and its existing styling.

1. Add the book to `dist/catalog.js` and add its own design to `tools/book-covers.json`. The title lines must match the catalogue title. Use the existing layouts as starting points and set the cover's dominant colour, text colour, and art direction for the new story.
2. Put the new square illustration in a working directory as `<book-id>.jpg`. Use artwork without text. The build adds the title using the site's Nunito font.
3. Run `python tools/redesign_covers.py --art-dir /absolute/path/to/art <book-id>` from the repository. It updates the cover in the book PDF and the matching WebP used across the site. The script uses PyMuPDF, Pillow and ReportLab.
4. Run `python tools/redesign_covers.py --check`. It checks catalogue coverage, title contrast and perceptual distance between dominant colours. Review the covers together at shelf size before publishing. Check that the book's artwork itself looks distinct from its neighbours; a different title background alone is insufficient.
