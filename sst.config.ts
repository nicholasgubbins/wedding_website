/// <reference path="./.sst/platform/config.d.ts" />

// The wedding site, frozen. site/ is a snapshot of the old Gatsby build and is never rebuilt.
// The original source is kept in gatsby-source/ for reference only.
const DOMAIN = "wedding.pashagubbins.com";

export default $config({
  app(input) {
    return {
      name: "wedding",
      home: "cloudflare",
      removal: input?.stage === "production" ? "retain" : "remove",
      protect: input?.stage === "production",
      providers: {
        cloudflare: { package: "@pulumi/cloudflare", version: "6.24.0" },
      },
    };
  },
  async run() {
    const production = $app.stage === "production";

    // No build step: the snapshot is uploaded as-is.
    const site = new sst.cloudflare.StaticSiteV2("Site", {
      path: "site",
      notFound: "404",
      domain: production ? DOMAIN : undefined,
    });

    return { url: site.url };
  },
});
