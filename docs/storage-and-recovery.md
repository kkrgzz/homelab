[Homelab](../README.md) / Storage and recovery

# What happens when the USB disk is missing?

**Goal** · A missing media disk can interrupt playback. It should leave the study app, its database and uploaded files available on the NVMe.

**Status** · The disk is disconnected. The layout below is a plan. The USB mount checks, backup schedule and application restore tests have yet to run. The [directory guide](docker-directory-layout.md#planned-directories) shows where files will go.

## Where data will live

| Data | Main copy | Recovery plan |
| --- | --- | --- |
| Study app | Database, settings and persistent uploads on NVMe | Restore a consistent database export, uploads and private settings together. |
| Dockge | Configuration and account data on NVMe | Keep the deployed Compose file and stopped panel’s data together. Back up managed projects separately. |
| Jellyfin | Database, configuration and cache on NVMe | Preserve settings and database backups. Rebuild caches. |
| Media | Selected folders on the USB disk | Keep another copy of irreplaceable files. Give Jellyfin read-only access and authorized Samba users write access as needed. |
| Photos, if added | NVMe while capacity permits | Arrange a versioned copy on a separate disk and an encrypted copy away from home before importing originals. Verify a sample restore. |

Two directories on one disk count as one copy if the disk fails. I plan to use `/srv/backups/<project>/` on the NVMe to assemble a backup before transferring it to a separate device. I’ll keep the last known good copy until its replacement passes a restore test.

## Before a rebuild

1. **Inventory the deployment.** For each app, record the deployed image version or digest, Compose files, required environment settings, mounts and owners. Include private build inputs and any services outside Docker. Keep this inventory with the backup.
2. **Capture a consistent set.** Use the database’s supported export or snapshot method. Coordinate it with uploads so the database refers to files in the same backup. Stop writers if the app requires it. A copy of the running database directory alone may be inconsistent.
3. **Copy it off the host.** Protect exports and secrets with encryption and restricted access. Make sure decryption keys and the recovery instructions remain available without this server. Confirm that the second device can read the files.
4. **Prove the restore.** Restore into a separate project, check saved data after a restart and record the date, versions and result in the [service notes](../services/TEMPLATE.md). Do this before erasing the original disk.

The [Dockge recovery guide](../services/dockge/README.md#restore-an-existing-installation) covers the panel and its project directories. [Docker’s volume guide](https://docs.docker.com/engine/storage/volumes/) covers Docker-managed storage.

## Restore the study app

The existing backup is private. Confirm the application’s actual database engine, version, upload directory and any encryption keys from its deployment files before writing or running an import command.

| Checkpoint | Pass condition |
| --- | --- |
| Prepare a test copy | `test-study-app` has its own port, a fresh database and a private copy of uploads. It cannot write to live data or send production notifications. |
| Restore | The test copy uses the matching app version and settings, adjusted for the test database and paths. It starts without the USB disk. |
| Verify content | A saved lesson, progress and an uploaded file, if applicable, are intact. A change to a test record survives a restart. |
| Decide | Keep the original backup intact. Switch users over only after the checks pass. If any check fails, stop the test copy and investigate without replacing the original data. |

## Prevent a silent write to the wrong drive

A directory can remain on the NVMe after the USB drive disappears. A write to that directory could fill the system disk. The [read-only Compose example](docker-directory-layout.md#permissions-and-the-usb-disk) prevents automatic directory creation but cannot identify a mounted drive.

When the drive is connected locally, record its filesystem UUID privately. On Debian, inspect the exact mount point before starting Jellyfin or enabling Samba writes.

```bash
lsblk -o NAME,TRAN,SIZE,FSTYPE,UUID,MOUNTPOINTS
findmnt --mountpoint /mnt/media --output SOURCE,FSTYPE,UUID,TARGET
```

If the mount is missing or its UUID differs, leave both services stopped. A manual check is only a diagnostic. Before enabling automatic startup, make that check part of the service startup path and test it with the disk absent. [Jellyfin maintenance tasks](https://jellyfin.org/docs/general/server/tasks/) can affect library entries when [storage is unavailable](https://jellyfin.org/docs/general/administration/storage/). I have no logs that establish the cause of the earlier Jellyfin incident.

## Recovery tests to run

- [ ] **Missing disk.** With local console access, shut down cleanly, disconnect the USB disk and boot. Verify the study app and saved progress. Jellyfin should stay stopped, Samba media writes should fail and no media files should appear on the SSD.
- [ ] **Disk returns.** Reconnect the drive and verify its identity. Start the media services, copy one test clip through [Samba](https://ubuntu.com/server/docs/how-to/samba/share-access-controls/) and play it in Jellyfin. Confirm the player cannot modify that file.
- [ ] **Photos.** Restore a sample into a separate folder and compare it with the originals before relying on the backup.

[CISA’s backup overview](https://www.cisa.gov/sites/default/files/publications/data_backup_options.pdf) explains why copies on separate devices and in separate locations matter.
