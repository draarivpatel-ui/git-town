Feature: sync a branch whose parent and grandparent were shipped while both are active in other worktrees

  Background:
    Given a Git repo with origin
    And the branches
      | NAME        | TYPE    | PARENT      | LOCATIONS     |
      | grandparent | feature | main        | local, origin |
      | parent      | feature | grandparent | local, origin |
      | child       | feature | parent      | local, origin |
    And the commits
      | BRANCH      | LOCATION      | MESSAGE            |
      | grandparent | local, origin | grandparent commit |
      | parent      | local, origin | parent commit      |
      | child       | local, origin | child commit       |
    And origin ships the "grandparent" branch using the "squash-merge" ship-strategy
    And origin ships the "parent" branch using the "squash-merge" ship-strategy
    And the current branch is "child"
    And branch "parent" is active in another worktree
    And I ran "git worktree add ../grandparent_worktree grandparent"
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
    And this lineage exists now
      """
      main
        child
        grandparent
          parent
      """

  Scenario: undo
    When I run "git-town undo"
    Then the initial branches and lineage exist now
