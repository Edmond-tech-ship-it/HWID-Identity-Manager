# HWID Research & Identity Manager

A local WPF inventory and recovery tool for x64 Windows 10 and 11. The release was cross-compiled on Linux. Physical Windows validation is outstanding. See Validation.txt for the recorded build and portable test results.

## Installation and first run

1. Extract the entire Windows release ZIP into its own folder on a local disk. Keep the executable, DLLs and subfolders together. The .NET runtime is included. This build is unsigned.
2. Launch HwidManager.exe as a standard user. Select **Scan hardware**. The first run starts with an empty inventory. Later launches display the last saved snapshot and its timestamp.
3. Review **Diagnostics** for provider errors. Check **Hardware Scanner** for the fields, sources and UTC collection times. Search filters all fields. Select a row to read long values in the lower pane.
4. Use **Settings** to choose a theme or create an integrity-checked database copy at a new path. Keep copies private. All data is local and unencrypted.

Close the application before moving or replacing the installation. To uninstall, delete the extracted folder. The separate per-user folder at %LOCALAPPDATA%\HwidManager contains the database and event log. Retain it if recovery or history may be needed. Uninstalling leaves applied system changes in place.

## Configuration and recovery

- **Identity Manager → Configurable only** shows eligible local computer names and mounted fixed NTFS volume labels. Windows may deny writes even when a target is eligible. Empty label text clears a label. The volume serial is separate and read-only.
- For a computer rename, close the application and start HwidManager.exe with **Run as administrator** under the same account. Different credentials use a different local database. Use an unmanaged test computer. Renaming can disrupt network references. Domain-joined PCs are excluded. After a successful rename, manually restart and scan again. The app never triggers a restart.
- Choose **Change value**, review the actual current and proposed values, then confirm. The application rejects stale or pending changes. Check the execution result separately from verification. Refresh the snapshot with a scan after a write.
- Choose **New profile** on an eligible row to save one desired value. In **Configuration Profiles**, edit or apply it, import/export JSON, or view revisions. Pin one revision and select another to compare. Deletion retains the audit trail. Import never applies a change. A volume profile targets its exact local volume GUID path.
- In **Backup & Restore**, select the change and choose **Restore** to request its Previous value. Review the current value carefully before confirming. A restore has its own backup. Finish a pending computer rename with a restart before requesting the reverse rename. That second rename also needs a restart.
- **Operation History → Verify** checks the selected operation against today's live readings. A later change may cause an older operation to fail that comparison. Earlier readings remain in **Verification reports**. Export reports includes the associated operations and errors.
- Each operation has one target. For several changes, restore each separately, newest first. Review each result, especially after interruptions or partial verification. A database copy only captures application data. To recover the database itself, close the app, preserve the current data directory, and place a trusted copy from the same user and PC into a clean HwidManager data directory as inventory.db. Launch to check its integrity. This does not roll back Windows settings.

## Source build

Open HWID.slnx in Visual Studio with .NET 10 and WPF support. Use Desktop as the startup project. Alternatively run Build.ps1 from PowerShell with the .NET 10 SDK and NuGet access. The script creates a timestamped artifacts directory and ZIP. Equivalent commands from the source root follow.

```powershell
dotnet restore HWID.slnx
dotnet build HWID.slnx -c Release --no-restore
dotnet run --project Tests -c Release --no-build
dotnet publish Desktop -c Release -r win-x64 --self-contained true -o artifacts/win-x64
```

Tests is an executable assertion suite. A failing assertion returns a nonzero process exit. The desktop build can be cross-compiled. Running the desktop app requires Windows.

## Windows acceptance checks still required

Run the following inside the extracted release on both target Windows versions.

```powershell
.\WindowsSmoke.ps1
```

The test opens the window, scans into an in-memory database, checks CPU, BIOS, storage, network and Windows coverage, compares live values, opens each page and exits. It writes diagnostics to the normal local event log. Review all provider errors even on exit code 0. No system configuration is written by this test.

For physical acceptance, use a spare unmanaged test machine and a noncritical fixed NTFS data volume. Record the original name and label independently with hostname.exe and Get-Volume. Test cancelling a scan and declining a restore. Apply a distinct label, confirm with Get-Volume, restart the application and restore it from history. Verify the original label independently. Test profile export, deletion, import and comparison. Check that a standard user cannot rename the PC. As administrator request a unique valid name, verify the pending state, restart and compare hostname.exe with the scan. Restore the original name and repeat the restart and comparison. Check database copies, light/dark mode, both privilege levels and clean exit. Retain verification exports securely.
