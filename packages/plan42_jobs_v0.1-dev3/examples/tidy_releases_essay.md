# Sort out the releases folder

The folder holds about fifty versions of some packages, and some files twice. The developer wants the newest version that works and the last release easy to find, and the rest out of the way but not lost.

- Make me a job tidy releases in the package estate care.

Customers' files are in there too. They are not ours to move.

- Leave alone the folders that start with customer.
- A package is ours when it has an integration.json with a name and a version.
- Leave alone what is not ours.

A number in a name is no proof of anything, so I said what counts.

- A version is development when it has dev, alpha, beta, rc or candidate in it.
- A version is released when git has a tag for it, or when I said so.
- A version works when the autobuilder passed it, or when its test report says PASS.
- For each project, put the newest version that works in current development.
- For each project, put the newest version that is released in last release.
- For each project, put older versions in older.

Where there is a doubt, he decides.

- When two packages have the same version and differ, ask me.
- When a newer version has no evidence, leave it alone.
- Write an index with the project, the version, the day it was built, the size, the checksum and the place.
- I cannot say: run it every Friday by itself.
