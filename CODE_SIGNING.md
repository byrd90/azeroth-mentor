# Code signing policy

**Status (December 27, 2026):** not signed. The application to the SignPath Foundation is being prepared and has not been sent yet. This line changes when it is sent, accepted or declined.

If accepted: free code signing provided by SignPath.io, certificate by SignPath Foundation.

- **What will be signed:** only `AMUpdater.exe`, built by the workflow `.github/workflows/am-updater.yml` from the source in this repository.
- **Authors and reviewers:** [byrd90](https://github.com/byrd90). Changes from anyone else are reviewed before they are merged.
- **Approver:** [byrd90](https://github.com/byrd90) approves each signing by hand.
- **Privacy policy:** https://am.byrd90.com/privacy
- **System changes:** the program writes to the WoW Forever AddOns folder and its own folder. It works only while its window is open: it does not start with Windows, does not use the registry and does not replace itself. Uninstall is a button in its window.
