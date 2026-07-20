########################################################################################
# terraform-google-datastream-stream — variables.tf
#
# Keystone: google_datastream_stream.this (standalone — no natural for_each child collection).
# All facts below verified against the live, actually-resolved hashicorp/google schema
# (version 7.39.0, satisfying the ~> 7.0 constraint pinned in providers.tf) via the
# `terraform providers schema -json` fallback in C:\tmp\gcp_schema\schema.json — the
# ground-truth source this module suite's convention calls for when the live provider
# documentation is truncated or ambiguous, which is expected on this resource
# (its rendered Argument Reference runs 1,800+ lines). The live provider's own chunked docs were
# cross-checked against the schema JSON and agree on every point below.
#
# CRITICAL SCOPE DECISION (made during this module's initial authoring, confirmed against the live schema):
# `source_config` forks into SEVEN per-engine nested configs in the real provider schema
# (mysql/oracle/postgresql/sql_server/salesforce/spanner/mongodb). This module's v1 scope models
# FOUR of them — mysql_source_config, oracle_source_config, postgresql_source_config,
# sql_server_source_config — with full include/exclude object-selection granularity
# (database/schema -> table -> column). `salesforce_source_config`, `spanner_source_config`, and
# `mongodb_source_config` (and their `backfill_all` exclusion-tree counterparts:
# salesforce_excluded_objects/spanner_excluded_objects/mongodb_excluded_objects) are EXPLICITLY
# OUT OF SCOPE for v1 — a deliberate scope boundary, not an oversight. The entire top-level
# `rule_sets` argument (BigQuery-destination partitioning/clustering customization rules, a
# further 4-5-level-deep tree keyed by per-engine `object_filter.source_object_identifier`) is
# ALSO out of scope for v1 for the same reason: narrow applicability (BigQuery-destination-only)
# and it would roughly double this already-large schema surface.
#
# CONFIRMED CORRECTIONS to this module's own initial scaffold, found during live-schema verification
# (schema JSON is ground truth; the scaffold's narrative summary is not):
# 1. `postgresql_source_config.replication_slot` and `.publication` are BOTH REQUIRED in the
# live schema (the initial scaffold described them as Optional pass-through references). Modeled as
# required strings below — a caller cannot omit either once postgresql_source_config is set.
# 2. `sql_server_source_config`'s column schema exposes ONLY `column`/`data_type` as
# caller-settable (Optional in the schema) — `length`/`nullable`/`ordinal_position`/
# `precision`/`primary_key`/`scale` are ALL Computed-only (no `optional: true` in the live
# schema, meaning the API populates them and a caller cannot set them). This mirrors
# `oracle_source_config`'s column shape, NOT `postgresql_source_config`'s (which does expose
# `primary_key`/`nullable`/`ordinal_position` as settable) — the initial scaffold's "same column shape
# as postgresql" framing does not hold once checked against the live schema.
# 3. `oracle_source_config`'s column schema likewise exposes ONLY `column`/`data_type` as
# settable; `encoding`/`length`/`nullable`/`ordinal_position`/`precision`/`primary_key`/
# `scale` are all Computed-only.
# 4. A live provider-doc quirk worth flagging for a future maintainer: the rendered Argument
# Reference for `oracle_source_config` is itself mislabeled "MySQL data source
# configuration." in the live 7.39.0 docs (a copy-paste artifact in the provider's own
# description string, confirmed in both the schema JSON and the live provider documentation's
# chunked output) — not a mistake in this module.
#
# Terraform has no user-definable named/aliased types — every place this file's description says
# "reuses the same shape as X" means the object() literal is intentionally duplicated character-
# for-character (per this module's own initial design intent to keep the per-engine include/exclude
# shapes structurally identical between source_config.<engine>_source_config and
# backfill_all.<engine>_excluded_objects), not that Terraform is asked to share a type reference.
#
# min_items:1 note: each engine's include_objects/exclude_objects requires at least one
# database/schema entry once the block itself is present (confirmed: `mysql_databases`,
# `oracle_schemas`, `postgresql_schemas`, and sql_server's `schemas` all carry `min_items: 1` in
# the live schema). This module does not duplicate that constraint in its own validation{} blocks
# — Terraform core enforces a resource's own nested-block min_items/max_items natively once the
# dynamic blocks below render into the real google_datastream_stream resource, surfacing as an
# "Insufficient <block> blocks" error at `terraform validate` time (not merely at apply), so no
# additional validation is needed here for that specific constraint.
########################################################################################

