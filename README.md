# Workpay Application Deployment Assessment

This repository contains the containerized Node.js application, infrastructure configuration, and CI/CD pipeline for deploying the service to Google Cloud Platform (GCP).

---
## 🏗️ Architecture Overview

| Component | Technology / Detail | Instance / Identifier |
| :--- | :--- | :--- |
| **Application** | Node.js / Express SPA | `workday-assessment` |
| **Compute** | Google Cloud Run | `workpay-app-service` |
| **Database** | Cloud SQL (PostgreSQL 15) | `workpay-postgres-db` |
| **Container Registry** | Google Artifact Registry | `workpay-repo` |
| **CI/CD Pipeline** | Google Cloud Build (`cloudbuild.yaml`) | `github-main-trigger` |
| **Infrastructure as Code** | Terraform | Manages Artifact Registry, Cloud SQL, DB User & Password, and Cloud Run |
| **State Management** | Google Cloud Storage (GCS) | Terraform state files stored securely in a remote GCS bucket |
---

## 🚀 Deliverables & Testing

### 1. Cloud Run URL
`https://workpay-app-service-m7qzhddxtq-el.a.run.app`

### 2. Database Health Endpoint Response
```json
{
  "status": "healthy",
  "database": "connected",
  "timestamp": "2026-08-06T13:01:04.334Z"
}
```

`
### 3. 🔐 Authentication & Access Verification

The Cloud Run service is deployed securely with --no-allow-unauthenticated. Cloud Run Invoker role access has been granted to vm@myworkpay.com and daniel.anim@myworkpay.com.

* Anonymous Request (Fails):
curl -i [https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db](https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db)
# Output: HTTP/2 403 Forbidden
<img width="1253" height="350" alt="Screenshot 2026-08-06 at 10 51 26 PM" src="https://github.com/user-attachments/assets/16da9cec-d4a9-4e91-99b3-fd9789cb5d2d" />


* Authenticated Request (Succeeds):
curl -i -H "Authorization: Bearer $(gcloud auth print-identity-token)" [https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db](https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db)
# Output: HTTP/2 200 OK
{"status":"healthy","database":"connected","timestamp":"2026-08-06T17:18:34.508Z"}%
<img width="1303" height="347" alt="Screenshot 2026-08-06 at 10 49 41 PM" src="https://github.com/user-attachments/assets/2e114a28-7227-4e5c-9dc5-349fd74651c5" />

`

### 4. Setup & CI/CD Pipeline
```
* Every push to the main branch triggers Cloud Build, which performs the following steps:

* Builds the Docker container image tagged with both $COMMIT_SHA and latest.

* Pushes the images to Artifact Registry.

* Deploys the updated image revision to Cloud Run with environment variables set for Cloud SQL Unix socket connectivity.
```
### 5. 🗄️ Database Connection Method
```
The application connects to Cloud SQL via Unix Domain Sockets (/cloudsql/project-fbc7414d-d935-4907-9cb:asia-south1:workpay-postgres-db). This eliminates TCP overhead and avoids public internet database exposure.
