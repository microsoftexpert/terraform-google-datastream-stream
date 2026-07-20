########################################################################################
# terraform-google-datastream-stream — outputs.tf
#
# id first, then `state` IN PLACE OF self_link (confirmed absent from this resource's live
# schema — only id/name/state/terraform_labels/effective_labels are computed), then name.
# Nothing secret is emitted; credentials live entirely on the referenced connection profiles,
# never on the stream itself, and customer_managed_encryption_key is a reference string, never
# echoed back as a value distinct from the input.
########################################################################################

output "id" {
 description = "The stream's Terraform-internal resource id, format `projects/{{project}}/locations/{{location}}/streams/{{stream_id}}`."
 value = google_datastream_stream.this.id
}

output "state" {
 description = <<-EOT
 The API-reported actual state of the stream (e.g. `RUNNING`, `PAUSED`, `FAILED`,
 `NOT_STARTED`, `MAINTENANCE`) — this resource has NO `self_link` attribute (confirmed absent
 from the live schema), so `state` takes the house id-then-self_link output slot instead.

 Distinct from `var.desired_state` (what the caller asked for): this output reflects what
 Datastream actually reports, and the two CAN diverge — most notably, a stream created with
 `desired_state = "RUNNING"` can still report `state = "FAILED"` if the source-engine-mismatch
 gotcha documented in README Troubleshooting occurs. Re-run `terraform apply`/`refresh` to
 pick up a changed `state` value; Terraform does not poll this resource continuously.
 EOT
 value = google_datastream_stream.this.state
}

output "name" {
 description = "The stream's fully-qualified name, as reported by the API (google_datastream_stream.this.name)."
 value = google_datastream_stream.this.name
}
