# Pedigree

**A public logbook for things that change hands.** Before you buy a used e-bike, watch or tool, read what happened to it: services, repairs, part swaps, previous owners, and whether it was reported stolen.

Pedigree is a realm on [Gno.land](https://gno.land). Its pages render directly in gnoweb, so the "app" is a link you can print on a QR sticker.

- **Live on the Onyx testnet (`onyx-1`):** https://onyx.testnets.gno.land/r/g19n2fg86lspwe67efy0g668s8kv2cgnz73cafx3/pedigree (realm `gno.land/r/g19n2fg86lspwe67efy0g668s8kv2cgnz73cafx3/pedigree`, demo data loaded with `tools/demo-data.sh`)
- **Demo video (1:55):** https://youtu.be/PCm2_sP7wOE

![A product page: history, workshop entries and the buyer checklist](media/product.png)

## Why

Second-hand e-bikes and watches sell on trust. A paper service book can be forged, a seller's word can't be checked, and stolen bikes resurface on marketplaces. Pedigree gives each item one public history where:

- **only the owner and the workshops they approve can write** (a random address can't add a fake "full service");
- **entries can't be edited or deleted**, and each records its author, the author's role at the time, the block height and the date;
- **selling moves ownership on-chain**: `Transfer` clears workshop approvals, so the new owner decides whom to trust;
- **stolen flags block transfers**, and every page shows a warning until the owner marks the item recovered.

## Use it

| Who | Call | What happens |
|---|---|---|
| Owner | `Register(id, category, title)` | Creates the log. `id` is 4-40 chars of `a-z 0-9 -`, e.g. the code on a sticker. **Never use the raw serial number:** the log is public |
| Owner | `ApproveWorkshop(id, addr)` / `RevokeWorkshop(id, addr)` | Grants or removes write access for one product (up to 20 workshops) |
| Owner or approved workshop | `AddEntry(id, kind, text)` | `kind` is `service`, `repair`, `inspection`, `part-swap` or `note`; `text` is one line of up to 280 bytes |
| Workshop | `SetWorkshopProfile(name, url)` | The name shown next to its entries. The URL must be https. It is self-declared, and the page says so |
| Owner | `Transfer(id, newOwner)` | Hands the item over and clears workshop approvals. Refused while the item is flagged stolen |
| Owner | `ReportStolen(id, text)` / `Recovered(id)` | Sets or clears the warning |
| Anyone | `Info(id)`, `CanWrite(id, addr)` | Read-only helpers for other realms and apps |

**Pages** (`Render`):
- `:` home, with stats and the latest products;
- `:p/<id>` the product page, the one to link from the QR sticker;
- `:o/<addr>` an owner's products;
- `:w/<addr>` a workshop's profile.

### Try it locally

```sh
gnodev local ./realm          # http://127.0.0.1:8888/r/hokentech/pedigree
sh tools/demo-data.sh test1 workshop buyer   # keys from your local gnokey keybase, funded in gnodev
gno test ./realm              # 8 tests
```

## Safety choices

- **All user text is sanitized** before it reaches a page (`p/nt/markdown/sanitize`: `InlineText`, `TableCell`). Titles, categories and notes can't inject links, images, HTML or headings. Text is limited to one line with no control characters, and a test covers injection attempts.
- **Bounded state per product:** at most 500 entries and 20 workshops. A page shows the newest 50 entries, so a busy log never makes rendering expensive.
- **Owner-only event kinds** (`registered`, `transfer`, `stolen`, `recovered`) can't be written through `AddEntry`.
- **Privacy:** ids are tags chosen by the owner, not serial numbers, and the home page says so.

## Built with

Gno 1.8 (`p/nt/avl`, `p/nt/mux`, `p/nt/ufmt`, `p/nt/markdown/sanitize`), tested with `gno test` and `gnodev`. The code was written with Claude Code (Anthropic) as the coding agent, and every line was reviewed and tested.

The project was started on 28 Nov 2026 for the Gnome Tavern hackathon.

MIT © 2026 Hoken Tech S.R.L.
