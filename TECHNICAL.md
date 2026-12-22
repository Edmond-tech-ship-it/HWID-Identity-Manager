# Implementation notes

## Components

| Location | Responsibility |
| --- | --- |
| HWID.slnx, Directory.Build.props | Visual Studio solution, shared .NET settings |
| Core/Model.cs | Value objects, profile parsing, target allowlist and validation |
| Core/Engine.cs | Backup and write orchestration, separate live verifier |
| Core/Store.cs, Core/Schema.sql | Parameterized SQLite commands, embedded schema, transaction boundaries, online copy |
| Desktop/App.xaml and App.xaml.cs | Resources, constructor injection, logging, smoke mode and shutdown |
| Desktop/MainWindow.xaml, Shell.cs, Commands.cs | WPF view, MVVM state, command dispatch |
| Desktop/Scanner.cs | Local WMI/CIM queries, registry, NetworkInterface and Win32 inventory |
| Desktop/WindowsSystem.cs | Active/configured name reads, volume resolution, constrained setters |
| Tests/Program.cs | Portable integration tests with a deterministic OS adapter and real SQLite |
| Build.ps1, WindowsSmoke.ps1 | Source build and Windows-only nonmutating hardware check |

## Data interpretation

The scanner queries CIM classes through System.Management in root/cimv2 and root/Microsoft/Windows/Storage. BaseBoard and ComputerSystemProduct supply board fields and UUID. BIOS, Processor, DiskDrive, MSFT_Disk, SCSIController, IDEController, Volume, OperatingSystem and PnPEntity supply the remaining WMI rows. PnP instance prefixes distinguish USB and PCI. NetworkInterface supplies the effective MAC and adapter data. Registry reads cover MachineGuid and configured computer name. No remote queries or telemetry are implemented.

Fields are individual observations, including descriptive properties. Dashboard counts exclude missing values and can include related values from different providers. Hardware and software are provider-based classifications. Firmware defaults, virtual devices and driver overrides can affect values. The effective MAC is treated as software-visible network state. The scanner cannot authenticate a physical device. A target key generally combines source, provider instance path and property. Provider key changes can create a new baseline, and reuse can associate a previous baseline with a replacement device. Original means first available observation in this database. An empty NTFS label is meaningful.

A provider failure produces a diagnostic entry. WMI timeouts apply to enumeration and may not bound a blocked driver call. Cancellation is cooperative between providers and rows. Completed scans replace the current display. The scan timestamp distinguishes a saved snapshot from the current state checked by the write engine.

## Change boundaries

Only ComputerName and conventional volume GUID paths enter the write engine. The UI previews the live state, requests confirmation and passes the expected value to the engine. Profiles are single-target instructions. The engine rejects unsupported targets, malformed values, unchanged requests, stale readings, conflicting readings and previous values outside its reversible subset. It commits BackupRecords and OperationHistory together, reads them back and checks the target and values before invoking the adapter. The adapter checks state again just before writing. There is no global OS lock against a competing management tool.

- Computer names use GetComputerNameExW and SetComputerNameExW with ComputerNamePhysicalDnsHostname. The second observation comes from the ComputerName registry configuration. ASCII hostnames are restricted to 1–15 characters. Domain membership blocks writes. Group policy, name conflicts and other Windows restrictions may still prevent a change. The app runs with the caller's token and never elevates silently.
- Volume labels use SetVolumeLabelW on the actual volume GUID path after matching a ready, fixed NTFS drive. Verification uses GetVolumeInformationW by volume path and DriveInfo.VolumeLabel by drive letter with a mapping recheck. Both ultimately depend on the Windows storage stack. Labels are limited to 32 characters and a conservative character set. Volumes without drive letters are inventory-only.
- No physical serial, UUID, MAC, MachineGuid, volume serial, adapter GUID or device instance setter is provided. No firmware, driver, direct registry write or low-level disk manipulation is involved.

## Recovery semantics

A write and SQLite commit cannot form one atomic transaction. A crash after preparation can leave a Prepared row. Scan again or use Verify before deciding on recovery. Execution indicates the setter outcome. The latest result answers whether the readings now match the requested value. A successful readback does not establish which process caused the state.

| Result | Meaning |
| --- | --- |
| VERIFIED | Both readings match |
| PARTIALLY VERIFIED | One reading matches and there is no recognized pending rename |
| REBOOT REQUIRED | Configured computer name matches while the active name differs |
| FAILED | Neither reading matches, or a failed write was followed by an unreadable target |
| NOT SUPPORTED | The verifier encountered an unsupported target |
| PENDING VERIFICATION | No completed verification or a temporarily unreadable target |

New scans recheck the newest pending or reboot-required operation per target. Restore creates a separate operation with the previous value as its desired state. No automatic retry occurs. Each independent recovery point is handled separately. There is no multi-target atomic rollback.

## Storage

SQLite schema version 1 uses foreign keys and FULL synchronous commits. Initialization checks integrity and references and refuses unknown newer versions. HardwareInventory retains five JSON scans. IdentityRecords tracks baseline values. ConfigurationProfiles keeps revisions and deletes as events. BackupRecords, OperationHistory and VerificationResults retain recovery values and verification attempts. ApplicationSettings stores theme and timestamps. Logs append JSON lines under the user's local application data. Copies use the SQLite backup interface followed by integrity checks. History, logs and first observations have no automatic expiry. The database and exports are sensitive and are neither encrypted nor authenticated by the application.

## Validation boundary

Validation.txt records the Linux build, assertion output and published PE inspection. The tests inject success, rejection, missing data, partial state, reboot and storage failure. They do not execute Win32 calls. The Windows smoke script, UI rendering, permissions, actual device inventory, write outcomes, reboot and physical restoration must still be tested on Windows. The desktop release is an unsigned candidate.
