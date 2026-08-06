# Workpay Application Deployment Assessment

This repository contains the containerized Node.js application, infrastructure configuration, and CI/CD pipeline for deploying the service to Google Cloud Platform (GCP).

## Architecture Overview
* **Application**: Node.js / Express SPA
* **Compute**: Google Cloud Run (`workpay-app-service`)
* **Database**: Cloud SQL (PostgreSQL 15) connected via Unix Domain Sockets (`/cloudsql/...`)
* **Artifact Management**: Google Artifact Registry (`workpay-repo`)
* **CI/CD Pipeline**: Cloud Build trigger on `main` branch push

---

## Deliverables & Testing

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
### 3. Authentication & Access Verification
```
The Cloud Run service is deployed securely with --no-allow-unauthenticated. Cloud Run Invoker role access has been granted to vm@myworkpay.com and daniel.anim@myworkpay.com.

* Anonymous Request (Fails):
curl -i [https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db](https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db)
# Output: HTTP/2 403 Forbidden
<img width="2506" height="700" alt="image" src="https://github.com/user-attachments/assets/213c4331-5748-41a1-aff6-01ef18d6e26a" />


* Authenticated Request (Succeeds):
curl -i -H "Authorization: Bearer $(gcloud auth print-identity-token)" [https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db](https://workpay-app-service-m7qzhddxtq-el.a.run.app/health/db)
# Output: HTTP/2 200 OK
{"status":"healthy","database":"connected","timestamp":"2026-08-06T17:18:34.508Z"}%
<img width="2606" height="694" alt="image" src="https://github.com/user-attachments/assets/61a74031-818c-45d3-a425-729b2547ff84" />

```
### 4. Setup & CI/CD Pipeline
```
* Every push to the main branch triggers Cloud Build, which performs the following steps:

* Builds the Docker container image tagged with both $COMMIT_SHA and latest.

* Pushes the images to Artifact Registry.

* Deploys the updated image revision to Cloud Run with environment variables set for Cloud SQL Unix socket connectivity.
```
### 5. Database Connection Method
```
The application connects to Cloud SQL via Unix Domain Sockets (/cloudsql/project-fbc7414d-d935-4907-9cb:asia-south1:workpay-postgres-db). This eliminates TCP overhead and avoids public internet database exposure.
