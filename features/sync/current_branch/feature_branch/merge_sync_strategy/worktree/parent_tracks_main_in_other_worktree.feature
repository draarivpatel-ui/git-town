Feature: sync a branch whose parent tracks the local main branch and is active in another worktree

  Background:
    Given a Git repo with origin
    And the branches
      | NAME   | TYPE    | PARENT | LOCATIONS     |
      | parent | feature | main   | local         |
      | child  | feature | parent | local, origin |
    And the commits
      | BRANCH | LOCATION      | MESSAGE      |
      | child  | local, origin | child commit |
    And the current branch is "child"
    And branch "parent" is active in another worktree
    And I ran "git branch --set-upstream-to=main parent"
    When I run "git-town sync"

  Scenario: result
    Then Git Town runs the commands
      | BRANCH | COMMAND                  |
      | child  | git fetch --prune --tags |
    And Git Town does not print "is now a child of"
    And this lineage exists now
      """
      main
        parent
          child
      """
