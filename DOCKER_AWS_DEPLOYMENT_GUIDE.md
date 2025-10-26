# Spring Boot Dockerization and AWS Container Deployment Guide

## Overview
This guide covers dockerizing Spring Boot applications and deploying them on AWS using various container orchestration services.

---

## Part 1: Dockerizing Spring Boot Application

### Why Dockerize Spring Boot?
- **Consistency** across environments (dev, qa, prod)
- **Portable** deployments
- **Scalability** with container orchestration
- **Resource efficiency** and isolation
- **Easy rollbacks** and versioning

### Step 1: Create Dockerfile

#### Option A: Basic Dockerfile
```dockerfile
FROM openjdk:17-jre-slim

# Set working directory
WORKDIR /app

# Copy JAR file
COPY target/*.jar app.jar

# Expose port
EXPOSE 8080

# Run application
ENTRYPOINT ["java", "-jar", "app.jar"]
```

#### Option B: Multi-stage Dockerfile (Recommended)
```dockerfile
# Build stage
FROM maven:3.9.5-openjdk-17 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN mvn clean package -DskipTests

# Runtime stage
FROM openjdk:17-jre-slim
WORKDIR /app

# Create non-root user for security
RUN addgroup --system spring && adduser --system spring --ingroup spring
USER spring:spring

# Copy JAR from build stage
COPY --from=build /app/target/*.jar app.jar

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8080/actuator/health || exit 1

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
```

#### Option C: Optimized Dockerfile with Layers
```dockerfile
FROM openjdk:17-jre-slim

# Install curl for health checks
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Create user
RUN addgroup --system spring && adduser --system spring --ingroup spring

# Copy dependencies first (for better caching)
COPY target/dependency/ ./lib/

# Copy application JAR
COPY target/*.jar app.jar

# Set ownership
RUN chown -R spring:spring /app
USER spring:spring

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=60s --retries=3 \
  CMD curl -f http://localhost:8080/actuator/health || exit 1

EXPOSE 8080

# JVM optimization for containers
ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0"

ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
```

### Step 2: Create .dockerignore
```dockerignore
.git
.gitignore
README.md
Dockerfile
.dockerignore
target/
!target/*.jar
.mvn/
mvnw
mvnw.cmd
```

### Step 3: Build and Test Docker Image
```bash
# Build Docker image
docker build -t spring-boot-app:latest .

# Run container locally
docker run -p 8080:8080 spring-boot-app:latest

# Test application
curl http://localhost:8080/actuator/health

# View container logs
docker logs <container-id>

# Stop container
docker stop <container-id>
```

### Step 4: Create docker-compose.yml for Local Development
```yaml
version: '3.8'

services:
  app:
    build: .
    ports:
      - "8080:8080"
    environment:
      - SPRING_PROFILES_ACTIVE=dev
      - DATABASE_URL=jdbc:mysql://db:3306/springboot
      - DATABASE_USERNAME=root
      - DATABASE_PASSWORD=password
    depends_on:
      - db
    networks:
      - spring-network

  db:
    image: mysql:8.0
    environment:
      - MYSQL_ROOT_PASSWORD=password
      - MYSQL_DATABASE=springboot
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql
    networks:
      - spring-network

volumes:
  mysql_data:

networks:
  spring-network:
    driver: bridge
```

---

## Part 2: AWS Container Deployment Options

## Option 1: Amazon ECS (Elastic Container Service) 🏆 **Most Popular**

### Why ECS?
- **AWS Native** container orchestration
- **Fargate** for serverless containers
- **Auto-scaling** based on metrics
- **Service discovery** and load balancing
- **Integration** with AWS services

### ECS with Fargate (Serverless)

#### Step 1: Push Image to Amazon ECR
```bash
# Create ECR repository
aws ecr create-repository \
    --repository-name spring-boot-app \
    --region us-east-1

# Get login token
aws ecr get-login-password --region us-east-1 | \
docker login --username AWS --password-stdin \
123456789012.dkr.ecr.us-east-1.amazonaws.com

# Tag image
docker tag spring-boot-app:latest \
123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest

# Push image
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest
```

