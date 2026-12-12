# Windows first-run acceptance — dev4

## Prepare

Extract the supplied Windows ooRexx portable release. Set `NOTNOTES_DATA_ROOT` to a persistent writable path (for example `C:\NotNotesData`). Use the *root of the extracted runtime* as `OoRexxRoot`, containing `include`, `lib` and `bin`.

PowerShell from the package root:

```powershell
$env:NOTNOTES_DATA_ROOT = 'C:\NotNotesData'
New-Item -ItemType Directory -Force $env:NOTNOTES_DATA_ROOT | Out-Null
.\scripts\build-windows.ps1 -OoRexxRoot 'C:\oorexx-5.3.0-13196.windows.x86_64-portable-release'
.\scripts\stage-app.ps1 -OoRexxRoot 'C:\oorexx-5.3.0-13196.windows.x86_64-portable-release'
.\stage\bin\wire-ui.exe
```

## Test sequence

1. Launch; verify no ooDialog dependency.
2. Enter `help` and click **Ask NotNotes**. The result must be from the resident Helpdesk service, not synthetic qualification data.
3. Enter `get me a report on my TPS reports`; inspect the intention result.
4. Press F5; verify the same ooRexx session survives renderer replacement. Windows text entry is a new native control.
5. Enter `END SESSION`; inspect TPS report/review response and durable files.
6. Restart; check persisted business records through an available NotNotes query.

## Current limits

The document list is deliberately empty rather than displaying fake MailReader records. A genuine NotNotes list projection is not yet connected. No Win64 execution has been performed by the author. The package contains source-level tests only. F5/WM_QUIT lifecycle and dependencies require real Windows acceptance.