# ────────────────────────────────────────────────────────────────────────────────────
# Top-level arguments
# ────────────────────────────────────────────────────────────────────────────────────

variable "display_name" {
 description = "Human-readable display name for the stream (google_datastream_stream.this.display_name)."
 type = string
}

variable "stream_id" {
 description = <<-EOT
 The stream identifier (google_datastream_stream.this.stream_id). Combines with `location` to
 form this module's `id` output (`projects/{{project}}/locations/{{location}}/streams/{{stream_id}}`).

 **Force-new**, consistent with the house convention that resource-identifying arguments
 (`project`/`region`/`zone`/`name`-shaped fields) cannot be changed in place on nearly every
 GCP resource — changing this value destroys and recreates the stream. Not validated against a
 hardcoded naming regex: the live schema does not document a closed character-set/length
 constraint distinct from GCP's general resource-id conventions, and an invalid value is
 rejected by the API at `apply`, not caught by this library's plan-only `validate`/`fmt` gate.
 EOT
 type = string
}

variable "location" {
 description = <<-EOT
 The name of the location this stream is located in (google_datastream_stream.this.location).
 Required, no default — matches the precedent already set by terraform-google-cloud-run-service,
 terraform-google-cloud-router, terraform-google-cloud-function, and this same scaffolding batch's
 terraform-google-datastream-connection-profile, all of which treat `location` as a legitimate
 resource-level module variable rather than a provider-level override.

 **Force-new** — there is no in-place "move" of a stream between locations. Deliberately NOT
 validated against a hardcoded Datastream-location allow-list, consistent with this library's
 general policy on region/location strings (see terraform-google-vpc-network's subnetwork `region`
 and terraform-google-bigquery-dataset's `location` for the same design decision) — GCP adds
 Datastream locations over time and a hardcoded list would go stale. An invalid location is
 rejected by the API at `apply`, invisible to `terraform validate`/`plan`.
 EOT
 type = string
}

variable "customer_managed_encryption_key" {
 description = <<-EOT
 A reference to a KMS crypto key (fully-qualified resource name, e.g.
 `projects/casey-prod-security/locations/us-east1/keyRings/casey-prod-cmek/cryptoKeys/datastream-key`)
 used to encrypt this stream's own data. "If left blank, data will be encrypted using an
 internal Stream-specific encryption key provisioned through KMS" (the provider's own
 description, quoted directly).

 Consumed from `terraform-google-kms-keyring`'s crypto key id output in real compositions — never
 defaulted to a specific key by this module, per this module suite's CMEK convention. Distinct from
 `destination_config.bigquery_destination_config.source_hierarchy_datasets.dataset_template.
 kms_key_name`, a SEPARATE, independently optional CMEK reference scoped to dynamically-created
 destination datasets specifically — do not conflate the two.

 Optional — omit (`null`, the default) for Google-managed encryption of the stream itself.
 EOT
 type = string
 default = null
}

variable "create_without_validation" {
 description = <<-EOT
 Create the stream without validating it (google_datastream_stream.this.create_without_validation).
 Skips Datastream's own live connectivity/configuration validation at apply time.

 Defaults to `false` — the safe choice. Setting this `true` is a deliberate, explicit opt-out
 of a real safety check Datastream performs on the caller's behalf (useful for known-Beta
 profile combinations in the official docs, but a genuine footgun if used to paper over a
 configuration that is actually broken — e.g. the source-engine-mismatch gotcha documented in
 this module's README Troubleshooting section).
 EOT
 type = bool
 default = false
}