#### Step 2: Create Task Definition
```json
{
  "family": "spring-boot-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "512",
  "memory": "1024",
  "executionRoleArn": "arn:aws:iam::123456789012:role/ecsTaskExecutionRole",
  "taskRoleArn": "arn:aws:iam::123456789012:role/ecsTaskRole",
  "containerDefinitions": [
    {
      "name": "spring-boot-container",
      "image": "123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest",
      "portMappings": [
        {
          "containerPort": 8080,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {
          "name": "SPRING_PROFILES_ACTIVE",
          "value": "prod"
        },
        {
          "name": "SERVER_PORT",
          "value": "8080"
        }
      ],
      "secrets": [
        {
          "name": "DATABASE_PASSWORD",
          "valueFrom": "arn:aws:secretsmanager:us-east-1:123456789012:secret:spring-boot/db-password"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/spring-boot-task",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        }
      },
      "healthCheck": {
        "command": [
          "CMD-SHELL",
          "curl -f http://localhost:8080/actuator/health || exit 1"
        ],
        "interval": 30,
        "timeout": 5,
        "retries": 3,
        "startPeriod": 60
      }
    }
  ]
}
```

#### Step 3: Create ECS Cluster and Service
```bash
# Create ECS cluster
aws ecs create-cluster \
    --cluster-name spring-boot-cluster \
    --capacity-providers FARGATE \
    --default-capacity-provider-strategy capacityProvider=FARGATE,weight=1

# Register task definition
aws ecs register-task-definition \
    --cli-input-json file://task-definition.json

# Create service
aws ecs create-service \
    --cluster spring-boot-cluster \
    --service-name spring-boot-service \
    --task-definition spring-boot-task:1 \
    --desired-count 2 \
    --launch-type FARGATE \
    --platform-version LATEST \
    --network-configuration "awsvpcConfiguration={subnets=[subnet-12345,subnet-67890],securityGroups=[sg-12345],assignPublicIp=ENABLED}" \
    --load-balancers targetGroupArn=arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/spring-boot-tg/1234567890123456,containerName=spring-boot-container,containerPort=8080
```

### ECS with EC2 (Cost-Effective)

#### Step 1: Create ECS-Optimized EC2 Instances
```bash
# Launch ECS-optimized instance
aws ec2 run-instances \
    --image-id ami-0a1c0f0c2e1c0f0c2 \
    --count 2 \
    --instance-type t3.medium \
    --key-name your-key-pair \
    --security-group-ids sg-12345 \
    --subnet-id subnet-12345 \
    --iam-instance-profile Name=ecsInstanceRole \
    --user-data file://user-data.sh
```

#### Step 2: User Data Script for ECS Agent
```bash
#!/bin/bash
echo ECS_CLUSTER=spring-boot-cluster >> /etc/ecs/ecs.config
echo ECS_BACKEND_HOST= >> /etc/ecs/ecs.config
```

---

## Option 2: Amazon EKS (Elastic Kubernetes Service) 🚀 **Enterprise Grade**

### Why EKS?
- **Standard Kubernetes** API
- **Multi-cloud portability**
- **Advanced orchestration** features
- **Ecosystem compatibility**
- **Complex workload support**

### Step 1: Create EKS Cluster
```bash
# Install eksctl
curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp
sudo mv /tmp/eksctl /usr/local/bin

# Create EKS cluster
eksctl create cluster \
    --name spring-boot-cluster \
    --version 1.28 \
    --region us-east-1 \
    --nodegroup-name spring-boot-nodes \
    --node-type t3.medium \
    --nodes 2 \
    --nodes-min 1 \
    --nodes-max 4 \
    --managed
```

