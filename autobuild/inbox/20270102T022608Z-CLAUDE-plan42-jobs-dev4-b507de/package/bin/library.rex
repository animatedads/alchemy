/* library.rex -- a new version of a shared library, brought to every project that uses it.
 *
 *   rexx library.rex plan FOLDER library=NAME new=FOLDER [known=FOLDER] [repo=FOLDER]
 *        looks, decides and shows; changes nothing
 *   rexx library.rex do FOLDER ...                 does it, one project after the other
 *   rexx library.rex why FOLDER PROJECT ...
 *   rexx library.rex replace FOLDER CHECKSUM ...   this changed copy may be replaced
 *
 * FOLDER: the projects.  new=: the new library.  known=: a folder with its older versions,
 * so that an unchanged copy is known.  repo=: what ${REPO_ROOT} in an integration.json is.
 * Return code: 0 nothing is left for you; 1 something is; 2 a wrong call; 3 a project failed and was left as it was.
 *
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 2 Jan 2027.
 */
exit .LibraryJob~new("library.rex")~run(.SysCArgs)

::requires "LibraryJob.cls"
