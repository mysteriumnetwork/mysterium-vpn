#!/usr/bin/env bash
# Serves `false` for a flag to one app version on iOS and macOS, for store review.
# Safe to run again for the same version: the existing rule is reused, not duplicated.
set -euo pipefail

usage="usage: configcat-review-rule.sh <flag-id> <environment-id> <version>"
flag_id="${1:?$usage}"
environment_id="${2:?$usage}"
version="${3:?$usage}"

# Prints "<position> <has platform condition>" for each rule targeting this version.
version_rules() {
  configcat flag-v2 value show --flag-id "$flag_id" --json | jq -r --arg env "$environment_id" --arg version "$version" '
    .values[] | select(.environmentId == $env) | (.targetingRules // []) | to_entries[]
    | [.value.conditions[]?.userCondition | select(. != null)] as $conditions
    | select(any($conditions[]; .comparisonAttribute == "version" and .comparisonValue.stringValue == $version))
    | "\(.key + 1) \(any($conditions[]; .comparisonAttribute == "platform"))"'
}

rules=$(version_rules)
if [[ -z "$rules" ]]; then
  configcat flag-v2 targeting rule create user --flag-id "$flag_id" -e "$environment_id" \
    --attribute version --comparator textEquals --comparison-value "$version" --served-value false
  rules=$(version_rules)
fi

if [[ -z "$rules" ]]; then
  echo "ERROR: flag $flag_id has no rule for version $version after creating one" >&2
  exit 1
fi

# A rule without the platform condition would apply to every platform.
while read -r position scoped <&3; do
  if [[ "$scoped" == "false" ]]; then
    configcat flag-v2 targeting condition add user --flag-id "$flag_id" -e "$environment_id" --rule-position "$position" \
      --attribute platform --comparator containsAnyOf --comparison-value "macos:" --comparison-value "ios:"
  fi
done 3<<< "$rules"