variable "deletion_policy" {
 description = <<-EOT
 Destroy guard (google_datastream_stream.this.deletion_policy) — one of `"DELETE"` (provider
 default; destroy proceeds normally), `"ABANDON"` (remove from Terraform state without calling
 the API), or `"PREVENT"` (destroy/apply-that-would-delete fails outright).

 **Secure-by-default extension to this module suite's generic "Deletion protection" convention**: this
 resource has no `deletion_protection` boolean (confirmed absent from the live schema) —
 `deletion_policy` is the closest analog, and this module defaults it to `"PREVENT"`, a
 stricter choice than the provider's own `"DELETE"` default, matching the precedent already
 set by terraform-google-bigquery-dataset for the identically-shaped `deletion_policy` field on
 `google_bigquery_dataset`. Opt out explicitly with `"DELETE"` or `"ABANDON"`.
 EOT
 type = string
 default = "PREVENT"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "desired_state" {
 description = <<-EOT
 Desired state of the stream (google_datastream_stream.this.desired_state) — one of
 `"NOT_STARTED"` (create the stream without starting it, the provider's own default),
 `"RUNNING"` (start replication), or `"PAUSED"` (pause an already-`RUNNING` stream).

 **Secure-by-default extension, deliberately NOT overridden here**: leaving this unset (`null`,
 which the API resolves to `"NOT_STARTED"`) is this module's default precisely because it is
 the safe, inert result — a stream created with no explicit `desired_state` is fully configured
 but replicates NOTHING until the caller (or a subsequent apply) explicitly flips it to
 `"RUNNING"`. This is a genuinely consequential, non-cosmetic operational switch, not a
 defaulting oversight — see README Architecture Notes for the two-step
 create-then-start pattern this implies.

 This module's own `state` OUTPUT (see outputs.tf) reflects what the API actually reports
 (RUNNING/PAUSED/FAILED/...) and can diverge from this input — e.g. a stream the caller set to
 `desired_state = "RUNNING"` can still report `state = "FAILED"` if the source-engine-mismatch
 gotcha documented in README Troubleshooting occurs. `desired_state` is what the caller asked
 for; `state` is what actually happened.
 EOT
 type = string
 default = null

 validation {
 condition = var.desired_state == null || contains(["NOT_STARTED", "RUNNING", "PAUSED"], var.desired_state)
 error_message = "desired_state: when set, must be one of \"NOT_STARTED\", \"RUNNING\", or \"PAUSED\"."
 }
}

# ────────────────────────────────────────────────────────────────────────────────────
# source_config — required, exactly one per-engine block (v1: mysql/oracle/postgresql/sql_server)
# ────────────────────────────────────────────────────────────────────────────────────

variable "source_config" {
 description = <<-EOT
 Source connection profile configuration (google_datastream_stream.this.source_config, Required,
 exactly one block). `source_connection_profile` is REQUIRED and must be the `id` output of a
 terraform-google-datastream-connection-profile instance whose OWN profile type matches whichever
 `<engine>_source_config` is set here (confirmed format:
 `projects/{project}/locations/{location}/connectionProfiles/{name}` — exactly
 terraform-google-datastream-connection-profile's `id` shape).

 **The mandatory gotcha**: Terraform has NO way to enforce at `plan` time that the engine block
 set here (e.g. `mysql_source_config`) actually matches the engine of the connection profile
 referenced by `source_connection_profile` — they are sibling optional fields, not
 type-derived from one another. A mismatch PASSES `validate`/`plan` cleanly and FAILS ONLY at
 `apply`, surfacing as `state = "FAILED"` on a later refresh, never as a Terraform-level error.
 See README Troubleshooting (the single most prominent entry) and Testing sections.

 {
 source_connection_profile = module.source_profile.id
 mysql_source_config = {
 max_concurrent_backfill_tasks = 10
 include_objects = {
 mysql_databases = [
 { database = "orders_db" }
 ]
 }
 }
 }

 Exactly one of `mysql_source_config` / `oracle_source_config` / `postgresql_source_config` /
 `sql_server_source_config` must be set — enforced below via `validation {}`, since a
 structural "exactly one of N" oneof cannot be expressed by the type system alone.
 `salesforce_source_config` / `spanner_source_config` / `mongodb_source_config` exist on the
 live resource but are OUT OF SCOPE for this module's v1 (see file header) and are not
 modeled here at all.

 Per-engine column-selection settable fields differ (all confirmed against the live schema —
 fields not listed are Computed-only and cannot be set here even though they appear as
 attributes on the live resource):
 - MySQL columns: `column`, `data_type`, `collation`, `primary_key`, `nullable`,
 `ordinal_position` all settable. `length` is Computed-only.
 - Oracle columns: ONLY `column` and `data_type` settable. `encoding`/`length`/`nullable`/
 `ordinal_position`/`precision`/`primary_key`/`scale` are all Computed-only.
 - PostgreSQL columns: `column`, `data_type`, `primary_key`, `nullable`, `ordinal_position`
 settable. `length`/`precision`/`scale` are Computed-only.
 - SQL Server columns: ONLY `column` and `data_type` settable (same narrow set as Oracle, NOT
 the same as PostgreSQL) — `length`/`nullable`/`ordinal_position`/`precision`/`primary_key`/
 `scale` are all Computed-only.
 EOT
 type = object({
 source_connection_profile = string

 mysql_source_config = optional(object({
 max_concurrent_cdc_tasks = optional(number)
 max_concurrent_backfill_tasks = optional(number)
 binary_log_position = optional(bool, false)
 gtid = optional(bool, false)
 include_objects = optional(object({
 mysql_databases = list(object({
 database = string
 mysql_tables = optional(list(object({
 table = string
 mysql_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 collation = optional(string)
 primary_key = optional(bool)
 nullable = optional(bool)
 ordinal_position = optional(number)
 })), [])
 })), [])
 }))
 }))
 exclude_objects = optional(object({
 mysql_databases = list(object({
 database = string
 mysql_tables = optional(list(object({
 table = string
 mysql_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 collation = optional(string)
 primary_key = optional(bool)
 nullable = optional(bool)
 ordinal_position = optional(number)
 })), [])
 })), [])
 }))
 }))
 }))

 oracle_source_config = optional(object({
 max_concurrent_cdc_tasks = optional(number)
 max_concurrent_backfill_tasks = optional(number)
 drop_large_objects = optional(bool, false)
 stream_large_objects = optional(bool, false)
 include_objects = optional(object({
 oracle_schemas = list(object({
 schema = string
 oracle_tables = optional(list(object({
 table = string
 oracle_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 })), [])
 })), [])
 }))
 }))
 exclude_objects = optional(object({
 oracle_schemas = list(object({
 schema = string
 oracle_tables = optional(list(object({
 table = string
 oracle_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 })), [])
 })), [])
 }))
 }))
 }))

 postgresql_source_config = optional(object({
 # CONFIRMED against the live schema (correction to the scaffold, which
 # described both as Optional): both fields are REQUIRED once postgresql_source_config is
 # set. Both are external prerequisites this module consumes by reference, not creates — the
 # caller/DBA must have already created the logical replication slot and publication on the
 # source PostgreSQL database before this stream can start replicating.
 replication_slot = string
 publication = string
 max_concurrent_backfill_tasks = optional(number)
 # No max_concurrent_cdc_tasks field exists for this engine (confirmed absent) — a real
 # schema asymmetry versus mysql/oracle/sql_server, not an omission in this module.
 include_objects = optional(object({
 postgresql_schemas = list(object({
 schema = string
 postgresql_tables = optional(list(object({
 table = string
 postgresql_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 primary_key = optional(bool)
 nullable = optional(bool)
 ordinal_position = optional(number)
 })), [])
 })), [])
 }))
 }))
 exclude_objects = optional(object({
 postgresql_schemas = list(object({
 schema = string
 postgresql_tables = optional(list(object({
 table = string
 postgresql_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 primary_key = optional(bool)
 nullable = optional(bool)
 ordinal_position = optional(number)
 })), [])
 })), [])
 }))
 }))
 }))

 sql_server_source_config = optional(object({
 max_concurrent_cdc_tasks = optional(number)
 max_concurrent_backfill_tasks = optional(number)
 transaction_logs = optional(bool, false)
 change_tables = optional(bool, false)
 include_objects = optional(object({
 schemas = list(object({
 schema = string
 tables = optional(list(object({
 table = string
 columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 })), [])
 })), [])
 }))
 }))
 exclude_objects = optional(object({
 schemas = list(object({
 schema = string
 tables = optional(list(object({
 table = string
 columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 })), [])
 })), [])
 }))
 }))
 }))
 })

 validation {
 condition = length([
 for c in [
 var.source_config.mysql_source_config,
 var.source_config.oracle_source_config,
 var.source_config.postgresql_source_config,
 var.source_config.sql_server_source_config,
 ]: c if c != null
 ]) == 1
 error_message = "source_config: exactly one of mysql_source_config, oracle_source_config, postgresql_source_config, or sql_server_source_config must be set (v1 scope). This CANNOT be cross-checked against source_connection_profile's actual engine type — see README Troubleshooting for the apply-time-only failure mode a mismatch causes."
 }

 validation {
 condition = var.source_config.mysql_source_config == null || !(var.source_config.mysql_source_config.binary_log_position &&
 var.source_config.mysql_source_config.gtid)
 error_message = "source_config.mysql_source_config: at most one of binary_log_position or gtid may be true — they are alternative CDC read methods."
 }

 validation {
 condition = var.source_config.oracle_source_config == null || !(var.source_config.oracle_source_config.drop_large_objects &&
 var.source_config.oracle_source_config.stream_large_objects)
 error_message = "source_config.oracle_source_config: at most one of drop_large_objects or stream_large_objects may be true — they are alternative LOB-handling strategies."
 }

 validation {
 condition = var.source_config.sql_server_source_config == null || !(var.source_config.sql_server_source_config.transaction_logs &&
 var.source_config.sql_server_source_config.change_tables)
 error_message = "source_config.sql_server_source_config: at most one of transaction_logs or change_tables may be true — they are alternative CDC read methods."
 }
}

