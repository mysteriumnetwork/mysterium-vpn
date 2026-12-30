#!/usr/bin/env bash
# Pinned sentry-cli; takes SENTRY_URL, SENTRY_ORG, SENTRY_PROJECT and SENTRY_AUTH_TOKEN from the environment.
exec npx --yes @sentry/cli@3.8.4 "$@"
