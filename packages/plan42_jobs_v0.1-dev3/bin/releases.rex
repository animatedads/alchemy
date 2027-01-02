/* releases.rex -- put a folder of packages in order, and say why.
 *
 *   rexx releases.rex plan FOLDER [receipts=FOLDER] [repo=FOLDER]
 *        looks, decides and shows; moves nothing
 *   rexx releases.rex do FOLDER ...        does what was decided
 *   rexx releases.rex why FOLDER PROJECT [VERSION] ...
 *   rexx releases.rex true FOLDER CHECKSUM ...     this one is the true one of its version
 *   rexx releases.rex released FOLDER CHECKSUM ... this one was released
 *
 * Put a folder with blanks between double quotes.  A checksum may be its first 12 letters or more.
 * Return code: 0 nothing is left for you; 1 something is; 2 a wrong call; 3 a project failed and was put back.
 *
 * Architecture: Tom Dyer.  Brief: 6.3 Astra.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
exit .ReleaseJob~new("releases.rex")~run(.SysCArgs)

::requires "ReleaseJob.cls"
