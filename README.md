# 🚀 AWS ECS Fargate Nginx Demo

This project demonstrates how to package an Nginx web server into a Docker image, push it to **Amazon ECR**, and run it on **ECS Fargate** with a public IP accessible over HTTP.

---

## 📂 Files in this repo
- `Dockerfile` – builds a simple Nginx container serving `index.html`  
- `index.html` – static test page  
- `task-def.json` – ECS task definition used to register the task via AWS CLI  
- `README.md` – this guide  

---

## 🛠️ Prerequisites
- AWS account with credits(money)  
- AWS CLI installed & configured (`aws configure`)  
- Docker installed locally  
- IAM role `ecsTaskExecutionRole` with the managed policy:  
  - `AmazonECSTaskExecutionRolePolicy`

---

## 🔹 Steps

### 1. Build and test locally
```bash
docker build -t my-nginx .
docker run -d -p 8080:80 my-nginx
curl http://localhost:8080
```

---

### 2. Create ECR repo and push image
```bash
aws ecr create-repository --repository-name dev/my-nginx

aws ecr get-login-password --region eu-central-1 \
  | docker login --username AWS --password-stdin <account-id>.dkr.ecr.eu-central-1.amazonaws.com

docker tag my-nginx:latest <account-id>.dkr.ecr.eu-central-1.amazonaws.com/dev/my-nginx:latest
docker push <account-id>.dkr.ecr.eu-central-1.amazonaws.com/dev/my-nginx:latest
```

---

### 3. Register ECS Task Definition
Edit `task-def.json` if needed, then register:
```bash
aws ecs register-task-definition \
  --cli-input-json file://task-def.json \
  --query "taskDefinition.taskDefinitionArn" \
  --output text
```

Check:
```bash
aws ecs list-task-definitions
```

---

### 4. Create ECS Cluster
```bash
aws ecs create-cluster --cluster-name dev-cluster
```

---

### 5. Create Security Group
- Inbound: allow HTTP (80) from 0.0.0.0/0  
- Outbound: allow all traffic (default, simplest)  

Save the SG ID, e.g. `sg-0xxxxxxxxxxxxxxxx`.

---

### 6. Run Task
```bash
aws ecs run-task \
  --cluster dev-cluster \
  --launch-type FARGATE \
  --task-definition my-nginx-task:<rev> \
  --network-configuration "awsvpcConfiguration={subnets=[<subnet-id>],securityGroups=[<sg-id>],assignPublicIp=ENABLED}" \
  --query "tasks[0].taskArn" \
  --output text
```

---

### 7. Get Public IP
First get ENI:
```bash
aws ecs describe-tasks \
  --cluster dev-cluster \
  --tasks <task-arn> \
  --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" \
  --output text
```

Check status of task:
```bash
aws ecs describe-tasks \
  --cluster dev-cluster \
  --tasks <task arn> \
  --query "tasks[0].lastStatus" \
  --output text
```

Then get Public IP:
```bash
aws ec2 describe-network-interfaces \
  --network-interface-ids <eni-id> \
  --query "NetworkInterfaces[0].Association.PublicIp" \
  --output text
```

Visit in browser:
```
http://<public-ip>
```

---

### 8. Cleanup
Stop tasks:
```bash
aws ecs list-tasks --cluster dev-cluster
aws ecs stop-task --cluster dev-cluster --task <task-arn>
```

Deregister old revisions:
```bash
aws ecs deregister-task-definition --task-definition my-nginx-task:<rev>
```

---

## ✅ Result
You’ll see your Nginx page served from a container running on **AWS ECS Fargate**, fully deployed via AWS CLI + Docker + ECR.