### Step 2: Create Kubernetes Deployment
```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: spring-boot-app
  labels:
    app: spring-boot-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: spring-boot-app
  template:
    metadata:
      labels:
        app: spring-boot-app
    spec:
      containers:
      - name: spring-boot-container
        image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest
        ports:
        - containerPort: 8080
        env:
        - name: SPRING_PROFILES_ACTIVE
          value: "prod"
        - name: DATABASE_PASSWORD
          valueFrom:
            secretKeyRef:
              name: db-secret
              key: password
        resources:
          requests:
            memory: "512Mi"
            cpu: "250m"
          limits:
            memory: "1Gi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /actuator/health
            port: 8080
          initialDelaySeconds: 60
          periodSeconds: 30
        readinessProbe:
          httpGet:
            path: /actuator/health/readiness
            port: 8080
          initialDelaySeconds: 30
          periodSeconds: 10
---
apiVersion: v1
kind: Service
metadata:
  name: spring-boot-service
spec:
  selector:
    app: spring-boot-app
  ports:
  - protocol: TCP
    port: 80
    targetPort: 8080
  type: LoadBalancer
```

### Step 3: Deploy to EKS
```bash
# Apply deployment
kubectl apply -f deployment.yaml

# Check deployment status
kubectl get deployments
kubectl get pods
kubectl get services

# Get load balancer URL
kubectl get service spring-boot-service
```

---

## Option 3: AWS App Runner 🎯 **Simplest Container Deployment**

### Why App Runner?
- **Simplest** container deployment
- **Automatic scaling** from zero
- **Built-in CI/CD** from source
- **Pay-per-use** pricing
- **Minimal configuration**

### Step 1: Create apprunner.yaml
```yaml
version: 1.0
runtime: docker
build:
  commands:
    build:
      - echo "No build commands"
run:
  runtime-version: latest
  command: java -jar app.jar
  network:
    port: 8080
    env: PORT
  env:
    - name: SPRING_PROFILES_ACTIVE
      value: prod
```

### Step 2: Deploy with App Runner
```bash
# Create App Runner service
aws apprunner create-service \
    --service-name spring-boot-apprunner \
    --source-configuration '{
        "ImageRepository": {
            "ImageIdentifier": "123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest",
            "ImageConfiguration": {
                "Port": "8080",
                "RuntimeEnvironmentVariables": {
                    "SPRING_PROFILES_ACTIVE": "prod"
                }
            },
            "ImageRepositoryType": "ECR"
        },
        "AutoDeploymentsEnabled": true
    }' \
    --instance-configuration '{
        "Cpu": "0.25 vCPU",
        "Memory": "0.5 GB"
    }'
```

---

## Option 4: AWS Batch 📊 **For Batch Processing**

### Why AWS Batch?
- **Batch job processing**
- **Queue management**
- **Spot instance support**
- **Cost optimization**
- **Scheduled execution**

### Step 1: Create Job Definition
```json
{
  "jobDefinitionName": "spring-boot-batch-job",
  "type": "container",
  "containerProperties": {
    "image": "123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest",
    "vcpus": 1,
    "memory": 1024,
    "environment": [
      {
        "name": "SPRING_PROFILES_ACTIVE",
        "value": "batch"
      }
    ]
  }
}
```

---

## Option 5: AWS Lambda with Container Images 🔥 **Serverless Containers**

### Why Lambda Containers?
- **Serverless** execution model
- **Pay per invocation**
- **Auto-scaling**
- **Event-driven**
- **15-minute execution limit**

### Step 1: Create Lambda-Compatible Dockerfile
```dockerfile
FROM public.ecr.aws/lambda/java:17

# Copy function code
COPY target/*.jar ${LAMBDA_TASK_ROOT}/

# Set the CMD to your handler
CMD ["com.example.LambdaHandler::handleRequest"]
```

### Step 2: Deploy to Lambda
```bash
# Create Lambda function
aws lambda create-function \
    --function-name spring-boot-lambda \
    --package-type Image \
    --code ImageUri=123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest \
    --role arn:aws:iam::123456789012:role/lambda-execution-role \
    --timeout 300 \
    --memory-size 1024
```

---

## Comparison Matrix

