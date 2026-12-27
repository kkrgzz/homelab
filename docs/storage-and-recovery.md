[Homelab](../README.md) / Storage

# What happens when the USB disk is missing?

**Design goal** · If the external disk fails, study sessions should continue. Media playback can wait for the disk to come back.

## Where data will live

| Data | Main copy | Recovery plan |
| --- | --- | --- |
| Study app | Database and persistent uploads on NVMe | Restore a consistent database export, uploaded files and private configuration together. |
| Jellyfin | Database, configuration and cache on NVMe | Retain settings and database backups. Rebuild disposable caches. |
| Media | Dedicated folder on the USB disk | Give Samba users write access as needed. Mount the library read-only in Jellyfin. |
| Photos, if added | NVMe while capacity permits | Keep a versioned backup on a second disk and an encrypted copy away from home. Test sample restores. |

The current USB disk is a single point of failure for anything stored only there. Two folders on it count as one copy.

## Prevent a silent write to the wrong drive

When a mount is missing, its directory may still exist on the system disk. A successful write into that directory could fill the SSD while the USB drive is offline.

I’ll check the mounted filesystem’s identity before enabling media writes or starting Jellyfin. A directory check alone cannot distinguish the two disks. I’ll keep Samba’s media share unavailable until that check passes. The study app will have no dependency on that mount.

## Recovery tests to run

1. **Study app** — Restore into an isolated test instance using a separate database and fresh volumes. Open a saved lesson, verify progress, restart the test instance and check again. Keep the original instance intact.
2. **Missing disk** — Shut down cleanly, disconnect the USB drive and boot. Verify the study app works, media writes fail and Jellyfin stays stopped. Check that no media files appeared on the internal disk.
3. **Disk returns** — Reconnect the drive, confirm the expected filesystem is mounted and then start the media services. Copy a test clip over Samba and play it. Confirm the player has read-only access to the media folder.
4. **Photos** — Restore a sample to a new folder, open the photos and compare them with the originals before relying on the backup.

Jellyfin documents that maintenance jobs can remove library items while storage is unavailable. That makes startup order worth testing. There are no logs here to establish whether this caused the earlier incident.

### References

- [Jellyfin storage behavior](https://jellyfin.org/docs/general/administration/storage/) and [scheduled tasks](https://jellyfin.org/docs/general/server/tasks/)
- [Docker volume backup and restore](https://docs.docker.com/engine/storage/volumes/) and [Samba share permissions](https://ubuntu.com/server/docs/how-to/samba/share-access-controls/)
- [CISA’s 3-2-1 backup overview (PDF)](https://www.cisa.gov/sites/default/files/publications/data_backup_options.pdf)
