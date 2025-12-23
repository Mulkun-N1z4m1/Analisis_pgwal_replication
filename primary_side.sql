-- I am DBA and I used this repos to maintain the postgre db replication which uses pg_basebackup
-- This code is used to maintain the primary node 
-- ### Untuk primary: ###
-- list active replication
SELECT
    pid,
    usesysid,
    usename AS replication_user,
    application_name,
    client_addr AS standby_ip,
    client_hostname,
    client_port,
    state,
    sync_state,
    write_lag,
    flush_lag,
    replay_lag
FROM pg_stat_replication;

/*Explanation of Columns
pid: The process ID of the backend handling the replication connection.
usesysid: The user ID of the role used for replication.
usename: The name of the user role used for the replication connection.
application_name: The name of the application connected (usually set in primary_conninfo on the standby).
client_addr: The IP address of the connected standby server.
client_hostname: The hostname of the connected standby server (if available).
client_port: The port used by the standby server to connect.
state: The state of the connection, such as:
streaming: The standby is actively streaming WALs.
catchup: The standby is catching up with the primary.
startup: The standby is initializing the replication connection.
sync_state: The synchronization state of the standby:
sync: Synchronous replication (standby is up to date).
async: Asynchronous replication.
quorum: Quorum-based synchronous replication.
write_lag, flush_lag, replay_lag: Lag times for write, flush, and replay operations between the primary and standby.*/

/*Sample Output
pid	replication_user	application_name	standby_ip	state	sync_state	write_lag	flush_lag	replay_lag
1234	repl_user	standby_1	192.168.1.2	streaming	async	00:00:01	00:00:01	00:00:02
5678	repl_user	standby_2	192.168.1.3	streaming	sync	00:00:00	00:00:00	00:00:00

Use Case
Monitor Active Replication: Identify all active standby servers.
Performance Analysis: Evaluate replication lag and identify bottlenecks.
Troubleshooting: Diagnose replication issues (e.g., replication connection failure). 

Note
Ensure the PostgreSQL role used for replication has the appropriate permissions (REPLICATION privilege) and that the primary server is configured 
with max_wal_senders and wal_level settings to allow replication. */

-- Archiving wal Transaction log
SELECT
    archived_count, -- Number of WAL files successfully archived.
    last_archived_wal, -- The last WAL file archived
    last_archived_time, 
    failed_count, -- Number of WAL files that failed to archive
    last_failed_wal, -- The last WAL file failed to archive
    last_failed_time --  The timestamp of the last failed archive.
FROM pg_stat_archiver;

-- Replication_Slots --> Replication slots ensure WAL retention for connected standbys or logical replication clients
SELECT
    slot_name, -- Name of the replication slot.
    plugin,
    slot_type, -- Physical or logical replication slot.
    active, -- Indicates if the slot is currently being used.
    restart_lsn, -- Oldest WAL position required to retain for this slot.
    confirmed_flush_lsn -- WAL position confirmed as flushed by the standby.
FROM pg_replication_slots;


-- Synchronous Replication
SELECT
    application_name AS standby_name,
    sync_state, -- sync: Standby is fully synchronized; async: Standby is asynchronous; quorum: Standby is part of a quorum-based sync setup;
    state
FROM pg_stat_replication
WHERE sync_state = 'sync';

-- Replication Lag
SELECT
    application_name AS standby_name,
    pg_size_pretty(pg_wal_lsn_diff(sent_lsn, replay_lsn)) AS replication_lag,
    pg_wal_lsn_diff(sent_lsn, replay_lsn) AS replication_lag_bytes
FROM pg_stat_replication;
/*
Explanation:
pg_wal_lsn_diff(): Calculates byte difference between LSNs.
replication_lag: Human-readable lag in terms of WAL size.
*/

-- WAL Status
SELECT pg_walfile_name(pg_current_wal_lsn()); -- last WAL file name

SHOW wal_segment_size; -- wal segment size

-- Monitoring aktivitas replikasi di Back-End
SELECT
    pid,
    usename,
    application_name, -- Name of the standby receiving the WAL
    client_addr,
    state,
    query
FROM pg_stat_activity
WHERE backend_type = 'walsender';

-- Check current WAL activity
SELECT pg_current_wal_lsn(); -- Current_wal_lsn
SELECT pg_current_wal_insert_lsn(); -- WAL write location
SELECT pg_min_wal_size(); -- Oldest Required WAL LSN

-- Analisis wal files via OS (serupa dengan standby)

-- check configuration terkait WAL
SHOW wal_level;
SHOW max_wal_senders;
SHOW max_replication_slots;
SHOW wal_keep_size;