# ────────────────────────────────────────────────────────────────────────────────────
# destination_config — required, exactly one destination shape (gcs or bigquery)
# ────────────────────────────────────────────────────────────────────────────────────

variable "destination_config" {
 description = <<-EOT
 Destination connection profile configuration (google_datastream_stream.this.destination_config,
 Required, exactly one block). `destination_connection_profile` is REQUIRED and must be the
 `id` output of a SECOND, separate terraform-google-datastream-connection-profile instance — the
 destination profile (`gcs_profile` or `bigquery_profile` type), distinct from
 `source_config.source_connection_profile`'s instance.

 **`gcs_destination_config` has NO `bucket` argument of its own.** The actual destination GCS
 bucket is determined entirely by whichever `gcs_profile`-type connection profile is referenced
 via `destination_connection_profile` — `gcs_destination_config.path` is only an optional
 sub-path/prefix INSIDE that already-configured bucket. Do not look for a missing `bucket`
 field here; it does not exist on this resource.

 {
 destination_connection_profile = module.destination_profile.id
 gcs_destination_config = {
 path = "cdc/orders/"
 json_file_format = { schema_file_format = "NO_SCHEMA_FILE", compression = "GZIP" }
 }
 }

 Exactly one of `gcs_destination_config` or `bigquery_destination_config` must be set —
 enforced below via `validation {}`.
 EOT
 type = object({
 destination_connection_profile = string

 gcs_destination_config = optional(object({
 path = optional(string)
 file_rotation_mb = optional(number)
 file_rotation_interval = optional(string)
 avro_file_format = optional(bool, false)
 json_file_format = optional(object({
 schema_file_format = optional(string)
 compression = optional(string)
 }))
 }))

 bigquery_destination_config = optional(object({
 data_freshness = optional(string)
 single_target_dataset = optional(object({
 dataset_id = string
 }))
 source_hierarchy_datasets = optional(object({
 project_id = optional(string)
 dataset_template = object({
 dataset_id_prefix = optional(string)
 kms_key_name = optional(string)
 location = string
 })
 }))
 merge = optional(bool, false)
 append_only = optional(bool, false)
 blmt_config = optional(object({
 bucket = string
 connection_name = string
 file_format = string
 table_format = string
 root_path = optional(string)
 }))
 }))
 })

 validation {
 condition = length([
 for c in [
 var.destination_config.gcs_destination_config,
 var.destination_config.bigquery_destination_config,
 ]: c if c != null
 ]) == 1
 error_message = "destination_config: exactly one of gcs_destination_config or bigquery_destination_config must be set."
 }

 validation {
 condition = var.destination_config.gcs_destination_config == null || !(var.destination_config.gcs_destination_config.avro_file_format &&
 var.destination_config.gcs_destination_config.json_file_format != null)
 error_message = "destination_config.gcs_destination_config: at most one of avro_file_format or json_file_format may be set — they are mutually exclusive file formats."
 }

 validation {
 condition = (var.destination_config.gcs_destination_config == null ||
 var.destination_config.gcs_destination_config.json_file_format == null ||
 try(contains(["NO_SCHEMA_FILE", "AVRO_SCHEMA_FILE"], var.destination_config.gcs_destination_config.json_file_format.schema_file_format), true))
 error_message = "destination_config.gcs_destination_config.json_file_format.schema_file_format: when set, must be one of \"NO_SCHEMA_FILE\" or \"AVRO_SCHEMA_FILE\"."
 }

 validation {
 condition = (var.destination_config.gcs_destination_config == null ||
 var.destination_config.gcs_destination_config.json_file_format == null ||
 try(contains(["NO_COMPRESSION", "GZIP"], var.destination_config.gcs_destination_config.json_file_format.compression), true))
 error_message = "destination_config.gcs_destination_config.json_file_format.compression: when set, must be one of \"NO_COMPRESSION\" or \"GZIP\"."
 }

 validation {
 condition = var.destination_config.bigquery_destination_config == null || length([
 for c in [
 var.destination_config.bigquery_destination_config.single_target_dataset,
 var.destination_config.bigquery_destination_config.source_hierarchy_datasets,
 ]: c if c != null
 ]) == 1
 error_message = "destination_config.bigquery_destination_config: exactly one of single_target_dataset or source_hierarchy_datasets must be set."
 }

 validation {
 condition = (var.destination_config.bigquery_destination_config == null ||
 var.destination_config.bigquery_destination_config.merge != var.destination_config.bigquery_destination_config.append_only)
 error_message = "destination_config.bigquery_destination_config: exactly one of merge or append_only must be set to true."
 }
}

