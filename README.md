# Wedding website (frozen)

**wedding.pashagubbins.com** is a frozen snapshot, served from Cloudflare with SST.

- `site/` holds the snapshot of the old Gatsby build, captured once by `scripts/snapshot.sh`. It is never rebuilt. Edit it by hand if anything ever needs changing.
- `sst.config.ts` serves `site/` on wedding.pashagubbins.com from a Worker with static assets, which is free.
- Pushing to `master` deploys a preview to a workers.dev URL. Production is deployed by hand: Actions → Deploy → Run workflow → `production`.
- DNS for pashagubbins.com lives in the `core-dns` repo. SST creates this site's own custom-domain record.
- `gatsby-source/` is the original source, kept for reference. It doesn't build cleanly on current Node.

---

# :tada: Our wedding website :couple_with_heart:

An fork and enhancement of [martingastons](https://github.com/martingaston/wedding_website) original wedding website. Adding a reservation system built with serverless & google sheets.

## Stack

- :heart_eyes: Gatsby V4
- :earth_americas: Leaflet (with react-leaflet)
- :gem: Good Old Google Fonts
- :kiss: Prettier
- :guardsman: **P**lain **O**ld **S**emantic **H**TML
- :trophy: Fontawesome Icons

:bride_with_veil:
