package pedigree

import (
	"strings"
	"testing"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

var (
	alice    = testutils.TestAddress("alice")
	bob      = testutils.TestAddress("bob")
	workshop = testutils.TestAddress("workshop")
	mallory  = testutils.TestAddress("mallory")
)

func reset() {
	products = avl.NewTree()
	byOwner = avl.NewTree()
	workshops = avl.NewTree()
	totalLogs = 0
}

func TestRegisterAndRender(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	Register(cross(cur), "ebike-0001", "e-bike", "Cargo e-bike, blue")
	owner, stolen, n, ok := Info("ebike-0001")
	uassert.True(t, ok)
	uassert.Equal(t, alice.String(), owner.String())
	uassert.False(t, stolen)
	uassert.Equal(t, 1, n)
	page := Render("p/ebike-0001")
	uassert.True(t, strings.Contains(page, "# Cargo e"+string(rune(92))+"-bike, blue")) // the sanitizer escapes "-" as \-
	uassert.True(t, strings.Contains(page, "Not flagged stolen"))
	uassert.True(t, strings.Contains(page, "no workshop has signed anything yet"))
}

func TestRejectsBadIDsAndDuplicates(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	uassert.AbortsWithMessage(t, cur, "pedigree: id may only contain a-z, 0-9 and -", func() {
		Register(cross(cur), "Bad_ID!", "e-bike", "x")
	})
	uassert.AbortsWithMessage(t, cur, "pedigree: id must be 4-40 characters", func() {
		Register(cross(cur), "abc", "e-bike", "x")
	})
	Register(cross(cur), "watch-0001", "watch", "Diver 300m")
	testing.SetRealm(testing.NewUserRealm(bob)) // SetRealm must run in the test frame itself
	uassert.AbortsWithMessage(t, cur, "pedigree: id already registered", func() {
		Register(cross(cur), "watch-0001", "watch", "Fake")
	})
}

func TestOnlyOwnerAndApprovedWorkshopCanWrite(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	Register(cross(cur), "ebike-0002", "e-bike", "City e-bike")
	testing.SetRealm(testing.NewUserRealm(mallory)) // SetRealm must run in the test frame itself
	uassert.AbortsWithMessage(t, cur, "pedigree: only the owner or an approved workshop can write to this log", func() {
		AddEntry(cross(cur), "ebike-0002", KindRepair, "fake repair")
	})
	uassert.AbortsWithMessage(t, cur, "pedigree: only the owner can do this", func() {
		ApproveWorkshop(cross(cur), "ebike-0002", mallory)
	})
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	ApproveWorkshop(cross(cur), "ebike-0002", workshop)
	testing.SetRealm(testing.NewUserRealm(workshop)) // SetRealm must run in the test frame itself
	SetWorkshopProfile(cross(cur), "Ciclofficina Nord", "https://example.org")
	AddEntry(cross(cur), "ebike-0002", KindService, "Brakes bled, chain replaced, battery health 92%")
	uassert.True(t, CanWrite("ebike-0002", workshop))
	page := Render("p/ebike-0002")
	uassert.True(t, strings.Contains(page, "Ciclofficina Nord"))
	uassert.True(t, strings.Contains(page, "1 entries written by workshops"))
	// Owner-only kinds cannot be forged through AddEntry.
	uassert.AbortsWithMessage(t, cur, "pedigree: kind must be one of service, repair, inspection, part-swap, note", func() {
		AddEntry(cross(cur), "ebike-0002", KindTransfer, "I own it now")
	})
}

func TestTransferClearsWorkshopsAndMovesOwnership(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	Register(cross(cur), "watch-0002", "watch", "Chronograph")
	ApproveWorkshop(cross(cur), "watch-0002", workshop)
	Transfer(cross(cur), "watch-0002", bob)
	owner, _, _, _ := Info("watch-0002")
	uassert.Equal(t, bob.String(), owner.String())
	uassert.False(t, CanWrite("watch-0002", workshop))
	uassert.False(t, CanWrite("watch-0002", alice))
	// The seller's earlier lines stay owner lines after the sale.
	page := Render("p/watch-0002")
	uassert.True(t, strings.Contains(page, "no workshop has signed anything yet"))
	uassert.True(t, strings.Contains(page, "previous owner"))
	uassert.True(t, strings.Contains(Render("o/"+bob.String()), "Chronograph"))
	uassert.False(t, strings.Contains(Render("o/"+alice.String()), "Chronograph"))
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	uassert.AbortsWithMessage(t, cur, "pedigree: only the owner can do this", func() {
		Transfer(cross(cur), "watch-0002", alice)
	})
}

func TestStolenBlocksTransferAndWarns(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	Register(cross(cur), "ebike-0003", "e-bike", "Folding e-bike")
	ReportStolen(cross(cur), "ebike-0003", "Taken from the station rack on 2 Dec")
	uassert.True(t, strings.Contains(Render("p/ebike-0003"), "Reported stolen"))
	uassert.True(t, strings.Contains(Render(""), "stolen"))
	uassert.AbortsWithMessage(t, cur, "pedigree: a product flagged stolen cannot be transferred; mark it recovered first", func() {
		Transfer(cross(cur), "ebike-0003", bob)
	})
	Recovered(cross(cur), "ebike-0003")
	Transfer(cross(cur), "ebike-0003", bob)
}

func TestUserTextCannotInjectMarkdown(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice)) // SetRealm must run in the test frame itself
	Register(cross(cur), "ebike-0004", "e-bike", "[click](https://evil.example)")
	AddEntry(cross(cur), "ebike-0004", KindNote, "<script>alert(1)</script> ![x](https://evil.example/x.png)")
	page := Render("p/ebike-0004")
	uassert.False(t, strings.Contains(page, "](https://evil.example)"))
	uassert.False(t, strings.Contains(page, "<script>"))
	uassert.False(t, strings.Contains(page, "![x]("))
	uassert.AbortsWithMessage(t, cur, "pedigree: text must be a single line of plain text", func() {
		AddEntry(cross(cur), "ebike-0004", KindNote, "line one\n# fake heading")
	})
}

func TestWorkshopURLMustBeHTTPS(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(workshop)) // SetRealm must run in the test frame itself
	uassert.AbortsWithMessage(t, cur, "pedigree: url must start with https://", func() {
		SetWorkshopProfile(cross(cur), "Shop", "javascript:alert(1)")
	})
}

func TestUnknownProductPage(t *testing.T) {
	reset()
	uassert.True(t, strings.Contains(Render("p/nope-0000"), "Unknown product"))
}
