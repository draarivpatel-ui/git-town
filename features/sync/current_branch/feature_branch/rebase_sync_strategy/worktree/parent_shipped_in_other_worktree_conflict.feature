Feature: handle conflicts with the main branch after the parent was shipped while it is active in another worktree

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
      | BRANCH | LOCATION      | MESSAGE      | FILE NAME        | FILE CONTENT  |
      | child  | local, origin | child commit | conflicting_file | child content |
    And the commits
      | BRANCH | LOCATION | MESSAGE     | FILE NAME        | FILE CONTENT |
      | main   | origin   | main commit | conflicting_file | main content |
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
    And Git Town prints the error:
      """
      CONFLICT (add/add): Merge conflict in conflicting_file
      """

  Scenario: resolve and continue
    When I resolve the conflict in "conflicting_file"
    And I run "git-town continue"
    Then Git Town runs the commands
      | BRANCH | COMMAND                                         |
      | child  | GIT_EDITOR=true git rebase --continue           |
      |        | git push --force-with-lease --force-if-includes |
    And this lineage exists now
      """
      main
        child
        parent
      """

  Scenario: undo
    When I run "git-town undo"
    Then Git Town runs the commands
      | BRANCH | COMMAND                                     |
      | child  | git rebase --abort                          |
      |        | git checkout main                           |
      | main   | git reset --hard {{ sha 'initial commit' }} |
      |        | git checkout child                          |
    And the initial branches and lineage exist now