| Service | Cost | Complexity | Scalability | Use Case | Cold Start |
|---------|------|------------|-------------|----------|------------|
| **ECS Fargate** | Medium | Low | High | Web apps, APIs | No |
| **ECS EC2** | Low | Medium | High | Cost-sensitive workloads | No |
| **EKS** | High | High | Very High | Complex microservices | No |
| **App Runner** | Medium | Very Low | Medium | Simple web apps | No |
| **Batch** | Low | Medium | High | Background processing | No |
| **Lambda** | Very Low | Low | Auto | Event-driven functions | Yes |

---

## Environment-Specific Deployment Strategy

### Development Environment
```bash
# Use ECS Fargate with minimal resources
aws ecs create-service \
    --cluster dev-cluster \
    --service-name spring-boot-dev \
    --task-definition spring-boot-task:1 \
    --desired-count 1 \
    --launch-type FARGATE \
    --platform-version LATEST
```

### QA Environment
```bash
# Use ECS with auto-scaling
aws ecs create-service \
    --cluster qa-cluster \
    --service-name spring-boot-qa \
    --task-definition spring-boot-task:1 \
    --desired-count 2 \
    --launch-type FARGATE \
    --enable-execute-command
```

### Production Environment
```bash
# Use EKS with multiple availability zones
eksctl create cluster \
    --name prod-cluster \
    --nodegroup-name prod-nodes \
    --node-type t3.large \
    --nodes 3 \
    --nodes-min 2 \
    --nodes-max 10 \
    --managed \
    --asg-access
```

---

## CI/CD Pipeline for Container Deployment

### GitHub Actions Workflow
```yaml
name: Build and Deploy Container

on:
  push:
    branches: [dev, qa, prod]

env:
  AWS_REGION: us-east-1
  ECR_REPOSITORY: spring-boot-app

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest
    
    steps:
    - name: Checkout code
      uses: actions/checkout@v3
    
    - name: Set up JDK 17
      uses: actions/setup-java@v3
      with:
        java-version: '17'
        distribution: 'corretto'
    
    - name: Build with Maven
      run: mvn clean package -DskipTests
    
    - name: Configure AWS credentials
      uses: aws-actions/configure-aws-credentials@v2
      with:
        aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
        aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        aws-region: ${{ env.AWS_REGION }}
    
    - name: Login to Amazon ECR
      id: login-ecr
      uses: aws-actions/amazon-ecr-login@v1
    
    - name: Build and push Docker image
      env:
        ECR_REGISTRY: ${{ steps.login-ecr.outputs.registry }}
        IMAGE_TAG: ${{ github.sha }}
      run: |
        docker build -t $ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG .
        docker push $ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG
        docker tag $ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG $ECR_REGISTRY/$ECR_REPOSITORY:latest
        docker push $ECR_REGISTRY/$ECR_REPOSITORY:latest
    
    - name: Deploy to ECS
      env:
        ECR_REGISTRY: ${{ steps.login-ecr.outputs.registry }}
        IMAGE_TAG: ${{ github.sha }}
      run: |
        if [ "${{ github.ref }}" == "refs/heads/dev" ]; then
          aws ecs update-service --cluster dev-cluster --service spring-boot-dev --force-new-deployment
        elif [ "${{ github.ref }}" == "refs/heads/qa" ]; then
          aws ecs update-service --cluster qa-cluster --service spring-boot-qa --force-new-deployment
        elif [ "${{ github.ref }}" == "refs/heads/prod" ]; then
          aws ecs update-service --cluster prod-cluster --service spring-boot-prod --force-new-deployment
        fi
```

---

## Monitoring and Observability

### Container Insights
```bash
# Enable Container Insights for ECS
aws logs create-log-group --log-group-name /aws/ecs/containerinsights/spring-boot-cluster/performance

# Enable for EKS
curl -o aws-for-fluent-bit.yaml https://raw.githubusercontent.com/aws-samples/amazon-cloudwatch-container-insights/latest/k8s-deployment-manifest-templates/deployment-mode/daemonset/container-insights-monitoring/fluent-bit/aws-for-fluent-bit.yaml
kubectl apply -f aws-for-fluent-bit.yaml
```

