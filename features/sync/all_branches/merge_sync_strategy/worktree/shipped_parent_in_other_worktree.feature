Feature: sync all branches while a shipped branch with several children is active in another worktree

  Background:
    Given a Git repo with origin
    And the branches
      | NAME    | TYPE    | PARENT | LOCATIONS     |
      | parent  | feature | main   | local, origin |
      | child-1 | feature | parent | local, origin |
      | child-2 | feature | parent | local, origin |
    And the commits
      | BRANCH  | LOCATION      | MESSAGE        |
      | parent  | local, origin | parent commit  |
      | child-1 | local, origin | child-1 commit |
      | child-2 | local, origin | child-2 commit |
    And origin ships the "parent" branch using the "squash-merge" ship-strategy
    And the current branch is "child-1"
    And branch "parent" is active in another worktree
    When I run "git-town sync --all"

  Scenario: result
    Then Git Town runs the commands
      | BRANCH  | COMMAND                                           |
      | child-1 | git fetch --prune --tags                          |
      |         | git checkout main                                 |
      | main    | git -c rebase.updateRefs=false rebase origin/main |
      |         | git checkout child-1                              |
      | child-1 | git merge --no-edit --ff main                     |
      |         | git push                                          |
      |         | git checkout child-2                              |
      | child-2 | git merge --no-edit --ff main                     |
      |         | git push                                          |
      |         | git checkout child-1                              |
      | child-1 | git push --tags                                   |
    And this lineage exists now
      """
      main
        child-1
        child-2
        parent
      """

  Scenario: undo
    When I run "git-town undo"
    Then the initial branches and lineage exist now
