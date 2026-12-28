Feature: sync a branch whose shipped parent has unshipped commits in another worktree

  Background:
    Given a Git repo with origin
    And the branches
      | NAME   | TYPE    | PARENT | LOCATIONS     |
      | parent | feature | main   | local, origin |
      | child  | feature | parent | local, origin |
    And the commits
      | BRANCH | LOCATION      | MESSAGE          |
      | parent | local, origin | shipped commit   |
      |        | local         | unshipped commit |
      | child  | local, origin | child commit     |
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
      | child  | git merge --no-edit --ff parent                   |
      |        | git push                                          |
    And Git Town does not print "is now a child of"
    And this lineage exists now
      """
      main
        parent
          child
      """
