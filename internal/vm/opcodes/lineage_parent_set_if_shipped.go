package opcodes

import (
	"github.com/git-town/git-town/v24/internal/git/gitdomain"
	"github.com/git-town/git-town/v24/internal/messages"
	"github.com/git-town/git-town/v24/internal/vm/shared"
)

// LineageParentSetIfShipped makes the given branch a child of its youngest unshipped ancestor
// if its parent was shipped at the remote but cannot be deleted because it is active in another worktree.
type LineageParentSetIfShipped struct {
	Branch gitdomain.LocalBranchName
}

func (self *LineageParentSetIfShipped) Run(args shared.RunArgs) error {
	lineage := args.Config.Value.NormalConfig.Lineage
	ancestor, hasParent := lineage.Parent(self.Branch).Get()
	if !hasParent || !args.BranchInfos.BranchIsActiveInAnotherWorktree(ancestor) {
		return nil
	}
	// find the youngest ancestor that still exists at the remote
	goneBranches := gitdomain.LocalBranchNames{}
	for !args.Config.Value.IsMainOrPerennialBranch(ancestor) {
		isGone, err := args.Git.TrackingBranchIsGone(args.Backend, ancestor)
		if err != nil {
			return err
		}
		if !isGone {
			break
		}
		goneBranches = append(goneBranches, ancestor)
		next, hasNext := lineage.Parent(ancestor).Get()
		if !hasNext {
			return nil
		}
		ancestor = next
	}
	if len(goneBranches) == 0 || !args.BranchInfos.HasLocalBranch(ancestor) {
		return nil
	}
	if args.Config.Value.NormalConfig.Detached.ShouldWorkDetached() && args.Config.Value.IsMainOrPerennialBranch(ancestor) {
		// here the branch doesn't receive the shipped changes from the new parent --> it still needs the old parent
		return nil
	}
	// a branch whose tracking branch is gone isn't necessarily shipped
	for _, goneBranch := range goneBranches {
		isShipped, err := isContentInParent(goneBranch, ancestor, args)
		if err != nil || !isShipped {
			return err
		}
	}
	for _, goneBranch := range goneBranches {
		if args.BranchInfos.BranchIsActiveInAnotherWorktree(goneBranch) {
			args.FinalMessages.Addf(messages.BranchDeletedOtherWorktree, goneBranch)
		}
	}
	args.PrependOpcodes(&LineageParentSet{Branch: self.Branch, Parent: ancestor})
	return nil
}
