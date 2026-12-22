# Meta Card Counter

An independent iPhone practice app built on Meta’s CameraAccess sample. **Hi-Lo practice uses three decks** shuffled together. Each shoe contains 156 cards. Shuffle starts over, and Check my count reveals the current total.

## Reinstall from GitHub

Use a Mac with Xcode 26.4 or later, Git and Python 3.9 or later. The pinned sample targets iOS 17.2 or later. Review the [Meta Wearables Developer Terms](https://wearables.developer.meta.com/terms) before using the SDK.

```sh
git clone https://github.com/ttalas105/meta-card-counter.git
cd meta-card-counter
python3 prepare.py
open .meta/samples/CameraAccess/CameraAccess.xcodeproj
```

1. In Xcode select the **CameraAccess** target, open **Signing & Capabilities**, and select your Apple development team. Use a bundle identifier registered to that team. The original developer can reuse the original identifier.
2. Connect and unlock the iPhone, select it in Xcode, and press **Run**. Complete any iPhone Developer Mode prompt.
3. For glasses features, pair the glasses in Meta AI and enable Meta’s Developer Mode with a linked, verified developer account. In Count Practice open **Glasses → Connect → Start Session → Preview**. Approve camera access when prompted.

The setup script fetches the SDK sample at the commit in `MetaRevision`, then integrates the files in `Practice/`. It refuses to overwrite an existing `.meta` directory. If you change the source, rename the old generated folder before running setup again. Keep hand-written changes outside the generated folder.

### Personal calibration

The default build uses generic references. To restore personal post-session matching, set `PRACTICE_FEATURES` to the absolute path of your private `practice.dat` **before** running setup. A calibrated build embeds the descriptors in the generated project. Keep that project and the resulting app private. No Apple signing keys, Meta credentials, personal recordings or personalized descriptors are bundled in this source repository.

## Practice and review

- **Practice** runs without glasses. Cards 2–6 add one, 7–9 add zero, and tens through aces subtract one.
- **Glasses** shows one centered rank during preview. Recording suspends the preview label. Use a contrasting surface and leave a short gap between cards, especially equal ranks.
- **Session review** starts when you stop a recording. Tap a timestamp to replay, edit a rank, remove a duplicate, or add a missed card. Share the clip before closing if you want to keep it. Closing discards the temporary clip and edits.
- **Review** checks a saved photo. Confirm each marker before relying on the total. Gaps, occlusion, glare and unfamiliar artwork can lead to missing, duplicate or incorrect results.

## Development

Run `./test.sh` for the three-deck and pattern checks. See [all test suites](Tests/README.md) for optional photo, recording and benchmark checks.

The reference features were derived from [Webisso](https://github.com/Webisso/playing-cards), [hanhaechi](https://github.com/hanhaechi/playing-cards) and [Deck of Cards](https://github.com/crobertsbmw/deckofcards). Generation tools and attribution notices are under `Tools/`. Review upstream terms before redistribution. This project is unaffiliated with Meta or Ray-Ban.
