Feature: sync a branch whose unshipped parent was deleted or renamed at the remote and is active in another worktree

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
    And origin deletes the "parent" branch
    And the current branch is "child"
    And branch "parent" is active in another worktree
    When I run "git-town sync"

  Scenario: result
    Then Git Town runs the commands
      | BRANCH | COMMAND                         |
      | child  | git fetch --prune --tags        |
      |        | git merge --no-edit --ff parent |
      |        | git push                        |
    And Git Town does not print "is now a child of"
    And this lineage exists now
      """
      main
        parent
          child
      """
