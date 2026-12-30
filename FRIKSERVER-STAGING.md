# FrikServer staging only

This is the Rails public-archive shell and is not a substitute for the existing fan
website or exported marketing archive. CI is limited to `frikserver-staging`.
Existing CI remains unchanged. The Docker build uses the existing Ruby 3.4.1 production
Dockerfile with the official base digest pinned; the CI smoke checks Rails /up and
archive headline on / against a disposable isolated PostgreSQL service. Only a
passing image publishes its exact Git commit SHA tag to GHCR; no automatic deploy.

For Coolify use a private staging resource with port 80 and health /up.
Set unique development/test/production database names and explicit service URLs.
The existing production config models primary/cache/queue/cable PostgreSQL
databases. Supply their URLs and credentials securely; do not share the live
Creator database or credentials during staging. Real shared-schema migration
requires owner review, isolated rehearsal, backup/restore, and coordination with
Creator's runtime schema changes. Verify encrypted Rails credentials/secret
management separately, and persistent storage ownership (UID 1000); do not
publish to public ingress or change DNS until approved.
