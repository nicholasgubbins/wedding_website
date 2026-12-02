# wedding_website

The frozen wedding site for wedding.pashagubbins.com. See README.md.

- `site/` is a static snapshot and the only thing deployed. Don't try to rebuild it from `gatsby-source/`.
- Infrastructure is `sst.config.ts` only (SST on Cloudflare). Production deploys are manual, and need Nick's go-ahead.
- DNS for pashagubbins.com belongs to the core-dns repo. Never edit other records from here.