# ────────────────────────────────────────────────────────────────────────────────────
# backfill_all / backfill_none — a real, consequential, non-cosmetic replication-scope choice.
# Modeled as independently-optional with a validation guard requiring EXACTLY one, rather than
# allowing an ambiguous "neither set" configuration to plan successfully and let the API silently
# pick a default behavior. This library targets required_version >= 1.12.0, so a variable's own
# validation{} block may reference a SIBLING variable (backfill_none) directly — a Terraform 1.9+
# capability, safely available here.
# ────────────────────────────────────────────────────────────────────────────────────

variable "backfill_all" {
 description = <<-EOT
 Backfill strategy to automatically backfill the stream's objects — replicates ALL historical
 data for every included object (minus whatever is listed in the relevant
 `*_excluded_objects` tree below) IN ADDITION TO ongoing CDC. Mutually exclusive with
 `backfill_none`; exactly one of the two must be set (validated below).

 Set to `{}` (an empty object) to backfill everything with no exclusions. Each
 `*_excluded_objects` field below reuses the IDENTICAL nested object() shape already defined
 for `source_config.<engine>_source_config`'s own `exclude_objects` — literally "exclude these
 specific objects from the automatic backfill," using the same per-engine tree. Only the four
 v1 in-scope engines are modeled (`salesforce_excluded_objects`/`spanner_excluded_objects`/
 `mongodb_excluded_objects` exist on the live resource but are out of scope, consistent with
 those engines being excluded from `source_config` above).

 **This is a real, consequential, non-cosmetic choice the calling composition must make
 deliberately** — backfilling all historical data can consume significant time and Datastream
 quota on a large source database; see README Troubleshooting.
 EOT
 type = object({
 mysql_excluded_objects = optional(object({
 mysql_databases = list(object({
 database = string
 mysql_tables = optional(list(object({
 table = string
 mysql_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 collation = optional(string)
 primary_key = optional(bool)
 nullable = optional(bool)
 ordinal_position = optional(number)
 })), [])
 })), [])
 }))
 }))
 oracle_excluded_objects = optional(object({
 oracle_schemas = list(object({
 schema = string
 oracle_tables = optional(list(object({
 table = string
 oracle_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 })), [])
 })), [])
 }))
 }))
 postgresql_excluded_objects = optional(object({
 postgresql_schemas = list(object({
 schema = string
 postgresql_tables = optional(list(object({
 table = string
 postgresql_columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 primary_key = optional(bool)
 nullable = optional(bool)
 ordinal_position = optional(number)
 })), [])
 })), [])
 }))
 }))
 sql_server_excluded_objects = optional(object({
 schemas = list(object({
 schema = string
 tables = optional(list(object({
 table = string
 columns = optional(list(object({
 column = optional(string)
 data_type = optional(string)
 })), [])
 })), [])
 }))
 }))
 })
 default = null

 validation {
 condition = (var.backfill_all != null) != var.backfill_none
 error_message = "backfill_all/backfill_none: exactly one must be set — backfill_all (an object, possibly {}) XOR backfill_none = true. This is a deliberate replication-scope decision the calling composition must make; leaving both unset (or both set) is not a valid ambiguous default."
 }
}

