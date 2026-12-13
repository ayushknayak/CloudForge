# ☁️ CloudForge — Automated CI/CD Pipeline on AWS

**CloudForge** is a DevOps project that automates the build and deployment of a React application using AWS services. It implements a six-stage CI/CD pipeline with automated GitHub integration, staging deployment, manual production approval, serverless deployment automation, monitoring, and rollback.

**🌐 Live Website:** https://main.d2xu1p5xgrq5nk.amplifyapp.com/

**💻 GitHub Repository:** https://github.com/ayushknayak/CloudForge

**☁️ Cloud Platform:** Amazon Web Services (AWS)

**📍 Region:** Asia Pacific (Mumbai) — `ap-south-1`

---

## 1. Project Overview

CloudForge demonstrates how application deployments can be automated using Continuous Integration and Continuous Deployment (CI/CD).

Whenever a developer pushes code to the GitHub `main` branch, AWS CodePipeline automatically starts the deployment workflow.

The application is built using AWS CodeBuild, deployed to a staging S3 bucket, and held at a manual approval checkpoint. Once approved, the build is deployed to a production S3 bucket and published to AWS Amplify through an automated Lambda function.

Terraform manages the AWS infrastructure, while CloudWatch, EventBridge, and SNS support logging, monitoring, and failure notifications.

## 2. Problem Statement

Traditional application deployment often involves repetitive manual activities such as building applications, uploading files, configuring hosting services, and releasing updates.

These processes can result in:

- Increased deployment time and manual effort.
- Human errors during application releases.
- Lack of separation between staging and production.
- Insufficient control over production deployments.
- Difficulty troubleshooting deployment failures.
- Additional effort when restoring previous application versions.

**CloudForge addresses these problems through an automated deployment workflow with a controlled production approval process.**

## 3. Project Objectives

- Automatically trigger the CI/CD pipeline when code is pushed to GitHub.
- Build the React application using AWS CodeBuild.
- Maintain separate staging and production S3 buckets.
- Introduce manual approval before production deployment.
- Deploy approved application artifacts to production.
- Automate live website publication using AWS Lambda and Amplify.
- Host the application over HTTPS.
- Implement Git-based rollback and automatic redeployment.
- Monitor build and deployment executions through CloudWatch.
- Configure pipeline failure detection using EventBridge and SNS.
- Provision and manage infrastructure using Terraform.

---

## 4. System Architecture

The following diagram represents the complete CloudForge CI/CD architecture, including automated build and deployment, staging, manual approval, production hosting, infrastructure provisioning, and monitoring.

![CloudForge CI/CD Architecture](docs/image.png)

### 4.1 Architecture Components

| Component | Responsibility |
|---|---|
| Developer | Pushes application changes to GitHub |
| GitHub | Stores application source code |
| AWS CodeConnections | Connects GitHub with AWS CodePipeline |
| AWS CodePipeline | Orchestrates the deployment workflow |
| AWS CodeBuild | Builds the React application |
| Staging S3 | Stores application artifacts before approval |
| Manual Approval | Controls production release authorization |
| Production S3 | Stores approved deployment artifacts |
| AWS Lambda | Automates Amplify deployment |
| AWS Amplify | Hosts the public HTTPS website |
| Amazon CloudWatch | Stores execution logs |
| Amazon EventBridge | Detects pipeline failure events |
| Amazon SNS | Delivers email notifications |
| Terraform | Manages AWS infrastructure |

### 4.2 Six-Stage CI/CD Pipeline

| Stage | Action | Description |
|---|---|---|
| 1. Source | `GitHubSource` | Retrieves source code from GitHub |
| 2. Build | `BuildReactApp` | Builds the React application |
| 3. DeployStaging | `DeployToStaging` | Deploys the build to staging S3 |
| 4. ManualApproval | `ApproveProduction` | Requires approval before production |
| 5. DeployProduction | `DeployToProduction` | Deploys approved files to production S3 |
| 6. DeployAmplify | `PublishLiveWebsite` | Publishes the approved build using Lambda and Amplify |

### 4.3 Deployment Workflow

1. A developer pushes a commit to the GitHub `main` branch.
2. AWS CodeConnections automatically triggers CodePipeline.
3. AWS CodeBuild installs dependencies and creates a production build using Vite.
4. The generated build files are packaged as deployment artifacts.
5. CodePipeline deploys the artifacts to the staging S3 bucket.
6. The pipeline pauses at the manual approval checkpoint.
7. After approval, the same build artifact is deployed to the production S3 bucket.
8. AWS Lambda retrieves the approved artifact and initiates deployment through Amplify.
9. AWS Amplify publishes the application to the public HTTPS website.

If the release is rejected at the approval checkpoint, production deployment does not proceed.

---

## 5. Technology Stack

