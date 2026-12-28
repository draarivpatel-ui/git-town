Feature: sync a branch whose parent was shipped while the parent is active in another worktree

  Background:
    Given a Git repo with origin
    And the branches
      | NAME   | TYPE    | PARENT | LOCATIONS     |
      | parent | feature | main   | local, origin |
      | child  | feature | parent | local, origin |
    And the commits
      | BRANCH | LOCATION      | MESSAGE       |
      | parent | local, origin | parent commit |
      | child  | local, origin | child commit  |
    And origin ships the "parent" branch using the "squash-merge" ship-strategy
    And the current branch is "child"
    And branch "parent" is active in another worktree
    When I run "git-town sync"

  Scenario: result
    Then Git Town runs the commands
      | BRANCH | COMMAND                                           |
      | child  | git fetch --prune --tags                          |
      |        | git checkout main                                 |
      | main   | git -c rebase.updateRefs=false rebase origin/main |
      |        | git checkout child                                |
      | child  | git merge --no-edit --ff main                     |
      |        | git push                                          |
    And Git Town prints:
      """
      branch parent was deleted at the remote but the local branch remains because it is active in another worktree
      """
    And Git Town prints:
      """
      branch child is now a child of main
      """
    And this lineage exists now
      """
      main
        child
        parent
      """
    And these commits exist now
      | BRANCH | LOCATION                | MESSAGE                        |
      | main   | local, origin, worktree | parent commit                  |
      | child  | local, origin           | child commit                   |
      |        |                         | Merge branch 'main' into child |
      | parent | worktree                | parent commit                  |

  Scenario: undo
    When I run "git-town undo"
    Then Git Town runs the commands
      | BRANCH | COMMAND                                         |
      | child  | git reset --hard {{ sha 'child commit' }}       |
      |        | git push --force-with-lease --force-if-includes |
      |        | git checkout main                               |
      | main   | git reset --hard {{ sha 'initial commit' }}     |
      |        | git checkout child                              |
    And the initial branches and lineage exist now

  Scenario: sync in the other worktree
    When I run "git-town sync" in the other worktree
    Then the branches are now
      | REPOSITORY    | BRANCHES    |
      | local, origin | main, child |