variable "backfill_none" {
 description = <<-EOT
 Backfill strategy to disable automatic backfill entirely — replicates ONLY new changes going
 forward via CDC, with NO historical backfill. Mutually exclusive with `backfill_all`; exactly
 one of the two must be set (validated on `backfill_all` above, since Terraform 1.9+ allows a
 variable's validation to reference a sibling variable).

 Set `true` for the shallowest, fastest-to-provision composition (no backfill quota/time
 concerns) — the deliberate choice this module's Quick Start example makes. Defaults to `false`
 (i.e., defaults to requiring `backfill_all` be set instead) purely so the pairing validation
 above has a concrete starting point; there is no meaningful "safer" default between the two
 strategies themselves — see README Architecture Notes.
 EOT
 type = bool
 default = false
}

# ────────────────────────────────────────────────────────────────────────────────────
# Universal tail — Rule 6 (labels + timeouts)
# ────────────────────────────────────────────────────────────────────────────────────

variable "labels" {
 description = <<-EOT
 Labels applied to the stream (google_datastream_stream.this.labels). Keys/values must be
 lowercase; letters, numbers, underscores, or hyphens only; 63 characters max each (standard
 GCP label format).
 EOT
 type = map(string)
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.labels: can(regex("^[a-z][a-z0-9_-]{0,62}$", k)) && can(regex("^[a-z0-9_-]{0,63}$", v))
 ])
 error_message = "labels: keys must start with a lowercase letter and contain only lowercase letters, numbers, underscores, or hyphens (max 63 chars); values must match the same character set (max 63 chars)."
 }
}

variable "timeouts" {
 description = "Optional create/update/delete timeouts for the stream resource. Each defaults to 20 minutes per the live schema when unset — same as terraform-google-datastream-connection-profile, materially shorter than terraform-google-composer-environment's 120-minute default."
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
