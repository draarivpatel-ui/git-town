Feature: sync a branch whose parent was shipped while the parent is active in another worktree

  Background:
    Given a Git repo with origin
    And the branches
      | NAME   | TYPE    | PARENT | LOCATIONS     |
      | parent | feature | main   | local, origin |
    And the commits
      | BRANCH | LOCATION      | MESSAGE       | FILE NAME | FILE CONTENT   |
      | parent | local, origin | parent commit | file      | parent content |
    And the branches
      | NAME  | TYPE    | PARENT | LOCATIONS     |
      | child | feature | parent | local, origin |
    And the commits
      | BRANCH | LOCATION      | MESSAGE      | FILE NAME | FILE CONTENT  |
      | child  | local, origin | child commit | file      | child content |
    And Git setting "git-town.sync-feature-strategy" is "rebase"
    And origin ships the "parent" branch using the "squash-merge" ship-strategy
    And the current branch is "child"
    And branch "parent" is active in another worktree
    When I run "git-town sync"

  Scenario: result
    Then Git Town runs the commands
      | BRANCH | COMMAND                                                                             |
      | child  | git fetch --prune --tags                                                            |
      |        | git checkout main                                                                   |
      | main   | git -c rebase.updateRefs=false rebase origin/main                                   |
      |        | git checkout child                                                                  |
      | child  | git -c rebase.updateRefs=false rebase --onto main {{ sha-initial 'parent commit' }} |
      |        | git push --force-with-lease --force-if-includes                                     |
    And Git Town prints:
      """
      branch parent was deleted at the remote but the local branch remains because it is active in another worktree
      """
    And this lineage exists now
      """
      main
        child
        parent
      """
    And these commits exist now
      | BRANCH | LOCATION                | MESSAGE       | FILE NAME | FILE CONTENT   |
      | main   | local, origin, worktree | parent commit | file      | parent content |
      | child  | local, origin           | child commit  | file      | child content  |
      | parent | worktree                | parent commit | file      | parent content |

  Scenario: undo
    When I run "git-town undo"
    Then Git Town runs the commands
      | BRANCH | COMMAND                                           |
      | child  | git reset --hard {{ sha-initial 'child commit' }} |
      |        | git push --force-with-lease --force-if-includes   |
      |        | git checkout main                                 |
      | main   | git reset --hard {{ sha 'initial commit' }}       |
      |        | git checkout child                                |
    And the initial branches and lineage exist now
