Feature: detached sync of a branch whose parent was shipped while the parent is active in another worktree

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
    And I ran "git pull" on branch "main"
    And the current branch is "child"
    And branch "parent" is active in another worktree
    When I run "git-town sync --detached"

  Scenario: result
    Then Git Town runs the commands
      | BRANCH | COMMAND                         |
      | child  | git fetch --prune --tags        |
      |        | git merge --no-edit --ff parent |
      |        | git push                        |
    And the initial lineage exists now
