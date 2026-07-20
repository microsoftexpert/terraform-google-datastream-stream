# Basic example — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the `google` provider (ADC, WIF, or a
# service-account key per our authentication model); this example intentionally omits a
# `provider "google" {}` block for the same reason the module itself omits one.
#
# The sibling terraform-google-datastream-connection-profile module has not yet been authored as
# runnable .tf files in this same scaffolding batch (only its own initial scaffold exists
# as of this authoring session) — this example therefore supplies the source/destination
# connection profile ids as literal strings, in the confirmed id format
# (projects/{project}/locations/{location}/connectionProfiles/{name}), rather than referencing a
# sibling module block that does not yet exist. See README 🏗️ End-to-end composition for how a
# real composition wires two actual terraform-google-datastream-connection-profile instances in.

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

module "orders_cdc_stream" {
 source = "git::https://github.com/microsoftexpert/terraform-google-datastream-stream.git?ref=v1.0.0"

 display_name = "orders-mysql-to-gcs"
 stream_id = "orders-mysql-to-gcs"
 location = "us-east1"

 source_config = {
 source_connection_profile = "projects/casey-prod-datastream/locations/us-east1/connectionProfiles/orders-mysql-source"
 mysql_source_config = {
 include_objects = {
 mysql_databases = [
 { database = "orders_db" }
 ]
 }
 }
 }

 destination_config = {
 destination_connection_profile = "projects/casey-prod-datastream/locations/us-east1/connectionProfiles/orders-gcs-destination"
 gcs_destination_config = {
 path = "cdc/orders/"
 avro_file_format = true
 }
 }

 # A deliberate choice, not a default — see backfill_all/backfill_none in README Design Principles.
 backfill_none = true
}

output "stream_id" {
 value = module.orders_cdc_stream.id
}

output "stream_state" {
 value = module.orders_cdc_stream.state
}
