<div align="center">

<img src="docs/cover.svg" alt="SafariHome — External links open in a new tab in the same Safari window." width="100%">

**[Download for Mac](https://github.com/zv3zdochka/SafariHome/releases/latest/download/SafariHome-universal.zip)** &nbsp; · &nbsp; [Install](#install) &nbsp; · &nbsp; [Build from source](#build-from-source) &nbsp; · &nbsp; [Troubleshooting](#troubleshooting)

<sub>macOS 14+ &nbsp; / &nbsp; Apple silicon and Intel &nbsp; / &nbsp; Swift &nbsp; / &nbsp; Apache 2.0</sub>

</div>

## Keep your Tab Groups organized

You're working in a Safari Tab Group when someone sends you a link in Telegram. Clicking it can open a whole new window. **SafariHome** switches the existing window to its regular tabs and hands the link to Safari. Your work tabs stay together.

The regular tabs appear at the top of Safari’s sidebar, sometimes labeled **Homepage**, **Default**, or **3 Tabs**. SafariHome opens the destination directly. It never loads an intermediate home page.

| When you follow a link | What SafariHome does |
| --- | --- |
| A named Tab Group is open | Switches to regular tabs in the same window. |
| You're already in regular tabs | Hands the link straight to Safari. |
| All Safari windows are minimized | Restores an existing window and checks its identity before switching tabs. |
| Safari is closed | Lets Safari launch and handle the link normally. |

## Install

1. Download the [universal ZIP](https://github.com/zv3zdochka/SafariHome/releases/latest/download/SafariHome-universal.zip). Unzip it and move **SafariHome.app** to **Applications** before launching it. Keep just one installed copy.
2. Open **SafariHome**. In **System Settings → Privacy & Security → Accessibility**, enable **SafariHome**. If it is missing, click **+** and choose the app.
3. Choose **Use “SafariHome”** when macOS asks about your default browser. If the prompt times out, reopen SafariHome or choose it under **System Settings → Desktop & Dock → Default web browser**.
4. In **Safari → Settings → Tabs**, set **Open pages in tabs instead of windows** to **Always**. To bring new tabs to the front, enable **When a new tab or window opens, make it active**.

> [!IMPORTANT]
> The download is ad hoc signed and has not been notarized by Apple. macOS may block the first launch. Review [Apple’s guidance on opening downloaded apps](https://support.apple.com/en-us/102445) or [build from source](#build-from-source). Keep Gatekeeper enabled.

### Try it

Select a Tab Group, minimize the window, then open a link from Notes or run this in Terminal.

```sh
open 'https://example.com/'
```

Look for the same window to return with **Example Domain** in its regular tabs. Switch back to your group to find your original tabs.

## Why macOS calls it a browser

The [default browser setting](https://support.apple.com/en-us/102362) determines which app receives web links. SafariHome receives the URL, uses [Accessibility](https://support.apple.com/guide/mac-help/mh43185/mac) to select regular tabs, then explicitly asks Safari to open the URL. Safari handles rendering, cookies, logins, and history.

- **Permissions.** Accessibility grants broad control over the Mac. The app uses it to inspect Safari window and sidebar controls, restore a minimized window, and select the regular tabs. You can review [the selection code](Sources/Safari.swift) and [the handoff](Sources/Route.swift).
- **Privacy.** SafariHome sees the full incoming URL, including any query string. It keeps pending links in memory. It has no analytics, URL log, clipboard integration, or network client. Safari and the destination site still receive the request.
- **Background activity.** The app launches on demand and normally exits after eight idle seconds. It installs no login item, daemon, or Safari extension.

## Troubleshooting

<details>
<summary><strong>Links still open a separate window</strong></summary>

Check the default browser and Safari’s Tabs setting above. Test from Terminal using the command in [Try it](#try-it). Apps with built-in browsers can skip the system handler. If an app offers an option to open links externally, enable it.

SafariHome prefers a visible browser window. When all are minimized, it uses the main window if available, then the first eligible window reported by macOS. Profiles, private browsing, a modal sheet, or a changed Safari interface can affect the result. If it cannot confirm the regular tabs, SafariHome still forwards the URL to Safari, which may open a separate window.

</details>

<details>
<summary><strong>Accessibility is enabled but stopped working after an update</strong></summary>

A new ad hoc signature can invalidate the previous grant even if the switch still looks enabled. Remove only the SafariHome entry using **−**, add the current copy using **+**, then enable it and reopen SafariHome. Leave your other permissions unchanged.

</details>

<details>
<summary><strong>The sidebar briefly appears, or the app disappears from the Dock</strong></summary>

SafariHome may briefly reveal a hidden sidebar to select regular tabs, then hide it again. The app runs without a permanent Dock or menu bar icon. Reopen it from Applications to check setup.

</details>

## Build from source

Use a Mac with a recent Xcode or Command Line Tools installation and the macOS SDK. The project uses only Apple frameworks.

```sh
git clone https://github.com/zv3zdochka/SafariHome.git
cd SafariHome
./scripts/test.sh
./build.sh
```

Unzip the **native** archive in `build/` and follow the [installation steps](#install). Use `./build.sh universal` to include both arm64 and x86_64. The build script signs locally, unpacks the archive into a temporary directory, and verifies the signature.

The [testing notes](docs/testing.md) explain the checks and the limits of compatibility testing. The deployment target is macOS 14. The Safari interface was tested on macOS 26.5.2 on Apple silicon.

## Uninstall

Choose **Safari** or your previous browser in **System Settings → Desktop & Dock → Default web browser** first. Then remove SafariHome under **Privacy & Security → Accessibility** and move the app to the Trash. Any Safari tab preferences you changed remain in place.

## License

[Apache License 2.0](LICENSE) · [Notice](NOTICE)

SafariHome is an independent project. Apple does not sponsor or endorse it.
