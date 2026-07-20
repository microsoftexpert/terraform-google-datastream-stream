########################################################################################
# terraform-google-datastream-stream — main.tf
#
# Keystone: google_datastream_stream.this (standalone, no for_each child collection).
# See variables.tf for the full field-by-field schema notes, v1 scope decision, and the
# confirmed corrections to this module's own initial scaffold. Every dynamic block below mirrors an
# optional/repeating nested block in the live schema; try(x, null) guards every optional nested
# field reference. source_config and destination_config are each rendered as a single static
# (non-dynamic) nested block since both are Required, singular (min_items=1, max_items=1) in the
# live schema — only their own per-engine/per-destination-type children are conditionally
# rendered via dynamic blocks.
########################################################################################

resource "google_datastream_stream" "this" {
 display_name = var.display_name
 stream_id = var.stream_id
 location = var.location
 labels = var.labels

 customer_managed_encryption_key = var.customer_managed_encryption_key
 create_without_validation = var.create_without_validation
 deletion_policy = var.deletion_policy
 desired_state = var.desired_state

 # ──────────────────────────────────────────────────────────────────────────────────
 # source_config — required, exactly one per-engine block (validated in variables.tf)
 # ──────────────────────────────────────────────────────────────────────────────────
 source_config {
 source_connection_profile = var.source_config.source_connection_profile

 dynamic "mysql_source_config" {
 for_each = var.source_config.mysql_source_config != null ? [var.source_config.mysql_source_config]: []
 content {
 max_concurrent_cdc_tasks = try(mysql_source_config.value.max_concurrent_cdc_tasks, null)
 max_concurrent_backfill_tasks = try(mysql_source_config.value.max_concurrent_backfill_tasks, null)

 dynamic "binary_log_position" {
 for_each = mysql_source_config.value.binary_log_position ? [1]: []
 content {}
 }

 dynamic "gtid" {
 for_each = mysql_source_config.value.gtid ? [1]: []
 content {}
 }

 dynamic "include_objects" {
 for_each = mysql_source_config.value.include_objects != null ? [mysql_source_config.value.include_objects]: []
 content {
 dynamic "mysql_databases" {
 for_each = include_objects.value.mysql_databases
 content {
 database = mysql_databases.value.database

 dynamic "mysql_tables" {
 for_each = try(mysql_databases.value.mysql_tables, [])
 content {
 table = mysql_tables.value.table

 dynamic "mysql_columns" {
 for_each = try(mysql_tables.value.mysql_columns, [])
 content {
 column = try(mysql_columns.value.column, null)
 data_type = try(mysql_columns.value.data_type, null)
 collation = try(mysql_columns.value.collation, null)
 primary_key = try(mysql_columns.value.primary_key, null)
 nullable = try(mysql_columns.value.nullable, null)
 ordinal_position = try(mysql_columns.value.ordinal_position, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "exclude_objects" {
 for_each = mysql_source_config.value.exclude_objects != null ? [mysql_source_config.value.exclude_objects]: []
 content {
 dynamic "mysql_databases" {
 for_each = exclude_objects.value.mysql_databases
 content {
 database = mysql_databases.value.database

 dynamic "mysql_tables" {
 for_each = try(mysql_databases.value.mysql_tables, [])
 content {
 table = mysql_tables.value.table

 dynamic "mysql_columns" {
 for_each = try(mysql_tables.value.mysql_columns, [])
 content {
 column = try(mysql_columns.value.column, null)
 data_type = try(mysql_columns.value.data_type, null)
 collation = try(mysql_columns.value.collation, null)
 primary_key = try(mysql_columns.value.primary_key, null)
 nullable = try(mysql_columns.value.nullable, null)
 ordinal_position = try(mysql_columns.value.ordinal_position, null)
 }
 }
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "oracle_source_config" {
 for_each = var.source_config.oracle_source_config != null ? [var.source_config.oracle_source_config]: []
 content {
 max_concurrent_cdc_tasks = try(oracle_source_config.value.max_concurrent_cdc_tasks, null)
 max_concurrent_backfill_tasks = try(oracle_source_config.value.max_concurrent_backfill_tasks, null)

 dynamic "drop_large_objects" {
 for_each = oracle_source_config.value.drop_large_objects ? [1]: []
 content {}
 }

 dynamic "stream_large_objects" {
 for_each = oracle_source_config.value.stream_large_objects ? [1]: []
 content {}
 }

 dynamic "include_objects" {
 for_each = oracle_source_config.value.include_objects != null ? [oracle_source_config.value.include_objects]: []
 content {
 dynamic "oracle_schemas" {
 for_each = include_objects.value.oracle_schemas
 content {
 schema = oracle_schemas.value.schema

 dynamic "oracle_tables" {
 for_each = try(oracle_schemas.value.oracle_tables, [])
 content {
 table = oracle_tables.value.table

 dynamic "oracle_columns" {
 for_each = try(oracle_tables.value.oracle_columns, [])
 content {
 column = try(oracle_columns.value.column, null)
 data_type = try(oracle_columns.value.data_type, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "exclude_objects" {
 for_each = oracle_source_config.value.exclude_objects != null ? [oracle_source_config.value.exclude_objects]: []
 content {
 dynamic "oracle_schemas" {
 for_each = exclude_objects.value.oracle_schemas
 content {
 schema = oracle_schemas.value.schema

 dynamic "oracle_tables" {
 for_each = try(oracle_schemas.value.oracle_tables, [])
 content {
 table = oracle_tables.value.table

 dynamic "oracle_columns" {
 for_each = try(oracle_tables.value.oracle_columns, [])
 content {
 column = try(oracle_columns.value.column, null)
 data_type = try(oracle_columns.value.data_type, null)
 }
 }
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "postgresql_source_config" {
 for_each = var.source_config.postgresql_source_config != null ? [var.source_config.postgresql_source_config]: []
 content {
 # replication_slot/publication are Required once postgresql_source_config is set (see
 # variables.tf's confirmed correction to this module's own initial scaffold) — both are
 # external prerequisites the caller/DBA must have already created on the source database.
 replication_slot = postgresql_source_config.value.replication_slot
 publication = postgresql_source_config.value.publication
 max_concurrent_backfill_tasks = try(postgresql_source_config.value.max_concurrent_backfill_tasks, null)
 # No max_concurrent_cdc_tasks argument here — confirmed absent for this engine.

 dynamic "include_objects" {
 for_each = postgresql_source_config.value.include_objects != null ? [postgresql_source_config.value.include_objects]: []
 content {
 dynamic "postgresql_schemas" {
 for_each = include_objects.value.postgresql_schemas
 content {
 schema = postgresql_schemas.value.schema

 dynamic "postgresql_tables" {
 for_each = try(postgresql_schemas.value.postgresql_tables, [])
 content {
 table = postgresql_tables.value.table

 dynamic "postgresql_columns" {
 for_each = try(postgresql_tables.value.postgresql_columns, [])
 content {
 column = try(postgresql_columns.value.column, null)
 data_type = try(postgresql_columns.value.data_type, null)
 primary_key = try(postgresql_columns.value.primary_key, null)
 nullable = try(postgresql_columns.value.nullable, null)
 ordinal_position = try(postgresql_columns.value.ordinal_position, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "exclude_objects" {
 for_each = postgresql_source_config.value.exclude_objects != null ? [postgresql_source_config.value.exclude_objects]: []
 content {
 dynamic "postgresql_schemas" {
 for_each = exclude_objects.value.postgresql_schemas
 content {
 schema = postgresql_schemas.value.schema

 dynamic "postgresql_tables" {
 for_each = try(postgresql_schemas.value.postgresql_tables, [])
 content {
 table = postgresql_tables.value.table

 dynamic "postgresql_columns" {
 for_each = try(postgresql_tables.value.postgresql_columns, [])
 content {
 column = try(postgresql_columns.value.column, null)
 data_type = try(postgresql_columns.value.data_type, null)
 primary_key = try(postgresql_columns.value.primary_key, null)
 nullable = try(postgresql_columns.value.nullable, null)
 ordinal_position = try(postgresql_columns.value.ordinal_position, null)
 }
 }
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "sql_server_source_config" {
 for_each = var.source_config.sql_server_source_config != null ? [var.source_config.sql_server_source_config]: []
 content {
 max_concurrent_cdc_tasks = try(sql_server_source_config.value.max_concurrent_cdc_tasks, null)
 max_concurrent_backfill_tasks = try(sql_server_source_config.value.max_concurrent_backfill_tasks, null)

 dynamic "transaction_logs" {
 for_each = sql_server_source_config.value.transaction_logs ? [1]: []
 content {}
 }

 dynamic "change_tables" {
 for_each = sql_server_source_config.value.change_tables ? [1]: []
 content {}
 }

 dynamic "include_objects" {
 for_each = sql_server_source_config.value.include_objects != null ? [sql_server_source_config.value.include_objects]: []
 content {
 dynamic "schemas" {
 for_each = include_objects.value.schemas
 content {
 schema = schemas.value.schema

 dynamic "tables" {
 for_each = try(schemas.value.tables, [])
 content {
 table = tables.value.table

 dynamic "columns" {
 for_each = try(tables.value.columns, [])
 content {
 column = try(columns.value.column, null)
 data_type = try(columns.value.data_type, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "exclude_objects" {
 for_each = sql_server_source_config.value.exclude_objects != null ? [sql_server_source_config.value.exclude_objects]: []
 content {
 dynamic "schemas" {
 for_each = exclude_objects.value.schemas
 content {
 schema = schemas.value.schema

 dynamic "tables" {
 for_each = try(schemas.value.tables, [])
 content {
 table = tables.value.table

 dynamic "columns" {
 for_each = try(tables.value.columns, [])
 content {
 column = try(columns.value.column, null)
 data_type = try(columns.value.data_type, null)
 }
 }
 }
 }
 }
 }
 }
 }
 }
 }
 }

 # ──────────────────────────────────────────────────────────────────────────────────
 # destination_config — required, exactly one destination shape (validated in variables.tf)
 # ──────────────────────────────────────────────────────────────────────────────────
 destination_config {
 destination_connection_profile = var.destination_config.destination_connection_profile

 dynamic "gcs_destination_config" {
 for_each = var.destination_config.gcs_destination_config != null ? [var.destination_config.gcs_destination_config]: []
 content {
 # No bucket argument exists here — the destination bucket comes entirely from the
 # gcs_profile-type connection profile referenced via destination_connection_profile.
 path = try(gcs_destination_config.value.path, null)
 file_rotation_mb = try(gcs_destination_config.value.file_rotation_mb, null)
 file_rotation_interval = try(gcs_destination_config.value.file_rotation_interval, null)

 dynamic "avro_file_format" {
 for_each = gcs_destination_config.value.avro_file_format ? [1]: []
 content {}
 }

 dynamic "json_file_format" {
 for_each = gcs_destination_config.value.json_file_format != null ? [gcs_destination_config.value.json_file_format]: []
 content {
 schema_file_format = try(json_file_format.value.schema_file_format, null)
 compression = try(json_file_format.value.compression, null)
 }
 }
 }
 }

 dynamic "bigquery_destination_config" {
 for_each = var.destination_config.bigquery_destination_config != null ? [var.destination_config.bigquery_destination_config]: []
 content {
 data_freshness = try(bigquery_destination_config.value.data_freshness, null)

 dynamic "single_target_dataset" {
 for_each = bigquery_destination_config.value.single_target_dataset != null ? [bigquery_destination_config.value.single_target_dataset]: []
 content {
 dataset_id = single_target_dataset.value.dataset_id
 }
 }

 dynamic "source_hierarchy_datasets" {
 for_each = bigquery_destination_config.value.source_hierarchy_datasets != null ? [bigquery_destination_config.value.source_hierarchy_datasets]: []
 content {
 project_id = try(source_hierarchy_datasets.value.project_id, null)

 dataset_template {
 dataset_id_prefix = try(source_hierarchy_datasets.value.dataset_template.dataset_id_prefix, null)
 # Independent, optional CMEK scoped to dynamically-created destination datasets —
 # never defaulted to a specific key, distinct from the stream-level
 # customer_managed_encryption_key above.
 kms_key_name = try(source_hierarchy_datasets.value.dataset_template.kms_key_name, null)
 location = source_hierarchy_datasets.value.dataset_template.location
 }
 }
 }

 dynamic "merge" {
 for_each = bigquery_destination_config.value.merge ? [1]: []
 content {}
 }

 dynamic "append_only" {
 for_each = bigquery_destination_config.value.append_only ? [1]: []
 content {}
 }

 dynamic "blmt_config" {
 for_each = bigquery_destination_config.value.blmt_config != null ? [bigquery_destination_config.value.blmt_config]: []
 content {
 bucket = blmt_config.value.bucket
 connection_name = blmt_config.value.connection_name
 file_format = blmt_config.value.file_format
 table_format = blmt_config.value.table_format
 root_path = try(blmt_config.value.root_path, null)
 }
 }
 }
 }
 }

 # ──────────────────────────────────────────────────────────────────────────────────
 # backfill_all / backfill_none — exactly one set, enforced in variables.tf
 # ──────────────────────────────────────────────────────────────────────────────────
 dynamic "backfill_all" {
 for_each = var.backfill_all != null ? [var.backfill_all]: []
 content {
 dynamic "mysql_excluded_objects" {
 for_each = backfill_all.value.mysql_excluded_objects != null ? [backfill_all.value.mysql_excluded_objects]: []
 content {
 dynamic "mysql_databases" {
 for_each = mysql_excluded_objects.value.mysql_databases
 content {
 database = mysql_databases.value.database

 dynamic "mysql_tables" {
 for_each = try(mysql_databases.value.mysql_tables, [])
 content {
 table = mysql_tables.value.table

 dynamic "mysql_columns" {
 for_each = try(mysql_tables.value.mysql_columns, [])
 content {
 column = try(mysql_columns.value.column, null)
 data_type = try(mysql_columns.value.data_type, null)
 collation = try(mysql_columns.value.collation, null)
 primary_key = try(mysql_columns.value.primary_key, null)
 nullable = try(mysql_columns.value.nullable, null)
 ordinal_position = try(mysql_columns.value.ordinal_position, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "oracle_excluded_objects" {
 for_each = backfill_all.value.oracle_excluded_objects != null ? [backfill_all.value.oracle_excluded_objects]: []
 content {
 dynamic "oracle_schemas" {
 for_each = oracle_excluded_objects.value.oracle_schemas
 content {
 schema = oracle_schemas.value.schema

 dynamic "oracle_tables" {
 for_each = try(oracle_schemas.value.oracle_tables, [])
 content {
 table = oracle_tables.value.table

 dynamic "oracle_columns" {
 for_each = try(oracle_tables.value.oracle_columns, [])
 content {
 column = try(oracle_columns.value.column, null)
 data_type = try(oracle_columns.value.data_type, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "postgresql_excluded_objects" {
 for_each = backfill_all.value.postgresql_excluded_objects != null ? [backfill_all.value.postgresql_excluded_objects]: []
 content {
 dynamic "postgresql_schemas" {
 for_each = postgresql_excluded_objects.value.postgresql_schemas
 content {
 schema = postgresql_schemas.value.schema

 dynamic "postgresql_tables" {
 for_each = try(postgresql_schemas.value.postgresql_tables, [])
 content {
 table = postgresql_tables.value.table

 dynamic "postgresql_columns" {
 for_each = try(postgresql_tables.value.postgresql_columns, [])
 content {
 column = try(postgresql_columns.value.column, null)
 data_type = try(postgresql_columns.value.data_type, null)
 primary_key = try(postgresql_columns.value.primary_key, null)
 nullable = try(postgresql_columns.value.nullable, null)
 ordinal_position = try(postgresql_columns.value.ordinal_position, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "sql_server_excluded_objects" {
 for_each = backfill_all.value.sql_server_excluded_objects != null ? [backfill_all.value.sql_server_excluded_objects]: []
 content {
 dynamic "schemas" {
 for_each = sql_server_excluded_objects.value.schemas
 content {
 schema = schemas.value.schema

 dynamic "tables" {
 for_each = try(schemas.value.tables, [])
 content {
 table = tables.value.table

 dynamic "columns" {
 for_each = try(tables.value.columns, [])
 content {
 column = try(columns.value.column, null)
 data_type = try(columns.value.data_type, null)
 }
 }
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "backfill_none" {
 for_each = var.backfill_none ? [1]: []
 content {}
 }

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
