# Tests

Run from the repository root on macOS with Xcode. The runner builds temporary executables and cleans them up after each run. Paths below are placeholders for local fixtures. No recordings or test photographs are stored in Git.

| Command | What it checks |
| --- | --- |
| `./test.sh` | 100 shuffled three-deck shoes and synthetic pip layouts |
| `./test.sh Recording DECK2` | Encoded video with a repeated five and all face ranks |
| `./test.sh Lighting DECK2` | Four brightness levels and blank frames |
| `./test.sh Detail DECK1/png` | Eight generated HEVC recordings with varying position and tilt |
| `./test.sh Deal CLIP.mov 5,2,3,4,6,7,8,9,10,J,Q,K,A` | Exact labeled sequence for a user-supplied deal |
| `./test.sh Sparse THREE.jpg` | Single three at different image sizes |
| `./test.sh Photos PHOTO.jpg` | Pip candidates by resolution and rotation |
| `./test.sh ReviewPhoto PHOTO.jpg DECK2` | Whole-card photo output and test sheets |
| `./test.sh Distance DECK1 DECK2` | Original pip-based benchmark |
| `./test.sh Live DECK1 DECK2 DECK3` | Single-card rank predictions |
| `./test.sh Sequence DECK1 DECK2 DECK3` | Confirmation and clearing across simulated movement |
| `./test.sh Review DECK1 DECK2 DECK3` | Review predictions on tilted and resized samples |

For replay with personal calibration, set `PRACTICE_FEATURES` as described in the [setup guide](../README.md). Use a comma-separated list of expected ranks with no spaces. Benchmark commands print measurements to stdout. Save results outside the repository. A correct final total can hide missed or substituted cards, so compare the whole sequence. The decks below also supplied reference features. These tests measure regressions on known artwork and cannot establish accuracy on unfamiliar decks.

## Optional external fixture folders

- DECK1 is [Webisso](https://github.com/Webisso/playing-cards/tree/50a3f7be7d6b7248da5f5c56533e1c5414aefb40).
- DECK2 is [hanhaechi](https://github.com/hanhaechi/playing-cards/tree/a2ae47e26838a1e1da9e756af10d0f6a6ef5bdcf).
- DECK3 is [Deck of Cards](https://github.com/crobertsbmw/deckofcards/tree/fa7d8f08e1ba1f2304216374585e65a614e1fb8d). Only the files in `static/img` are needed.

For a quick device check, open Practice. Confirm the label begins at three decks and zero of 156 cards. Deal past card 52 and verify the count and progress continue. Shuffle should reset the shoe and hide the previous count.
