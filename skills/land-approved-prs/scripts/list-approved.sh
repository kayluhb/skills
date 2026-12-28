#!/usr/bin/env bash
# Print the user's open PRs in the current repository that hold an approval, with all feedback, as JSON.
# Read-only. Usage: bash list-approved.sh
#
# It does not filter on reviewDecision: with "require approval of the most recent push",
# GitHub sets an approved PR back to REVIEW_REQUIRED after the author pushes a fix.
set -euo pipefail

repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)

gh api graphql --paginate -f search="repo:$repo is:pr is:open author:@me" -f query='
query($search: String!, $endCursor: String) {
  search(query: $search, type: ISSUE, first: 25, after: $endCursor) {
    pageInfo { hasNextPage endCursor }
    nodes { ... on PullRequest {
      number title url isDraft baseRefName headRefName headRefOid mergeable mergeStateStatus reviewDecision
      baseRepository { defaultBranchRef { name } }
      labels(first: 30) { nodes { name } }
      commits(last: 1) { nodes { commit { committedDate } } }
      latestOpinionatedReviews(first: 20) { nodes { author { login } state submittedAt commit { oid } } }
      reviews(last: 50) { nodes { author { login } state submittedAt body } }
      comments(last: 50) { nodes { author { login } createdAt body } }
      reviewThreads(first: 100) { totalCount nodes {
        id isResolved isOutdated path line
        comments(first: 30) { nodes { databaseId author { login } createdAt body } }
      } }
    } }
  }
}' | jq -s '
def is_bot: (.author.login // "") | test("^(github-actions|shopify|codecov|copilot-pull-request-reviewer)$");
def flat: . + {author: .author.login};
[.[].data.search.nodes[]
  | [.latestOpinionatedReviews.nodes[].state] as $states
  | select($states | index("APPROVED"))
  | {
      number, title, url, isDraft, baseRefName, headRefName, headRefOid, mergeable, mergeStateStatus, reviewDecision,
      defaultBranch: .baseRepository.defaultBranchRef.name,
      changesRequested: ($states | index("CHANGES_REQUESTED") != null),
      headCommittedAt: .commits.nodes[0].commit.committedDate,
      labels: [.labels.nodes[].name],
      approvals: [.latestOpinionatedReviews.nodes[] | select(.state == "APPROVED") | {by: .author.login, at: .submittedAt, commit: .commit.oid}],
      reviewNotes: [.reviews.nodes[] | select((is_bot | not) and .body != "") | flat],
      comments: [.comments.nodes[] | select(is_bot | not) | flat],
      threadCount: .reviewThreads.totalCount,
      openThreads: [.reviewThreads.nodes[] | select(.isResolved | not)
        | {id, path, line, isOutdated, comments: [.comments.nodes[] | flat]}]
    }
  | .approvedHead = (.headRefOid as $head | any(.approvals[]; .commit == $head))
] | sort_by(.number)'
