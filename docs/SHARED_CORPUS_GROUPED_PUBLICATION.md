# Admission for original grouped database/index publication

This delta starts at TorahInspectorKit 968893c1eb902b7a78e227cb6df9aa26980f96f2. It reads the original producer's bounded group record at the existing App Group Otzaria/corpus-generation-pending.json path. It does not install, recover, rewrite or clean corpus files.

The corresponding producer follow-on is isolated on Maktabah branch pro02/otz-paired-generation-20261202, based on the checked original public producer 655b5fe42e7c45edda3cdb829ac91db2e8d3b947. Final consumer composition must include the reviewed paired producer, this reader gate and the existing original shared-lock provider. An older producer that lacks the group protocol cannot establish paired-publication acceptance merely by writing two independent manifests.

## Record boundary

Absence retains the original manifest/engine/checksum validation. Any publishing record refuses read admission before database/index payload access. Unknown, corrupt, nonregular, oversized, foreign-profile or unsupported records fail closed. The original shared resource is global, so another profile's record is not silently ignored.

A committed record can remain after the producer failed to retire backups. It admits reads only when its schema/profile/version/transaction identity, both original member kinds and canonical names, incoming local payload identities, exact retained sidecars and canonical manifest bytes all agree. The record's source-asset, compressed-archive and decompressed-database hashes compare separately to their corresponding original manifest values. No equality is inferred from similarly named fields.

The group record bytes participate in the same observation as the original manifest bytes and file identities. Publication or cleanup appearing across checksum, original index validation or a caller operation rejects that result. The read-only SDK never clears the record or grants native write permission.

If SH acquisition is unavailable while the original group marker is visible, advisory availability reports updating, retaining the original lease error and no generation. This does not admit any snapshot or imply that an unreadable marker is valid. Without a visible group marker, the existing lease-unavailable classification remains unchanged.

The record contains only original local sibling names. Arbitrary paths, path traversal and unknown migration kinds are refused. A retained sidecar is meaningful only with its recorded device/inode/type/size and exact bytes. This local rename witness is not a portable checksum or a new generation producer.

## Read lifetime

The existing withSnapshot scope continues to acquire one original shared lease, validate before and after awaits, close the caller's original database/index handles inside its callback and release on every return/error/cancellation. The snapshot itself conveys no lease. A cached verification or retained runtime cannot hold SH indefinitely while waiting for a writer's generation change.

The original shared SQLite reader and synchronous Zayit repository have already been source-traced to close/reset handles before that scope exits. The separate producer controls exercise OS-process reader exclusion through the same lock files; those fixture controls do not replace actual signed-app/device acceptance.

## Focused source controls

Only four new methods are added under TorahCorpusGroupedPublicationTests in the existing Core test target:

1. publishingFencePrecedesPayloadOpenAndAlwaysReleasesLease
2. committedGroupBindsSourceAssetArchiveAndCanonicalDigestsSeparately
3. retainedManifestAndCanonicalReplacementCannotInheritCommit
4. unknownPhaseAndLatePublicationRejectResultWithoutRetainingRuntimeLease

The existing fixture and lease counter are reused. No original cohort is duplicated. The producer has separate original-journal controls, including an actual SIGKILL writer, unknown commit outcomes and two live reader helper processes; their inputs and scope are documented in its source packet.

Child preparation status: NOT RUN. Parent PRO-02 is the sole Native runner and public exact-tree publisher. Source review, Native unit controls, actual app compilation, real corpus/index validation and signed same-iPad acceptance remain distinct evidence.
