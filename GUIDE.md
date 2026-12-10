<p align="center"><img src="Support/logo.png" width="96" alt="PY-Surf logo"></p>

<h1 align="center">PY-Surf Guide</h1>

<p align="center">A browser for researchers, lecturers, and students on macOS<br>
Version 1.0 · <a href="PANDUAN.md">Versi Bahasa Indonesia</a></p>

---

## Contents

1. [What PY-Surf is and why it helps](#1-what-py-surf-is-and-why-it-helps)
2. [Requirements](#2-requirements)
3. [Installing PY-Surf](#3-installing-py-surf)
4. [Your first five minutes](#4-your-first-five-minutes)
5. [Everyday browsing](#5-everyday-browsing)
6. [Workspaces: one space per project](#6-workspaces-one-space-per-project)
7. [One-click citations](#7-one-click-citations)
8. [Reference lists](#8-reference-lists)
9. [PDF library](#9-pdf-library)
10. [Article badges: free, paywalled, retracted](#10-article-badges-free-paywalled-retracted)
11. [Access through your university library](#11-access-through-your-university-library)
12. [Highlights, notes, and copy with citation](#12-highlights-notes-and-copy-with-citation)
13. [Search Workspace](#13-search-workspace)
14. [Themes and appearance](#14-themes-and-appearance)
15. [Saving RAM](#15-saving-ram)
16. [Privacy: what leaves your Mac](#16-privacy-what-leaves-your-mac)
17. [Moving from other apps, backup, and restore](#17-moving-from-other-apps-backup-and-restore)
18. [Example workflow: writing a literature review](#18-example-workflow-writing-a-literature-review)
19. [Keyboard shortcuts](#19-keyboard-shortcuts)
20. [FAQ and troubleshooting](#20-faq-and-troubleshooting)
21. [Reporting problems and suggesting features](#21-reporting-problems-and-suggesting-features)

---

## 1. What PY-Surf is and why it helps

PY-Surf is a Mac web browser designed for **research work**: finding literature, reading journal articles, collecting references, and writing manuscripts. A normal browser only opens pages; PY-Surf also helps you **manage what you read**.

**Main benefits:**

| Task | Without PY-Surf | With PY-Surf |
|---|---|---|
| Creating a citation | Copy title, authors, journal one by one, or open another app | One click on ❝ → APA 7 / IEEE ready to paste into Word |
| Managing references | A list in Word or a separate app | References collected automatically per project, exportable to Zotero/Mendeley/LaTeX |
| Saving PDFs | Random file names (`1-s2.0-S0140…pdf`) in Downloads | Saved neatly as `Author Year - Title.pdf` in the project folder |
| Taking reading notes | Paper or a separate notes app | Highlights right on the page + per-article notes, exportable to Markdown |
| Quoting a sentence | Copy the text, then type the citation by hand | “Quote” (Author et al., 2023) copied in one go |
| Finding free versions | Searching Google Scholar/ResearchGate by hand | A green **Free PDF** badge appears automatically when a legal version exists |
| Avoiding problematic papers | Rarely checked | A red **Retracted** badge for retracted articles |
| Many projects at once | Dozens of mixed-up tabs | A separate workspace per project; unused tabs "sleep" |

**Who is it for?** Undergraduate to doctoral students writing a thesis or dissertation; lecturers and researchers writing journal articles; anyone who reads scholarly literature often.

**PY-Surf principles:**
- **Lightweight:** built on WebKit (the same engine as Safari), not Chromium, so it's easy on RAM and battery.
- **Private:** trackers and ads are blocked; all research data stays on your own Mac, not on a server.
- **Free and open:** the source code is open on GitHub for anyone to inspect.
- **Two languages:** Indonesian and English.

---

## 2. Requirements

- **macOS 14 Sonoma** or later (including macOS 15 Sequoia and macOS 26).
- **Apple silicon** (M1, M2, M3, M4, …) or **Intel** Macs. One app runs on both.
- About 30 MB of disk space.

To check your macOS version: Apple menu  → **About This Mac**.

---

## 3. Installing PY-Surf

### 3.1 Download

1. Go to **https://github.com/periyad1/PY-Surf/releases/latest**.
2. Under **Assets**, click **`PY-Surf-x.y.z.dmg`** (x.y.z is the version number).
3. Open the downloaded DMG and **drag the PY-Surf icon into the Applications folder**.
4. Eject the DMG.

### 3.2 Opening it the first time (important)

PY-Surf is a free app that is **not registered with Apple** (registration costs USD 99 per year). Because of that, macOS shows a warning the first time you open it, such as *"Apple could not verify PY-Surf…"*. This is **expected** and only has to be done **once**.

#### macOS 15 Sequoia and later

1. Open **PY-Surf** from Applications. When the warning appears, click **Done** (don't choose "Move to Trash").
2. Go to Apple menu  → **System Settings** → **Privacy & Security**.
3. Scroll down to **Security**. You'll see *"PY-Surf was blocked…"* → click **Open Anyway**.
   > This button only appears for about **an hour** after you try to open the app. If it's not there, repeat step 1.
4. Click **Open Anyway** again and enter your **Mac password**.
5. PY-Surf opens. From now on, open it like any other app.

#### macOS 14 Sonoma

1. In Finder, open the **Applications** folder.
2. **Right-click** (or Control-click) **PY-Surf** → choose **Open**.
3. In the warning dialog, click **Open** again.

#### Alternative using Terminal (any macOS version)

If the steps above don't work, open **Terminal** (Launchpad → Other → Terminal), paste this command, and press Return:

```bash
xattr -dr com.apple.quarantine /Applications/PY-Surf.app
```

PY-Surf will then open normally.

> **Is it safe?** The warning appears because PY-Surf doesn't pay for Apple registration, not because it's harmful. All of PY-Surf's code is open on GitHub. Download it **only** from the official Releases page above.

### 3.3 Updates

PY-Surf checks for new versions automatically. When one is available, a bar appears at the top of the window → click **Download update** → **Open DMG** → drag PY-Surf into Applications → choose **Replace**. Click **What's new** to read the changes. Your data (workspaces, references, notes) is **kept**.

After an update, macOS may ask for approval again; repeat step 3.2.

To check manually: **PY-Surf → Check for Updates…**

### 3.4 Making it your default browser (optional)

**PY-Surf → Settings (⌘,) → General → Make PY-Surf the Default Browser…**, then confirm in the macOS dialog. Links from Mail, Word, and other apps will open in PY-Surf.

---

## 4. Your first five minutes

The first time you open PY-Surf, a five-page **welcome window** appears. On the last page, set up these three things:

1. **Search engine.** Choose **Google Scholar** if most of your searches are for literature, or DuckDuckGo/Google/Bing for general searches.
2. **PDF library folder.** Click **Choose…** and create or pick a folder, e.g. `Documents/PY-Surf`. All journal PDFs are saved here, organized per project.
3. **Library proxy (optional).** If your university has EZproxy, enter its address (see [section 11](#11-access-through-your-university-library)).

Then create your first workspace: click the workspace button at the top left (it says **Main**) → **New Workspace…** → choose the **Dissertation**, **Journal Manuscript**, **Teaching**, or **Personal** template.

You can reopen the welcome screen anytime: **Help → Show Welcome**.

---

## 5. Everyday browsing

### Address bar

- Type an **address** (`nature.com`), **keywords** (`driver fatigue detection`), or **just a DOI** (`10.1109/5.771073`). A DOI opens directly through doi.org.
- As you type, **suggestions** appear from open tabs, bookmarks, and history, plus **online search suggestions** from your chosen search engine. Pick one with ↑/↓ and press Return. Online suggestions can be turned off in **Settings → General**, and are never used in private windows.
- 🔒 means a secure (HTTPS) connection.
- **Copy button (📄)**: copies the page address, and the icon briefly turns into ✓. **Click and hold** to copy the *title + address*, a *Markdown link*, or the *DOI link*. Shortcut: **⌃⌘C**.
- **Paste button (📋)**: opens whatever is on the clipboard right away, whether it's an address, keywords, or a DOI. **Click and hold → Paste to Edit** if you want to change it first. Shortcut: **⌃⌘V**. Addresses split over two lines (common when copying from PDFs) are joined automatically.

### Tabs

- **⌘T** new tab, **⌘W** close tab, **⇧⌘T** reopen the last closed tab.
- **⌃Tab** / **⌃⇧Tab** go to the next/previous tab. **⌘1** … **⌘8** jump to tabs 1–8, **⌘9** to the last tab.
- **Drag** a tab left or right to reorder it. Pinned tabs can only be reordered among pinned tabs.
- **Search Tabs (⇧⌘A)**: find an open tab (and references, notes, bookmarks) in one box.
- The active tab is marked with the **workspace color** and a bold title.
- A 🌙 icon on a tab means it's **asleep** to save RAM; it reloads when you click it.
- Right-click a tab to close it, put it to sleep, or move it to another workspace.
- **Pin a tab** (right-click the tab → **Pin Tab**, or **File → Pin Tab**) for sites you always use in that workspace, like Google Scholar, Overleaf, or your student portal. Pinned tabs:
  - show compactly (an icon with a 📌 mark) at the far left of the tab bar;
  - **can't be closed**, whether with ✕, ⌘W, or by the site itself;
  - **stay saved in the workspace**, even after you quit and reopen PY-Surf;
  - stay pinned if you move them to another workspace;
  - can still go to sleep to save RAM, and reload when clicked.

  To close one: right-click → **Unpin Tab**, then close it as usual.

### New Tab page

Shows the workspace name, a **search box** (type an address, keywords, or a DOI, then press Return), **bookmarks** (filterable by category), and **recently visited sites**. Hover over a site and click **✕** to remove it from the list, or click **Clear All**. Your full history (⌘Y) is kept; a removed site comes back if you visit it again.

### Download location

By default, files go straight to your **Downloads** folder. Change this in **Settings (⌘,) → General → Download location**, or right from the Downloads panel (⬇︎ button → **Save to:**):

- **Save straight to Downloads** (default).
- **Ask where to save each time**: a *Save As…* dialog lets you pick the folder and file name before the download starts. Click **Cancel** to cancel the download.
- **Save straight to a chosen folder**: pick any folder once (e.g. `Documents/Course Materials`), and every download goes there.

To save somewhere else just once without changing the setting: right-click → **Download Linked File As…** or **Download Image As…**.

> Journal PDFs saved with **Save PDF to Project** still go to your PDF library folder (section 9), not the download location.

### Reader

**Why:** read long articles comfortably, without ads, menus, and pop-ups.

- Click **📄** in the address bar, or press **⌥⌘R** (**View → Show Reader**).
- Adjust the **text size** (A− / A+), **Serif/Sans** typeface, and **Light, Sepia, or Dark** theme. Your choices are remembered.
- Clicking a link inside Reader opens it in the tab.
- **Save as PDF** (the ⬇︎📄 button in the Reader bar, or **⇧⌘S** while Reader is open): a clean PDF with just the article text, light theme, in your chosen text size and typeface.
- **Close** or press **esc** to return to the original page.
- Not every page fits, e.g. a site's home page or a login page. If it can't, a short notice appears.
- Highlights and citations still come from the original page.

### Journal quality (Q1–Q4, SINTA, discontinued)

**Why:** see a journal's standing at once, whether you're choosing sources or a journal to publish in.

- On an article page with a DOI, badges appear in the address bar: **Q1/Q2/Q3/Q4** (Scopus/SJR quartile, green → orange) and a red **Scopus ✕** if the journal is on Scopus's *discontinued* list.
- Click the badge for details: publisher, ISSN, SJR, **DOAJ** status, h-index, 2-year mean citedness, plus **Check SINTA**, **SCImago**, and **Scopus** buttons.
- **One-time setup (Settings → Research → Journal quality):**
  - **SJR quartiles:** open scimagojr.com → *Journal Rankings* → **Download data** (free), then **Import SCImago File…**.
  - **Scopus discontinued:** download the *Discontinued titles* list from the Scopus (Elsevier) site, open it in Excel/Numbers, **save as CSV**, then **Import List (CSV)…**.
  - Update once a year.
- **SINTA** ranks have no open data, so they're checked on the SINTA site with the **Check SINTA** button (searched by ISSN).

### PDF annotation

**Why:** read and mark up journal PDFs without another app, with notes kept inside the PDF.

- In a PDF tab, click **✎** in the address bar or press **⇧⌘E**. From **References**: right-click → **Annotate PDF…** (for PDFs saved to a project).
- Select text, then choose a **yellow/green/blue highlight** or **underline**. **Note** adds a sticky note; the **eraser** removes annotations on the selected text.
- **Copy Highlights** copies every highlight and note as a Markdown list with page numbers and the title/DOI, ready for Notes, Word, or Notion.
- **Save (⌘S):** a PDF from the project library is replaced with the annotated version; a PDF from the web is saved where you choose. Annotations live inside the PDF file, so Preview, Adobe Reader, and Zotero show them too.

### Reading queue

**Why:** manage dozens of papers for a literature review or dissertation.

- In the **References** window, click the status icon on the left of each reference: **To read → Reading → Read → Cited**.
- **Write Summary…** (same menu) stores a short summary shown under the citation and included in search.
- Filter the list with the status picker in the toolbar (with counts).

### New paper alerts

**Why:** never miss new publications on a topic or from authors you follow.

- **Research → New Paper Alerts…** (**⇧⌘K**). Choose **Topic** (keywords, searched in titles & abstracts) or **Author**, then **Add**.
- PY-Surf checks when it opens and once a week, and sends a **notification** when there are new papers (allow notifications when asked). A blue number marks papers you haven't seen.
- Click an alert to see papers from the last 45 days; **Open** opens one in a tab. Right-click to check now or delete.

### Citation Trail

**Why:** trace the literature quickly (*snowballing*) for a literature review.

- On an article page with a DOI, click **⛬** (Citation Trail) in the address bar or press **⇧⌘J** (**Research → Citation Trail…**).
- **Cited by:** papers that cite this article, most cited first (*forward* search).
- **References:** papers this article cites (*backward* search).
- Each row: **Open** (in a new tab), **+ Reference** (added straight to the active workspace's References, complete from doi.org), and **⑂** to follow that paper's trail. **←** goes back to the previous trail.
- Filter by words in the title, author, or journal; **Load more** for the next 25 papers.
- Data from **OpenAlex** (free and open); only the DOI is sent. Very new papers or papers without a DOI may not be available yet.

### Split View

**Why:** read a paper while writing in Google Docs or Overleaf, or compare two articles, in one window.

- Press **⇧⌘D** (**Navigate → Split View**): the tab you used last appears on the right. Or right-click a tab → **Open on the Right**.
- Drag the middle line to set the left/right width.
- The address bar controls the **left** tab. Click **⇄** in the right tab's header to swap; **✕** closes split view (the tab stays open).
- The right tab isn't put to sleep while it's showing. The AI panel can still open beside it.

### Saved passwords

**Why:** no more retyping your SINTA, campus SSO, journal portal, or email logins.

- **Saving:** after you sign in to a site, **Save the password for …?** appears above the page. You can correct the username before clicking **Save**. Choose **Never for this site** to stop being asked there. Two-step sign-ins (e.g. Google: email first, then password) are recognized.
- **Filling in:** just **click the email or password field** on a sign-in page, touch **Touch ID**, and the form is filled in (choose an account if there are several). You can also use the **🔑** button in the address bar or **⌥⌘A** (**Edit → Fill In Password**). After Touch ID, your Mac doesn't ask again for 5 minutes.
- **When to fill in** can be changed in **Settings → Passwords → Autofill**: when a sign-in field is clicked (recommended), only with the 🔑 button, or as soon as a sign-in page opens (less safe).
- **Managing:** **Settings → Passwords** (or **Edit → Passwords…**): search, show (👁, with Touch ID), copy (the clipboard is cleared after 60 seconds), or delete.
- **Moving from Google / Chrome / Mac Passwords:** export your passwords to a CSV file (Google: passwords.google.com → Settings → Export passwords; Chrome: Settings → Autofill → Password Manager → Export; Mac Passwords app: File → Export), then click **Import CSV…** in PY-Surf. Afterwards PY-Surf offers to move the CSV to the Trash, because it isn't encrypted.
- **Leave PY-Surf any time:** **Export CSV…** creates a file you can import into the Mac Passwords app, Google, Chrome, or Firefox.

**Security:** passwords are stored encrypted in your **Mac Keychain**, never sent anywhere, and not included in PY-Surf backups. Sites can't read saved passwords. Forms are only filled in after your own click (fake clicks from the site are ignored), only in visible fields, only on sites whose address matches, and iframes from other sites (e.g. ads) are never filled in. Private windows never offer to save passwords.

**Limits:** these passwords don't sync to iPhone/iPad, and *passkey* sign-in isn't supported yet (both need special Apple permissions for paid developer apps). When you change Macs, move them with Export CSV → Import CSV.

### AI panel

**Why:** ask an AI about the article you're reading without switching apps or tabs.

- Click **✨ AI Panel** in the toolbar or press **⌥⌘I**. The panel opens to the right of the page. Drag the line on its left edge to change its width.
- Choose the AI at the top of the panel: **Gemini, ChatGPT, Claude, Perplexity, Copilot, or NotebookLM**. Sign in once with your own account; existing subscriptions (e.g. Gemini Pro, ChatGPT Plus, Claude Pro) still apply. No API key and no cost from PY-Surf.
- **Send to AI:** pick a ready-made prompt: *Summarize this article, Explain the method, Weaknesses & limitations, Points for a literature review, Explain the key terms, Translate,* or *Send the text only*. PY-Surf takes the article text (or just the text you selected), adds the title, address, and DOI, and pastes it into the chat box. Check it, then press **Enter**. Shortcut for *Summarize*: **⇧⌥⌘I**. If the text didn't go in, click the chat box and press **⌘V**.
- Very long text is cut at about 30,000 characters. For PDFs, select and copy the text, or upload the PDF to the AI directly.
- Links in AI answers open in a new tab. **↗** opens the conversation in a tab.
- **Saves RAM:** the AI page only loads when you first open the panel, and is released from memory when the panel has been closed for more than 10 minutes.
- The AI panel isn't available in private windows.

**Privacy:** page text is only sent to the AI you chose when you press **Send to AI**, and is subject to that AI provider's privacy policy. Don't send confidential data or research data you aren't allowed to share.

### Sync from Google Chrome

**Why:** what you open and search in Chrome also shows up in PY-Surf, handy if you still use Chrome alongside PY-Surf.

- Open **Settings → Data → Sync from Google Chrome**, click **Connect Chrome…**, then click **Allow** (the Chrome folder is already selected). Only once.
- After that, automatically every ~30 seconds:
  - Chrome **history** goes into PY-Surf's History (⌘Y) and address bar suggestions. The first sync takes the last 90 days.
  - **Search terms** from Chrome appear as suggestions while you type in PY-Surf's address bar.
  - **New bookmarks** from Chrome arrive in the **Chrome** or **Chrome – folder name** categories (can be turned off). Bookmarks you delete in PY-Surf don't come back.
- Several Chrome profiles? Choose the profile in the same settings.
- **Get Tabs from Chrome** (**Navigate** menu, or the button in the same settings): every tab open in Chrome is added to PY-Surf as a sleeping tab that only loads when you open it, so it doesn't use RAM right away. The first time, macOS asks to let PY-Surf access Chrome (**System Settings → Privacy & Security → Automation**).
- **Remove Chrome History** removes all history and searches taken from Chrome, without touching PY-Surf's own history.

**Limits:** one way (Chrome → PY-Surf) and only Chrome on the same Mac. Chrome on your phone/other Macs and your Google account can't be synced, because Google's Chrome Sync is closed to other browsers. Chrome passwords aren't read; move them with **Export CSV → Import CSV** (see *Saved passwords*). PY-Surf never changes Chrome's data.

### Bookmarks and categories

**Why:** your bookmarks don't pile up in one long list. Group them, e.g. *Journals*, *Databases* (Scopus, Web of Science), *University* (student portal, library), *Writing Tools* (Overleaf, Grammarly).

- **Add:** click **☆** in the address bar. The bookmark is saved right away, and a small box appears so you can change its **title** and choose a **category**. There's also a **New Category…** button. Click **★** again to change the category or remove the bookmark.
- **⌘D** adds a bookmark to the last category you used, or removes it if it already exists.
- **Manage Bookmarks (⌥⌘B):** **Bookmarks → Manage Bookmarks & Categories…**
  - Left column: **All Bookmarks**, **Uncategorized**, and your categories with their counts.
  - **New Category** (+ button at the bottom). Right-click a category to **Rename**, **Move Up/Down**, **Open All in New Tabs**, or **Delete Category**. Bookmarks in a deleted category move to *Uncategorized*; they aren't deleted.
  - **Drag** a bookmark onto a category on the left to move it, or right-click → **Move To**.
  - Double-click to open; right-click → **Edit…** to change the title.
  - The search box at the top right searches titles, addresses, and category names.
- The **Bookmarks menu** shows one submenu per category, with **Open All in New Tabs**.
- **New Tab page:** pick a category in the row of buttons above the bookmarks.
- **Import** from Safari/Chrome/Firefox (see section 17): folders from your old browser become categories automatically.

### Other features

| Feature | How |
|---|---|
| Bookmarks | ☆ in the address bar (choose a category) or **⌘D**; manage with **⌥⌘B** |
| History | **⌘Y** (searchable, removable) |
| Downloads | ⬇︎ button in the toolbar; download history **⌥⌘L**; choose where files are saved (see below) |
| Find on page | **⌘F**, then **⌘G** / **⇧⌘G** |
| Zoom (remembered per site) | **⌘+**, **⌘−**, **⌘0** |
| Save page as PDF (one long page, nothing cut off) | **⇧⌘S** or **File → Save Page as PDF…** |
| Save page as a web archive (opens again offline) | **File → Save Page as Web Archive…** |
| Print | **⌘P** |
| Developer tools (Inspect Element) | Turn on in **Settings → General** |
| Private window (no history saved) | **⇧⌘N** |
| Right-click an image/link | Download image, download file, open in new tab |

---

## 6. Workspaces: one space per project

**Why:** tabs, references, notes, and PDF folders for your dissertation don't get mixed up with teaching materials or personal browsing. Switching projects takes one click, without closing dozens of tabs.

- **Switch workspace:** the button at the top left, or **⌃1** … **⌃9**.
- **Create one:** **⌃⌘N** or workspace button → **New Workspace…**. Choose a name, color, and icon.
- **Edit/delete:** workspace button → **Edit This Workspace…**
- **Move a tab:** right-click the tab → **Move to Workspace**, or the **Workspace** menu.
- A workspace you leave **remembers its tabs**, but they go to sleep so they don't use RAM.
- Site logins (cookies) are shared across workspaces, so you only sign in once.

---

## 7. One-click citations

**Why:** no more typing bibliographies by hand. Data comes from the DOI, so it's complete and accurate.

1. Open a journal article page (IEEE Xplore, ScienceDirect, SpringerLink, MDPI, Scopus, Wiley, Taylor & Francis, and others).
2. A **❝** button appears in the address bar. Click it, or press **⇧⌘C**.
3. Choose a style: **APA 7**, **IEEE**, **Harvard**, **Chicago** (author-date), **Vancouver**, **MLA 9**, **BibTeX**, or **RIS**.
4. Click **Copy** and paste into Word or Google Docs. **Italics** (journal name, volume) carry over.
5. Click **Add to References** to keep it in the workspace's reference list.

**Notes:**
- Pages without a DOI can still be cited from their page data, or as a web page.
- Sites that load content late (such as Scopus) are re-read automatically after a few seconds.
- Change the default style in **Settings → Research → Citation style**.

---

## 8. Reference lists

Open with **⇧⌘R** (**Research → Workspace References…**).

- **Search** by title, author, journal, or DOI.
- **Copy Bibliography:** all references at once. APA is sorted alphabetically, IEEE is numbered.
- **Export BibTeX/RIS:** for Zotero, Mendeley, EndNote, or LaTeX/Overleaf.
- Each row has buttons:
  - 📄 **Copy citation**
  - ↗ **Open article**
  - 📕 **Open PDF** (if saved)
  - 🔓 **Open free version** (if available)
  - ⚠️ **Warning** if the article was retracted/corrected
- Right-click a row to copy in another style, show the PDF in Finder, or remove it.
- Pick another workspace in the toolbar to see its references.

---

## 9. PDF library

**Why:** no more randomly named PDFs scattered across your Downloads folder.

1. Choose a library folder once: **Settings → Research → PDF library**, or the **Research** menu.
2. On an article page, click **❝** → **Save PDF to Project**. You can also do this while a PDF is open in a tab.
3. The PDF downloads **through that tab**, so your institutional login still applies. It's saved as `Library Folder/Workspace Name/Author Year - Title.pdf`.
4. The PDF is linked to its reference automatically. If you open a PDF directly, PY-Surf looks for the DOI inside it.

Open a workspace's PDF folder from the References window (**PDF Folder** button) or the **Research** menu.

> PDFs are ordinary files in your folder, so you can open them in Preview, annotate them, or sync them with iCloud Drive/Google Drive.

---

## 10. Article badges: free, paywalled, retracted

On article pages with a DOI, PY-Surf shows badges in the address bar:

| Badge | Meaning | What you can do |
|---|---|---|
| 🟢 **Free PDF** / **Free Version** | A legal *Open Access* version exists (university repository, arXiv, PubMed Central, publisher site) | Click to open it in a new tab. Hover to see the source and version type (published version, accepted manuscript, preprint). |
| ⚫ **Paywalled** | A closed article that needs a subscription or institutional login, with no free version found | Click → **Open via Library** (if a proxy is set) or **Search Google Scholar** (authors sometimes share a copy) |
| 🔴 **Retracted** / **Concern** | The article was **retracted** or received an *expression of concern* | Click for details and a link to the official notice. **Reconsider before citing it.** |
| 🟠 **Corrected** | The article has an erratum/correction | Click to see the correction; make sure the data you cite is the corrected version |
| *(no badge)* | Not an article with a DOI, checks are turned off, or you're offline | — |

**Why does it matter?** Citing a retracted article can draw serious criticism from examiners or reviewers. The References window also checks **your whole reference list** automatically.

Data sources: **OpenAlex** (free versions, retraction status) and **Crossref** (including the **Retraction Watch** database). Results are cached for 7 days. You can turn the checks off in **Settings → Research**.

> The gray badge still appears even if you can read the full text through your campus login. It means the article is paywalled, not that you lack access.

---

## 11. Access through your university library

Many universities offer **EZproxy**: you can open paywalled articles for free with your university account, from anywhere.

**Set it up (once):**
1. Ask your university library for the proxy address, or look on the library website. It usually looks like
   `https://ezproxy.youruniversity.edu/login?url=`
2. Go to **Settings (⌘,) → Research → University library proxy**, paste the address, and click **Save**. The status shows **Active ✓**.
   - If you type just the server name (`ezproxy.youruniversity.edu`), PY-Surf adds `/login?url=` for you.
   - For other proxy formats, write `{url}` where the article address should go.

**Use it:**
- Click the **Paywalled** badge → **Open via Library**, or
- **Research → Open via University Library** (**⌥⌘P**) from any page.

Your university login page appears. After you sign in, the article opens with institutional access.

---

## 12. Highlights, notes, and copy with citation

### Highlights

1. Select text on the page.
2. Right-click → **Highlight** → choose **Yellow, Green, Blue, or Pink**. Or press **⇧⌘H** for yellow.
3. Highlights are saved and **come back** every time you open the page.

Tip: use colors as a code, e.g. yellow for findings, green for methods, blue for definitions, and pink for points to critique.

### Notes panel

Open with **⌥⌘N** or the 📝 toolbar button. The panel on the right contains:
- **Free-form notes** for this page (saved automatically).
- **A list of highlights**: click one to jump to it; right-click to copy, copy with citation, or remove it.

### Export notes to Markdown

**Research → Export Workspace Notes (Markdown)…** creates one `.md` file containing, for each page: title, link, **APA citation**, every highlight as a quote, and your notes. Open it in **Obsidian**, **Typora**, **VS Code**, or paste it into **Word**.

### Copy with Citation

**Why:** quote a sentence from an article in your manuscript without typing the citation.

1. Select text on the page.
2. Right-click → **Copy with Citation (APA)**, then choose:
   - **Quote + In-text Citation** → `“…text…” (Smith et al., 2023)`
   - **Quote + Reference Entry** → the above plus the full APA reference entry
3. Paste into your manuscript.

Shortcut: **⌥⇧⌘C**. Also available by right-clicking a highlight in the Notes panel.

> Page numbers aren't added automatically yet. Add them yourself if needed, e.g. `(Smith et al., 2023, p. 5)`.

---

## 13. Search Workspace

Press **⇧⌘F** (or the 🔍 toolbar button). One search box for:
open **tabs**, **references**, **note text**, **highlighted text**, **bookmarks**, and **history**.

- Choose the scope: **this workspace** or **All Workspaces**.
- Pick a result with ↑/↓ and press **Return**:
  - a tab is selected;
  - a reference opens its saved PDF or DOI;
  - a highlight opens its page and **jumps to the highlighted text**.

Example: you remember highlighting a sentence about "PERCLOS" but forgot which article. Type `perclos` and it shows up.

---

## 14. Themes and appearance

**Settings → Appearance** or **View → Theme**:
- **Mode:** Match System, Light, or Dark.
- **Background:** Plain, Ocean, Sunset, Forest, Night, or **your own image** (any photo; wide images like 2560×1440 look best).

The background shows behind the tab bar and on the New Tab page. Change the language in **Settings → General** or **PY-Surf → Bahasa / Language**.

---

## 15. Saving RAM

PY-Surf is designed to stay light even with dozens of tabs open:

- **RAM indicator in the toolbar:** the **"RAM 1.2 GB"** label shows PY-Surf's total RAM: the app plus all tab processes. A green dot means under 1.5 GB, orange 1.5–3 GB, red above 3 GB. Click it to see RAM per tab (largest first), put one tab to sleep (🌙), or **Sleep background tabs** at once. The figure can be higher than the "PY-Surf" row in Activity Monitor, because tab processes are listed separately there ("PY-Surf Web Content"). Details: app, tabs/pages, GPU, utility & network, and CPU. **Note:** macOS doesn't let PY-Surf measure its own tab processes (Apple sandbox rules), so tab, GPU, and network figures are sent by **[PY-Sys](https://github.com/periyad1/PY-Sys) 1.7.7+** when it's running. Without PY-Sys only the app's RAM is measured, marked with **+** (the real figure is higher). You can hide the indicator in **Settings → Privacy & RAM**.

- **Sleeping tabs:** tabs you haven't opened for 30 minutes (adjustable in **Settings → Privacy & RAM**) are cleared from memory and reload when you click them. Back/forward history is kept.
- **Workspaces you leave:** all their tabs go to sleep.
- **When your Mac runs low on memory:** all background tabs go to sleep right away.
- **Put all background tabs to sleep now:** **⌥⌘S**.
- **At launch:** only the active tab loads; the others load when you open them.
- **Works with [PY-Sys](https://github.com/periyad1/PY-Sys):** the **Free up RAM** button in PY-Sys also puts PY-Surf's background tabs to sleep.

---

## 16. Privacy: what leaves your Mac

| Data | Stored | Sent to |
|---|---|---|
| History, bookmarks, tabs, workspaces | Your Mac | Nowhere |
| References, notes, highlights | Your Mac | Nowhere |
| PDFs | Your chosen folder | Nowhere |
| DOI (when creating a citation) | — | doi.org / Crossref |
| DOI (free-version & retraction check) | 7-day cache on your Mac | OpenAlex and Crossref. **Can be turned off** |
| Keywords typed in the address bar (search suggestions) | — | Your chosen search engine. **Can be turned off**; never in private windows, for addresses, or for DOIs |
| Saved passwords | Your Mac Keychain (encrypted) | Nowhere |
| Citation Trail, journal quality | — | OpenAlex (DOI / journal ID only) |
| SJR quartile data & discontinued list | Your Mac (files you import) | Nowhere |
| New paper alerts | Your Mac | OpenAlex (keywords / author names only) |
| Automatic backup | A folder you choose (e.g. iCloud Drive) | Only to that folder's service |
| History, searches, and bookmarks taken from Chrome | Your Mac (read from the Chrome profile) | Nowhere |
| Page text you send with **Send to AI** | — | The AI you chose in the AI panel, only when you press Send |
| Update check | — | GitHub (latest version number only) |

- **Tracker & ad blocking** is on by default.
- **Private windows (⇧⌘N):** don't save history, cookies, highlights, or notes, and send no DOIs anywhere. Everything is erased when the window closes.
- PY-Surf has no accounts, no servers, and collects no usage statistics.

---

## 17. Moving from other apps, backup, and restore

Everything is in **Settings (⌘,) → Data**.

### Import bookmarks

First export your old browser's bookmarks to an HTML file:
- **Safari:** **File → Export → Bookmarks…**
- **Chrome / Edge / Brave:** open the Bookmark Manager (**⌥⌘B**) → **⋮** menu → **Export bookmarks**
- **Firefox:** **⇧⌘O** (Library) → **Import and Backup** → **Export Bookmarks to HTML…**

Then in PY-Surf: **Import HTML File…** → choose the file. Existing bookmarks aren't duplicated, and **your old browser's bookmark folders become categories** (built-in folders like *Bookmarks Bar* or *Favorites* are ignored).

### Import references from Zotero, Mendeley, and others

First export to **BibTeX (.bib)** or **RIS (.ris)**:
- **Zotero:** right-click a collection → **Export Collection…** → **BibTeX** or **RIS**
- **Mendeley Reference Manager:** select references (⌘A for all) → the **Export** button in the right-hand panel → **BibTeX** or **RIS**. Use the Mendeley desktop app to export your whole library at once; the web version only exports selected references or collections. PDFs aren't exported; save them again with **Save PDF to Project**.
- **EndNote:** **File → Export** → output style **RefMan (RIS)**
- **Scopus / Web of Science:** select articles → **Export** → RIS or BibTeX
- **Google Scholar:** click **❞ Cite** under a result → **BibTeX** or **RefMan**, then save the page as a file

Then in PY-Surf: **Import BibTeX/RIS…** References go into the **active workspace**.

**Back to Mendeley (or Zotero/EndNote):** References window (⇧⌘R) → export **BibTeX** or **RIS** → in Mendeley click **+Add references → Import**. There's no automatic sync yet, and the Mendeley Cite add-in for Word only reads your Mendeley library; if you write with Mendeley Cite, export your references from PY-Surf to Mendeley first.

 You can choose several files at once. References with the same DOI are updated, not duplicated.

### Back up and restore

- **Back Up…** saves all workspaces, tabs, references, notes, highlights, bookmarks, history, and main settings into one `.pysurf-backup` file. Keep it on a flash drive or in the cloud.
- **Restore…** picks a backup file. PY-Surf quits; **open it again**, and the restored data is in use. *Your current data is replaced.*
- **Automatic backup:** **Choose Folder…** (e.g. in iCloud Drive or Google Drive), and PY-Surf backs up by itself once a day, keeping the 7 latest backups. To move to another Mac, install PY-Surf there and **Restore…** from the newest backup in that folder. Passwords aren't included (they stay in the Keychain; move them with CSV Export/Import).

### Send feedback

**Help → Send Feedback or Report a Problem…** opens a GitHub form already filled with your PY-Surf and macOS versions. Describe the problem or idea, then submit (needs a free GitHub account). Nothing is sent automatically.
- **PDFs aren't included.** Just copy your PDF library folder.

**Moving to a new Mac:** back up on the old Mac → install PY-Surf on the new Mac → restore → copy the PDF folder → choose that folder again in **Settings → Research**.

> PY-Surf's data location (for advanced users):
> `~/Library/Containers/id.pysurf.app/Data/Library/Application Support/PY-Surf/`

---

## 18. Example workflow: writing a literature review

An example for a doctoral student writing Chapter 2 of a dissertation:

1. **Set up a workspace.** **⌃⌘N** → **Dissertation** template. Choose **Google Scholar** as the search engine in Settings.
2. **Search the literature.** Type keywords in the address bar, e.g. `driver drowsiness detection EEG`. Open promising articles in new tabs (right-click a link → **Open in New Tab**).
3. **Filter.** Watch the badges:
   - 🔴 **Retracted**: skip it.
   - 🟢 **Free PDF**: click to read.
   - ⚫ **Paywalled**: **Open via Library**.
4. **Save.** On relevant articles: ❝ → **Add to References** → **Save PDF to Project**.
5. **Read and mark.** Highlight findings in yellow and methods in green. Write a short summary in the Notes panel (⌥⌘N).
6. **Write.** Need a quote while writing in Word? Select the sentence → **Copy with Citation** → paste.
7. **Find it again.** Forgot where a sentence came from? **⇧⌘F** → type a keyword.
8. **Summarize.** **Research → Export Workspace Notes (Markdown)** for all highlights and notes in one document.
9. **Bibliography.** **⇧⌘R** → **Copy Bibliography** (APA 7) → paste at the end of the chapter. Or export **BibTeX** for LaTeX/Overleaf.
10. **Final check.** In the References window, make sure there are no red ⚠️ marks.

---

## 19. Keyboard shortcuts

### General

| Shortcut | Action |
|---|---|
| ⌘, | Settings |
| ⌘? | This guide |
| ⌘N | Main window |
| ⇧⌘N | Private window |
| ⇧⌘S | Save page as PDF |
| ⌥⌘A | Fill in saved password |
| ⌥⌘I | Show/hide the AI panel |
| ⇧⌘J | Citation Trail |
| ⇧⌘D | Split View |
| ⇧⌘E | Annotate PDF |
| ⇧⌘K | New paper alerts |
| ⇧⌥⌘I | Send to AI: summarize this article |
| ⌘P | Print |

### Tabs and navigation

| Shortcut | Action |
|---|---|
| ⌘T | New tab |
| ⌘W | Close tab |
| ⇧⌘T | Reopen closed tab |
| ⌃Tab / ⌃⇧Tab | Next / previous tab |
| ⌘1 … ⌘8 / ⌘9 | Tab 1 … 8 / last tab |
| ⇧⌘A | Search tabs |
| ⌥⌘R | Reader |
| ⌘L | Go to the address bar |
| ⌘[ / ⌘] | Back / forward |
| ⌘R | Reload |
| ⌃⌘C | Copy page address |
| ⌃⌘V | Paste and go |
| ⌘F, ⌘G, ⇧⌘G | Find on page, next, previous |
| ⌘+ / ⌘− / ⌘0 | Zoom in / zoom out / actual size |
| ⌥⌘S | Put all background tabs to sleep |

### Workspaces

| Shortcut | Action |
|---|---|
| ⌃1 … ⌃9 | Switch to workspace 1–9 |
| ⌃⌘N | New workspace |
| ⇧⌘F | Search Workspace |

### Research

| Shortcut | Action |
|---|---|
| ⇧⌘C | Cite this page |
| ⇧⌘R | References window |
| ⇧⌘H | Highlight selected text (yellow) |
| ⌥⌘N | Notes panel |
| ⌥⇧⌘C | Copy selected text with citation |
| ⌥⌘P | Open via university library |

### History and bookmarks

| Shortcut | Action |
|---|---|
| ⌘D | Add/remove bookmark (to the last category) |
| ⌥⌘B | Manage bookmarks & categories |
| ⌘Y | History |
| ⌥⌘L | Download history |

---

## 20. FAQ and troubleshooting

**PY-Surf won't open / "could not be verified".**
See [section 3.2](#32-opening-it-the-first-time-important). If **Open Anyway** doesn't appear, try opening the app once more and go straight to Privacy & Security, or use the Terminal command in section 3.2.

**The ❝ button doesn't appear on an article page.**
Wait a few seconds for the page to finish loading (sites like Scopus load content late). If it still doesn't appear, the page may not contain a DOI. Press **⇧⌘C** to cite it as a web page, or find the DOI and paste it into the address bar.

**The green/gray/red badges don't appear.**
Make sure **Settings → Research → Check articles for free versions & retractions** is on, you're not in a private window, your Mac is online, and the page is an article with a DOI.

**"Save PDF to Project" fails.**
Make sure a library folder is chosen and that you have access to the PDF (signed in through your university, or the article is Open Access). Some sites show an HTML page instead of a PDF; open the PDF in a tab first, then save it from there.

**A site doesn't work properly.**
Try temporarily turning off **Block Trackers & Ads** (Settings → Privacy & RAM), then reload. PY-Surf uses the same engine as Safari; if the site also misbehaves in Safari, the problem is with the site. Please report it (see section 21).

**A site logged me out after a tab slept.**
That shouldn't happen, because cookies are kept. If it happens often on a particular site, lengthen the sleep time in Settings → Privacy & RAM and report the site.

**Highlights don't come back when I reopen a page.**
The page content may have changed (e.g. the site shows a different version). Your highlights are still saved in the Notes panel and can be copied from there.

**How do I remove PY-Surf completely?**
Back up if needed → drag `PY-Surf.app` to the Trash → delete the data folder at
`~/Library/Containers/id.pysurf.app` (Finder → **Go → Go to Folder…** → paste the path). Your PDF folder is untouched.

**Is PY-Surf available for Windows or iPhone?**
Not yet. PY-Surf is currently macOS only.

---

## 21. Reporting problems and suggesting features

Your feedback helps a lot, especially reports of **journal sites that aren't detected correctly**.

- **Help → Report a Problem / Suggestion…** opens GitHub Issues: **https://github.com/periyad1/PY-Surf/issues**
- Include: your PY-Surf version (**Settings → General**), macOS version, the address of the problem page, what you expected, and what happened. A screenshot helps a lot (⇧⌘4).

### Supporting development

PY-Surf is free and ad-free. If it helps you, you can contribute via **QRIS** (Indonesian bank and e-wallet apps): open **PY-Surf → About PY-Surf** (or **Help → Support PY-Surf Development…**) and scan the QR code. Any amount.

<p align="center"><img src="assets/donasi-qr.png" width="200" alt="PY-Surf contribution QRIS"></p>

Thank you for using PY-Surf. Happy researching! 🎓
