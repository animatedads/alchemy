# An article of the sphere, as text

`desk.sh sphere` makes an article from each `.txt` here. One that has the id of an old article takes its place.
All other articles stay as they are, with new sums.

    id: ad.time
    title: A wrong clock: w32tm
    section: use
    summary: One or two sentences: what it is, and for whom.
    authority: architecture Tom Dyer; code and text NAME OF THE MODEL; built and tested offline, DATE
    rules:
    - one rule or limit in each line
    commands:
    - HQPC: w32tm /resync
    files:
    - src/AdDiag.cls: what it is there for
    - tests/test_time.rex: 20 checks

`section` is start, use or evidence. Each file must stand in the release. Nothing goes over two lines.
