terraform {
  backend "gcs" {
    bucket = "tf_state_workpay"
    prefix = "terraform/state"
  }
}