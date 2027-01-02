# Modern additions to ooDialog: the list

Architecture: Tom Dyer. Written by: Claude (Opus 5.6), 1 January 2027. A proposal: the order is Tom's to change.

ooDialog was designed against the common controls of Windows 98. Upstream has 19 control classes: button, combo box, date-time picker, edit, group box, list box, month calendar, progress bar, scroll bar, static, slider, tab, up-down, list view, re-bar, status bar, tree view, tool bar, tool tip. "Have" below is what the estate has today.

| # | Addition | Have | Next |
|---|---|---|---|
| | **Layout** | | |
| 1 | Split panes | `OodSplitter` (Designer) | used as it is |
| 2 | Dockable panels | `OodDock`, since 0.1-dev1 | tried on Windows and Java |
| 3 | Tabs that close and change order | `OodTabs`, 0.1-dev5 | the dock's header drawn by it |
| 4 | Sections that fold, a navigation bar at the side | `OodSections`, 0.1-dev6 | the bar at the side |
| 5 | A docked panel as a window of its own | no | needs a child dialog moved to another parent: try on each renderer first |
| | **Entry** | | |
| 6 | Number box; a date field that can be empty | `OodEntry`, 0.1-dev2; readings such as >200 and N/A, 0.1-dev4 | other languages |
| 7 | Search box with suggestions; tags | upstream has the cue text in an edit; a message beside a wrong field came with 6 | |
| 8 | On/off switch, split button, colour picker | a colour editor in `OodPropertyGrid` | |
| 16 | A box to sign in, with a finger or the mouse | `OodSign`, 0.1-dev3 | tried with a finger on a phone |
| | **Showing** | | |
| 9 | Data grid: edit in place, sort, filter, group, columns that stay | `OodPropertyGrid` (names and values only); list view | the largest of these: a design first |
| 10 | Notices that fade, a message bar, a busy ring, badges, a trail of places | progress bar with marquee, balloon tool tip | |
| 11 | Cards; simple charts | `OodFlowChart` (graphs, not figures) | |
| 12 | Command palette (Control and K) | no | |
| | **Underneath** | | |
| 13 | Themes, a dark one among them | no | colours are written in each control now: one table of colours first |
| 14 | High-resolution screens | sizes in pixels | |
| 15 | Names for screen readers on self-drawn controls | the button's text | |

## With the other work

- **ooDialog Fluent** (lane `oodialog_fluent_controls`, ChatGPT): Windows' own modern controls, Windows only, a catalogue of 83. This package is the part that runs everywhere. Where both have a control, a Windows program could take the native one behind the same name; that is for both lanes to agree.
- **ooDialog Designer**: each addition should come to its palette once its interface is settled.
- **notNotes**: the first user that would gain. Its desktop view has three fixed panes, and its dates are typed. Its next application, the testing of a site by an engineer, would use numbers with units, a signature and readings that are not plain numbers.