| Category | Technology |
|---|---|
| Frontend | React, Vite, JavaScript |
| Version Control | Git and GitHub |
| CI/CD Orchestration | AWS CodePipeline |
| Source Integration | AWS CodeConnections |
| Build Automation | AWS CodeBuild |
| Artifact Storage | Amazon S3 |
| Production Approval | AWS CodePipeline Manual Approval |
| Deployment Automation | AWS Lambda, Python |
| Public Hosting | AWS Amplify |
| Logging | Amazon CloudWatch |
| Event Monitoring | Amazon EventBridge |
| Notifications | Amazon SNS |
| Infrastructure as Code | Terraform |
| Development Tools | VS Code, PowerShell, AWS CLI |

---

## 6. Repository Structure

```text
cloudforge-uc11/
├── docs/
│   └── image.png              # Architecture diagram
├── lambda/                    # Lambda deployment automation
├── public/                    # Static application assets
├── scripts/                   # Build preparation utilities
├── src/                       # React application source code
├── terraform/                 # AWS infrastructure configuration
├── .gitignore                 # Git exclusion rules
├── buildspec.yml              # CodeBuild instructions
├── eslint.config.js           # ESLint configuration
├── index.html                 # Application entry point
├── package.json               # Dependencies and scripts
├── package-lock.json          # Dependency lock file
├── vite.config.js             # Vite configuration
└── README.md                  # Project documentation
```

---

## 7. CI/CD Implementation

### 7.1 Automatic Pipeline Trigger

GitHub is connected to AWS CodePipeline through AWS CodeConnections.

When a commit is pushed to the `main` branch, the pipeline starts automatically through a webhook trigger.

### 7.2 Build Automation

AWS CodeBuild executes the build instructions defined in `buildspec.yml`.

The build process installs dependencies, runs the Vite production build, and prepares deployment files in the `dist-amplify` directory.

The build verifies that the prepared output contains `index.html` before packaging the deployment artifact.

### 7.3 Staging Deployment

After the build succeeds, the application artifacts are deployed to the staging S3 bucket:

`cloudforge-staging-276947488518-ap-south-1`

This bucket is private and used to store the application files before production approval.

### 7.4 Manual Approval

The pipeline includes a manual approval action named `ApproveProduction`.

This checkpoint ensures that a release cannot proceed to production without explicit approval.

### 7.5 Production Deployment

After approval, the deployment artifact is uploaded to the production S3 bucket:

`cloudforge-production-276947488518-ap-south-1`

The staging and production deployments use the same approved build artifact.

### 7.6 Lambda Deployment Automation

The Lambda function `cloudforge-deploy-amplify` automates the final deployment.

It performs the following tasks:

1. Receives the deployment request from CodePipeline.
2. Retrieves the approved build artifact.
3. Creates an Amplify deployment.
4. Uploads the deployment package.
5. Starts the Amplify deployment job.
6. Monitors the deployment result.
7. Reports success or failure to CodePipeline.

### 7.7 AWS Amplify Hosting

AWS Amplify provides public HTTPS hosting for the React application.

**Live Application:** https://main.d2xu1p5xgrq5nk.amplifyapp.com/

The deployed website was verified to return HTTP status `200`.

---

## 8. Rollback Strategy

CloudForge supports rollback through Git revert and automated redeployment.

If a release introduces an issue, the problematic commit can be reverted:

```bash
git revert <commit-id>
git push origin main
```

The revert creates a new commit that restores the previous application state.

Pushing this commit automatically triggers CodePipeline, allowing the restored version to pass through the normal deployment and approval workflow.

### Rollback Demonstration

| Commit | Description | Pipeline Result |
|---|---|---|
| `b202061` | Temporary Version 2 release | Succeeded |
| `9646554` | Reverted Version 2 | Succeeded |
| `3af4d8f` | Subsequent infrastructure update | Succeeded |

**Note:** This project implements Git-based rollback rather than native CodePipeline V2 stage rollback.

---

## 9. Monitoring and Alerting

### 9.1 Amazon CloudWatch

CloudWatch maintains build and deployment execution logs.

The configured log groups are:

```text
/aws/codebuild/cloudforge-build
/aws/lambda/cloudforge-deploy-amplify
```

Both log groups were verified with a three-day retention period.

### 9.2 Amazon EventBridge

The EventBridge rule `cloudforge-pipeline-failed` monitors failed executions of the CloudForge pipeline.

When a matching CodePipeline execution failure event occurs, the rule is configured to forward the event to SNS.

### 9.3 Amazon SNS

The SNS topic `cloudforge-pipeline-alerts` provides email notifications for matching pipeline failure events.

A direct SNS test notification was successfully received.

**Testing limitation:** EventBridge event-pattern matching and SNS delivery were verified separately. An end-to-end failure notification test was successfully performed by intentionally introducing an invalid React import. The resulting CodeBuild failure caused CodePipeline to enter the FAILED state, and an SNS email notification was received.

---

## 10. Infrastructure as Code

Terraform manages the main AWS infrastructure resources, including:

