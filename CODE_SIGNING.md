# Code signing policy

**Status:** AM Updater is not signed yet. This project is applying for free code signing by SignPath.io with a certificate by SignPath Foundation. This page will say so when a signed version exists.

- **What will be signed:** only `AMUpdater.exe`, built by the workflow `.github/workflows/am-updater.yml` from the source in this repository.
- **Authors and reviewers:** [byrd90](https://github.com/byrd90). Changes from anyone else are reviewed before they are merged.
- **Approver:** [byrd90](https://github.com/byrd90) approves each signing by hand.
- **Privacy policy:** https://am.byrd90.com/privacy
- **System changes:** the program writes to the WoW Forever AddOns folder and its own folder. It asks before it starts with Windows. Uninstall is in the menu of its icon by the clock.
