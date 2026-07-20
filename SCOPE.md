# SCOPE.md — terraform-google-datastream-stream

## Design intent
Provisions a single Datastream CDC replication stream (`google_datastream_stream`), tying together
a source connection profile, a destination connection profile, object selection (which
databases/schemas/tables/columns to replicate), and a backfill strategy. It is the terminal
resource in a Datastream composition — it always consumes exactly TWO separate instances of
`terraform-google-datastream-connection-profile` (one source, one destination), never creates a
connection profile itself.

v1 scopes `source_config`/`backfill_all` per-engine modeling to **MySQL, Oracle, PostgreSQL, and
SQL Server only**. `salesforce_source_config`, `spanner_source_config`, and `mongodb_source_config`
(and their `backfill_all` exclusion-tree counterparts) are OUT OF SCOPE for v1 — each is either a
narrower/newer engine or would materially widen an already very large schema surface. The entire
`rule_sets` argument (BigQuery-destination-specific partitioning/clustering customization, itself a
further 4-5-level-deep tree) is likewise OUT OF SCOPE for v1 — narrow in applicability (BigQuery
destinations only) and would roughly double this module's schema surface. Both exclusions are
deliberate scope boundaries, not oversights — see `variables.tf`'s file header and README
Architecture Notes for the full reasoning.

## In scope
- `google_datastream_stream.this` (single keystone; no natural `for_each` child collection — this
  is a standalone module)

## Out of scope / consumed by id
- The source connection profile and destination connection profile themselves — each owned by a
  separate `terraform-google-datastream-connection-profile` instance, consumed here purely as an `id`
  string (`source_config.source_connection_profile` /
  `destination_config.destination_connection_profile`). This module does not create, read, or
  validate either profile's own configuration.
- The BigQuery dataset referenced by `destination_config.bigquery_destination_config.
  single_target_dataset.dataset_id` — owned by `terraform-google-bigquery-dataset`, consumed by id/name
  string.
- The KMS crypto keys referenced by `customer_managed_encryption_key` (stream-level) and
  `destination_config.bigquery_destination_config.source_hierarchy_datasets.dataset_template.
  kms_key_name` (destination-dataset-level) — owned by `terraform-google-kms-keyring`, consumed by id,
  never defaulted to a specific key.
- `salesforce_source_config`/`spanner_source_config`/`mongodb_source_config` and their
  `backfill_all` counterparts, and the entire `rule_sets` argument — present on the live resource
  but explicitly out of scope for this module's v1 (see Design intent).

## Consumes
| Input | Type | Source module |
|---|---|---|
| Source connection profile `id` (`projects/{project}/locations/{location}/connectionProfiles/{name}`) | `string` (required) | `terraform-google-datastream-connection-profile` (source-type instance) |
| Destination connection profile `id` (same format) | `string` (required) | `terraform-google-datastream-connection-profile` (destination-type instance, SEPARATE from the source instance above) |
| BigQuery dataset id (`projects/{project}/datasets/{dataset_id}` or `{project}:{dataset_id}`) | `string` (optional — only if destination is BigQuery + `single_target_dataset`) | `terraform-google-bigquery-dataset` |
| KMS crypto key id/name | `string` (optional, two independent consumption points — stream-level `customer_managed_encryption_key` and destination-dataset-level `dataset_template.kms_key_name`) | `terraform-google-kms-keyring` |

## 🔑 Required IAM Roles
- `roles/datastream.admin` — least-privilege role for the applying principal; matches the sibling
  `terraform-google-datastream-connection-profile` module's role.

## ☁️ GCP Prerequisites
- `datastream.googleapis.com` must already be enabled on the target project (via
  `terraform-google-project-services`) before this module applies — the same keystone API as the sibling
  connection-profile module.
- Both connection profiles this stream references (`source_connection_profile`,
  `destination_connection_profile`) must already exist — this module consumes their ids by
  reference, it does not create them.
- For a PostgreSQL source, the logical replication slot (`replication_slot`) and publication
  (`publication`) named in `postgresql_source_config` must already exist on the source database —
  external prerequisites this module consumes by reference, confirmed REQUIRED (not optional) once
  `postgresql_source_config` is set.
- If CMEK is used, the Datastream/BigQuery service agent for the target project requires an IAM
  grant on the referenced crypto key before encryption succeeds at `apply` — out of scope for this
  module by design, subject to GCP's ~60-second IAM propagation delay.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `id` | Stream resource id, format `projects/{{project}}/locations/{{location}}/streams/{{stream_id}}` | none identified yet — this is a leaf/terminal module |