- AWS CodePipeline and CodeBuild.
- IAM roles and policies.
- S3 buckets and access controls.
- S3 encryption and versioning.
- Lambda deployment automation.
- CloudWatch log groups.
- EventBridge monitoring.
- SNS notifications.
- Planned CloudFront resources.

### Terraform Commands

Initialize Terraform:

```bash
cd terraform
terraform init
```

Validate the configuration:

```bash
terraform validate
```

Review infrastructure changes:

```bash
terraform plan
```

### Terraform Verification

The configuration passed Terraform validation.

The final infrastructure plan reported:

```text
Plan: 4 to add, 0 to change, 0 to destroy.
```

The four pending resources were:

- CloudFront distribution for staging.
- CloudFront distribution for production.
- Staging S3 bucket policy for CloudFront.
- Production S3 bucket policy for CloudFront.

CloudFront distributions were not provisioned because of AWS account verification restrictions. AWS Amplify was used for public HTTPS hosting instead.

Terraform state files, credentials, local variable files, and generated Lambda packages are excluded from version control.

---

## 11. Testing and Verification

The CloudForge implementation was tested using AWS CLI commands, pipeline execution history, deployment records, and HTTP verification.

| Test Case | Result |
|---|---|
| GitHub push automatically triggers CodePipeline | ✅ Passed |
| All six pipeline stages execute successfully | ✅ Passed |
| CodeBuild completes the React production build | ✅ Passed |
| Build artifacts are generated | ✅ Passed |
| Staging S3 receives application files | ✅ Passed |
| Manual approval gate functions | ✅ Passed |
| Production S3 receives approved artifacts | ✅ Passed |
| Staging and production SHA-256 hashes match | ✅ Passed |
| S3 public access settings are configured | ✅ Passed |
| S3 encryption and versioning are configured | ✅ Passed |
| Lambda-driven Amplify deployment succeeds | ✅ Passed |
| Amplify deployment job succeeds | ✅ Passed |
| Live website returns HTTP 200 | ✅ Passed |
| Git-based rollback triggers successful redeployment | ✅ Passed |
| CloudWatch log groups are configured | ✅ Passed |
| EventBridge failure rule is enabled | ✅ Passed |
| SNS test notification is received | ✅ Passed |
| Actual pipeline failure triggers automatic email | ⏳ Not tested |
| CloudFront distributions are deployed | ⚠️ Not completed |

### Verified AWS Resources

| Resource | Identifier |
|---|---|
| AWS CodePipeline | `cloudforge-pipeline` |
| AWS CodeBuild | `cloudforge-build` |
| AWS Lambda | `cloudforge-deploy-amplify` |
| AWS Amplify App ID | `d2xu1p5xgrq5nk` |
| Verified Amplify Deployment | Job 10 — SUCCEED |
| Verified Git Commit | `3af4d8f` |
| AWS Region | `ap-south-1` |

---

### Automated Dependency Security Scanning

AWS CodeBuild runs `npm audit --audit-level=high` during the `pre_build` phase before building the React application.

- Dependencies are checked for known high and critical vulnerabilities.
- Builds fail when the audit detects vulnerabilities at or above the configured severity threshold.
- A successful AWS CodeBuild execution verified the scan.
- **Audit result:** 194 dependencies audited, 0 known vulnerabilities reported.

## 12. Known Limitations

**CloudFront provisioning:** CloudFront distributions could not be created because of AWS account verification restrictions. AWS Amplify provides public HTTPS hosting instead.

**Staging website:** The staging S3 bucket is private. A separate browser-accessible staging website has not been implemented.

**Failure notification testing:** The EventBridge rule and SNS notification system were tested independently, but the complete pipeline failure-to-email notification workflow has been successfully tested.

**Terraform reproducibility:** Lambda ZIP packaging is not fully automated for a fresh Terraform checkout.

**Rollback:** Git revert and redeployment are implemented, but native CodePipeline V2 rollback is not.

**Automated tests:** The production build is validated, but dedicated automated unit and integration tests have not yet been added.

---

## 13. Future Enhancements

- Deploy CloudFront distributions after resolving AWS account restrictions.
- Create a dedicated browser-accessible staging environment.
- Add automated unit and integration testing.
- Test automatic notifications using a controlled pipeline failure.
- Automate Lambda package creation during Terraform provisioning.
- Integrate security scanning into the CI/CD pipeline.
- Use least-privilege IAM identities for operational activities.
- Add deployment metrics and improved observability.

---

## 14. Conclusion

CloudForge demonstrates a practical CI/CD implementation using AWS.

The project automates source integration, builds, staging deployment, and production publication while maintaining a manual approval checkpoint for release control.

By combining AWS CodePipeline, CodeBuild, Amazon S3, Lambda, Amplify, CloudWatch, EventBridge, SNS, and Terraform, CloudForge demonstrates key DevOps concepts including **continuous integration, controlled deployment, infrastructure as code, monitoring, and Git-based rollback**.