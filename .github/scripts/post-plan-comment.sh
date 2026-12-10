#!/usr/bin/env bash
# Posts the saved plan as a pull request comment, or updates the comment from an earlier
# run, so each environment keeps a single plan comment per pull request.
# Expects ENVIRONMENT, PR_NUMBER, GITHUB_REPOSITORY, GH_TOKEN and ARM_SUBSCRIPTION_ID.
set -euo pipefail

# GitHub rejects comment bodies over 65,536 characters
MAX_PLAN_CHARACTERS=60000
MARKER="<!-- terraform-plan:${ENVIRONMENT} -->"

# Secret masking only covers workflow logs, so the subscription ID is removed here
plan="$(terraform show -no-color tfplan | sed "s/${ARM_SUBSCRIPTION_ID}/***/g")"
summary="$(grep -m1 -E '^(Plan:|No changes)' <<<"${plan}" || true)"
if ((${#plan} > MAX_PLAN_CHARACTERS)); then
  plan="${plan:0:MAX_PLAN_CHARACTERS}"$'\n... (truncated, see the workflow log)'
fi

body="${MARKER}
### Terraform plan: \`${ENVIRONMENT}\`
${summary}

<details><summary>Show plan</summary>

\`\`\`
${plan}
\`\`\`
</details>"

comment_id="$(gh api "repos/${GITHUB_REPOSITORY}/issues/${PR_NUMBER}/comments" --paginate \
  --jq ".[] | select(.body | startswith(\"${MARKER}\")) | .id" | sed -n '1p')"
if [[ -n "${comment_id}" ]]; then
  gh api --method PATCH "repos/${GITHUB_REPOSITORY}/issues/comments/${comment_id}" -f body="${body}" --silent
else
  gh pr comment "${PR_NUMBER}" --repo "${GITHUB_REPOSITORY}" --body "${body}"
fi