| `state` | API-reported actual state (`RUNNING`/`PAUSED`/`FAILED`/`NOT_STARTED`/...) — replaces `self_link` (confirmed absent from this resource's schema); distinct from `var.desired_state` and the two CAN diverge (e.g. `desired_state = "RUNNING"` but `state = "FAILED"` on an engine mismatch) | none identified yet |
| `name` | Fully-qualified stream name as reported by the API | none identified yet |

## Provider gotchas
1. **No `self_link` attribute exists anywhere on this resource** (confirmed absent — only `id`,
   `name`, `state`, `terraform_labels`, `effective_labels` are computed). `state` fills the house
   id-then-self_link output slot instead.
2. **THE MANDATORY ONE**: a mismatch between the engine type of the referenced
   `source_connection_profile` and the stream's own `source_config.<engine>_source_config` block
   PASSES `terraform validate`/`plan` cleanly and FAILS ONLY at `apply` — the stream enters a
   `FAILED` state, surfaced only via this module's own `state` output on a subsequent
   `apply`/`refresh`, never as a Terraform-level error. This is exactly the apply-time-only failure
   mode this module suite's Plan-only-posture convention warns this library cannot catch, and is documented
   prominently in README Troubleshooting (the first/most prominent entry), not buried in
   Architecture Notes alone.
3. **`backfill_all` vs. `backfill_none` is a real, consequential replication-scope decision**, not
   a cosmetic default. `backfill_all` triggers Datastream to replicate ALL historical data for every
   included object (minus whatever is excluded) in addition to ongoing CDC; `backfill_none`
   replicates only new changes going forward. This module requires the calling composition set
   EXACTLY one via a `validation {}` block rather than allowing an ambiguous neither-set
   configuration to plan successfully.
4. **`desired_state` defaults to `NOT_STARTED`** at the provider level (this module leaves it
   unset/`null` by default, which resolves to the same inert result) — a stream created with no
   explicit `desired_state` is fully configured but replicates nothing until the caller explicitly
   flips it to `RUNNING`, immediately or via a later apply.
5. **`gcs_destination_config` has NO `bucket` argument of its own.** The actual destination bucket
   is entirely determined by whichever `gcs_profile`-type connection profile is referenced via
   `destination_connection_profile`; `gcs_destination_config.path` is only a sub-path/prefix inside
   that already-configured bucket.
6. **`postgresql_source_config` has no `max_concurrent_cdc_tasks` field** — unlike
   mysql/oracle/sql_server, which all have it — a confirmed, real per-engine schema asymmetry.
7. **Correction found during this module's own authoring session** (not previously assumed):
   `postgresql_source_config.replication_slot` and `.publication` are both REQUIRED once that block
   is set (not optional pass-through references as originally scoped) — a caller cannot supply a
   PostgreSQL source config without naming both.
8. **`sql_server_source_config` and `oracle_source_config` columns expose only `column`/
   `data_type` as caller-settable** — every other column attribute (`length`/`nullable`/
   `ordinal_position`/`precision`/`primary_key`/`scale`/`encoding`) is Computed-only on the live
   schema. `postgresql_source_config` and `mysql_source_config` columns expose a wider settable set
   (`primary_key`/`nullable`/`ordinal_position` are settable there). Do not assume parity across
   engines.
9. No `deletion_protection` boolean exists on this resource (confirmed absent) — `deletion_policy`
   (`DELETE`/`ABANDON`/`PREVENT`) is the closest analog; this module defaults it to `"PREVENT"`, a
   documented house-table extension matching the precedent already set by
   `terraform-google-bigquery-dataset`'s identically-shaped field.

## Design decisions
- `stream_id` and `location` are treated as force-new per the general house convention for
  resource-identifying arguments, consistent with every other module in this library — GCP does
  not document an in-place rename/move for either.
- `source_config`/`backfill_all` per-engine modeling is scoped to MySQL/Oracle/PostgreSQL/SQL
  Server for v1; the per-engine include/exclude object() shapes are intentionally duplicated
  character-for-character between `source_config.<engine>_source_config` and
  `backfill_all.<engine>_excluded_objects` (Terraform has no user-definable named/aliased types to
  share a single definition across two variables).
- Every oneof/exactly-one-of/at-most-one-of structural constraint in this schema (source engine
  choice, destination type choice, backfill strategy choice, bigquery dataset-targeting choice,
  bigquery write-mode choice, and each engine's CDC-method/LOB-handling pair) is enforced via
  `validation {}` rather than left to the API, since Terraform's type system cannot express a oneof
  constraint on its own — except the one constraint this library's plan-only posture genuinely
  cannot enforce: matching the source engine to the referenced connection profile's actual type
  (gotcha #2 above).
