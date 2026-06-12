# CI/CD Pipeline: GitHub → Jenkins → Docker Hub → AWS EC2

A production-ready CI/CD pipeline that automatically builds, tests, packages, and deploys a Node.js app whenever you push to GitHub.

## Pipeline Flow

```
GitHub Push
    │
    ▼
Jenkins (Webhook triggered)
    │
    ├── 1. Checkout code
    ├── 2. npm install + npm test
    ├── 3. Docker build (tagged with build number)
    ├── 4. Docker push → Docker Hub
    └── 5. SSH into EC2 → docker pull + docker run
            │
            ▼
        App live on EC2 :3000
```

---

## Project Structure

```
cicd-demo-app/
├── app/
│   ├── index.js          # Express app
│   ├── index.test.js     # Jest tests
│   └── package.json
├── scripts/
│   └── ec2-setup.sh      # One-time EC2 setup script
├── Dockerfile            # Multi-stage Docker build
├── Jenkinsfile           # Declarative pipeline
├── docker-compose.yml    # Local development
└── README.md
```

---

## Prerequisites

| Tool | Where |
|------|-------|
| Jenkins server | EC2, VM, or local |
| Docker Hub account | hub.docker.com |
| AWS EC2 instance | Ubuntu 22.04 LTS |
| GitHub repo | Push this project |

---

## Setup Guide

### Step 1 — Prepare EC2

Launch an Ubuntu 22.04 EC2 instance. Open **port 3000** (and port 22 for SSH) in the Security Group.

Then run the setup script from your local machine:

```bash
ssh ubuntu@<EC2-IP> 'bash -s' < scripts/ec2-setup.sh
```

### Step 2 — Configure Jenkins

Install these Jenkins plugins:
- **Git** (checkout from GitHub)
- **Docker Pipeline**
- **SSH Agent**

Add credentials in **Jenkins → Manage Jenkins → Credentials**:

| Credential ID | Type | Value |
|---|---|---|
| `dockerhub-credentials` | Username/Password | Docker Hub login |
| `ec2-ssh-key` | SSH private key | Your EC2 `.pem` file |

### Step 3 — Update Jenkinsfile

Edit the top of `Jenkinsfile` with your values:

```groovy
DOCKERHUB_REPO = "your-dockerhub-username/cicd-demo-app"
EC2_HOST       = "your-ec2-public-ip"
EC2_USER       = "ubuntu"
```

### Step 4 — Create Jenkins Pipeline Job

1. New Item → **Pipeline**
2. Under **Pipeline** → **Definition**: select *Pipeline script from SCM*
3. SCM: **Git** → your GitHub repo URL
4. Script Path: `Jenkinsfile`
5. Save

### Step 5 — Add GitHub Webhook

In your GitHub repo → **Settings → Webhooks → Add webhook**:

```
Payload URL:   http://<JENKINS-IP>:8080/github-webhook/
Content type:  application/json
Events:        Just the push event
```

---

## Running Locally

```bash
# With Docker Compose
docker-compose up --build

# Without Docker
cd app && npm install && npm start
```

Visit: http://localhost:3000

---

## API Endpoints

| Endpoint | Response |
|----------|----------|
| `GET /` | App info + version + timestamp |
| `GET /health` | `{ "status": "healthy" }` |

---

## How the Pipeline Works

1. **Push to GitHub** → webhook fires → Jenkins job triggers
2. **Test stage** — `npm test` runs Jest; pipeline fails fast if tests fail
3. **Docker Build** — image tagged as `repo:BUILD_NUMBER` and `repo:latest`
4. **Docker Push** — both tags pushed to Docker Hub
5. **Deploy** — Jenkins SSHes into EC2, pulls `latest`, stops old container, starts new one
6. **Health Check** — curls `/health` endpoint to confirm deployment succeeded

---

## Troubleshooting

**Jenkins can't SSH to EC2**
- Confirm port 22 is open in EC2 Security Group
- Confirm the credential ID in Jenkinsfile matches Jenkins credentials exactly

**Docker push fails**
- Verify Docker Hub username/password in Jenkins credentials
- Check `DOCKERHUB_REPO` format: `username/repo-name`

**App not accessible on EC2**
- Confirm port 3000 is open in EC2 Security Group inbound rules
- Run `docker ps` on EC2 to verify container is running
