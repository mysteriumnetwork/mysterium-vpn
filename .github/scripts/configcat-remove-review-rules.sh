#!/usr/bin/env bash
# Removes every rule that targets an app version, once the release has passed store review.
set -euo pipefail

usage="usage: configcat-remove-review-rules.sh <flag-id> <environment-id>"
flag_id="${1:?$usage}"
environment_id="${2:?$usage}"

# Highest position first, so removing one does not shift the ones still to go.
positions=$(configcat flag-v2 value show --flag-id "$flag_id" --json | jq -r --arg env "$environment_id" '
  .values[] | select(.environmentId == $env) | (.targetingRules // []) | to_entries[]
  | select(any(.value.conditions[]?; .userCondition.comparisonAttribute == "version"))
  | .key + 1' | sort -rn)

for position in $positions; do
  configcat flag-v2 targeting rule rm --flag-id "$flag_id" -e "$environment_id" --rule-position "$position"
done
