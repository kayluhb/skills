#!/usr/bin/env bash
# Print the user's open PRs in the current repository that hold an approval, with all feedback, as JSON.
# Read-only. Usage: bash list-approved.sh
#
# It does not filter on reviewDecision. After the author pushes a fix, GitHub can set an approved PR
# back to REVIEW_REQUIRED or dismiss the approval, depending on the branch rules. Those PRs stay in the list.
# Only reviews from people with write access count as approvals.
set -euo pipefail

repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)

# shellcheck disable=SC2016 # The $ names are GraphQL variables.
gh api graphql --paginate -f search="repo:$repo is:pr is:open author:@me" -f query='
query($search: String!, $endCursor: String) {
  search(query: $search, type: ISSUE, first: 25, after: $endCursor) {
    pageInfo { hasNextPage endCursor }
    nodes { ... on PullRequest {
      number title url isDraft body baseRefName headRefName headRefOid mergeable mergeStateStatus reviewDecision
      isCrossRepository headRepository { nameWithOwner }
      baseRepository { defaultBranchRef { name } }
      labels(first: 50) { nodes { name } }
      commits(last: 1) { nodes { commit { committedDate } } }
      latestOpinionatedReviews(first: 50, writersOnly: true) { nodes { author { login } state submittedAt commit { oid } } }
      timelineItems(last: 50, itemTypes: [REVIEW_DISMISSED_EVENT]) { nodes { ... on ReviewDismissedEvent {
        previousReviewState pullRequestCommit { id }
        review { author { login } authorCanPushToRepository submittedAt commit { oid } }
      } } }
      reviews(last: 100) { totalCount nodes { author { login __typename } authorAssociation state submittedAt body } }
      comments(last: 100) { totalCount nodes { author { login __typename } authorAssociation createdAt body } }
      reviewThreads(first: 100) { totalCount nodes {
        id isResolved isOutdated path line
        comments(first: 50) { totalCount nodes { databaseId author { login __typename } authorAssociation createdAt body } }
      } }
    } }
  }
}' | jq -s '
def is_bot: .author.__typename == "Bot";
def flat: . + {author: .author.login, isBot: is_bot};
def is_cut: .totalCount > (.nodes | length);
[.[].data.search.nodes[]
  | [.latestOpinionatedReviews.nodes[].state] as $states
  | [ (.latestOpinionatedReviews.nodes[] | select(.state == "APPROVED")
        | {by: .author.login, at: .submittedAt, commit: .commit.oid, dismissedByPush: false}),
      (.timelineItems.nodes[]
        | select(.previousReviewState == "APPROVED" and .pullRequestCommit != null and .review.authorCanPushToRepository)
        | .review | {by: .author.login, at: .submittedAt, commit: .commit.oid, dismissedByPush: true})
    ] as $approvals
  | select($approvals | length > 0)
  | {
      number, title, url, isDraft, body, baseRefName, headRefName, headRefOid, isCrossRepository,
      headRepository: .headRepository.nameWithOwner,
      defaultBranch: .baseRepository.defaultBranchRef.name,
      mergeable, mergeStateStatus, reviewDecision,
      changesRequested: ($states | index("CHANGES_REQUESTED") != null),
      headCommittedAt: .commits.nodes[0].commit.committedDate,
      labels: [.labels.nodes[].name],
      approvals: ($approvals | sort_by(.at)),
      approvedHead: (.headRefOid as $head | any($approvals[]; .commit == $head and (.dismissedByPush | not))),
      truncated: ([.reviews, .comments, .reviewThreads, .reviewThreads.nodes[].comments] | any(is_cut)),
      reviewNotes: [.reviews.nodes[] | select((is_bot | not) and .body != "") | flat],
      comments: [.comments.nodes[] | select(is_bot | not) | flat],
      openThreads: [.reviewThreads.nodes[] | select(.isResolved | not)
        | {id, path, line, isOutdated, comments: [.comments.nodes[] | flat]}]
    }
] | sort_by(.number)'