### Application Metrics
```java
// Add to Spring Boot application
@RestController
public class MetricsController {
    
    @Autowired
    private MeterRegistry meterRegistry;
    
    @GetMapping("/custom-metrics")
    public ResponseEntity<String> customMetrics() {
        // Custom business metrics
        Counter.builder("custom.requests")
            .description("Custom request counter")
            .register(meterRegistry)
            .increment();
        
        return ResponseEntity.ok("Metrics recorded");
    }
}
```

---

## Security Best Practices

### 1. Image Scanning
```bash
# Enable ECR image scanning
aws ecr put-image-scanning-configuration \
    --repository-name spring-boot-app \
    --image-scanning-configuration scanOnPush=true

# Scan existing images
aws ecr start-image-scan \
    --repository-name spring-boot-app \
    --image-id imageTag=latest
```

### 2. Secrets Management
```yaml
# Kubernetes secret
apiVersion: v1
kind: Secret
metadata:
  name: db-secret
type: Opaque
data:
  password: <base64-encoded-password>
```

### 3. Network Security
```yaml
# EKS Network Policy
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: spring-boot-netpol
spec:
  podSelector:
    matchLabels:
      app: spring-boot-app
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: allowed-app
    ports:
    - protocol: TCP
      port: 8080
```

---

## Cost Optimization Tips

### 1. Right-sizing Resources
```bash
# ECS CPU and Memory optimization
aws ecs describe-services --cluster prod-cluster --services spring-boot-prod

# Check CloudWatch metrics for utilization
aws cloudwatch get-metric-statistics \
    --namespace AWS/ECS \
    --metric-name CPUUtilization \
    --dimensions Name=ServiceName,Value=spring-boot-prod \
    --statistics Average \
    --start-time 2023-01-01T00:00:00Z \
    --end-time 2023-01-31T23:59:59Z \
    --period 3600
```

### 2. Spot Instances for Non-Production
```yaml
# EKS with Spot instances
apiVersion: v1
kind: ConfigMap
metadata:
  name: cluster-autoscaler-status
  namespace: kube-system
data:
  nodes.max: "10"
  nodes.min: "1"
  scale-down-delay-after-add: "10m"
  scale-down-unneeded-time: "10m"
```

### 3. Auto-scaling Configuration
```bash
# ECS auto-scaling
aws application-autoscaling register-scalable-target \
    --service-namespace ecs \
    --scalable-dimension ecs:service:DesiredCount \
    --resource-id service/spring-boot-cluster/spring-boot-service \
    --min-capacity 1 \
    --max-capacity 10

aws application-autoscaling put-scaling-policy \
    --policy-name spring-boot-scaling-policy \
    --service-namespace ecs \
    --resource-id service/spring-boot-cluster/spring-boot-service \
    --scalable-dimension ecs:service:DesiredCount \
    --policy-type TargetTrackingScaling \
    --target-tracking-scaling-policy-configuration file://scaling-policy.json
```

---

## Recommended Approach for Your Project

### For GitHub Actions Multi-Environment Setup:

1. **Dockerize** your Spring Boot application using the multi-stage Dockerfile
2. **Use Amazon ECS with Fargate** for easy management and scalability
3. **Set up separate clusters** for dev, qa, and prod environments
4. **Implement the GitHub Actions workflow** for automated deployment
5. **Use ECR** for container registry with image scanning enabled
6. **Configure CloudWatch** for monitoring and logging

This approach provides the best balance of simplicity, scalability, and AWS integration for your requirements!

## Summary of AWS Container Options:

🥇 **Amazon ECS** - Best overall choice for your use case
🥈 **AWS App Runner** - Simplest option if you don't need full control
🥉 **Amazon EKS** - If you need advanced Kubernetes features
🏃 **AWS Lambda** - For event-driven, lightweight applications
⚙️ **AWS Batch** - For background processing jobs