variable "project_id" {
  type        = string
  default     = "project-fbc7414d-d935-4907-9cb"
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  default     = "asia-south1" # Updated to Mumbai, India
  description = "GCP Region for all resources"
}

variable "artifact_repository_name" {
  type        = string
  default     = "workpay-repo"
  description = "Name of the Artifact Registry Docker repository"
}

variable "db_user" {
  type        = string
  default     = "workpay_user"
  description = "PostgreSQL database user name"
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "PostgreSQL database user password"
}

variable "interviewer_emails" {
  type        = list(string)
  description = "List of interviewer emails for Cloud Run Invoker access"
}