# 00-Docker-Images-Shared 🐳

## Complexity Level: 🔵 **Foundation** (Shared across container deployments)

## Overview
This folder contains reusable Docker configurations and images that will be used across multiple AWS deployment options. This ensures consistency and eliminates duplication of Docker configurations.

## 🎯 Why Shared Docker Images?
- ✅ **Single image build** - Build once, deploy everywhere
- ✅ **Consistency** - Same container across all environments
- ✅ **Efficiency** - Reuse cached layers across deployments
- ✅ **Standardization** - Common base configurations
- ✅ **Multi-deployment** - Works with ECS, EKS, App Runner, Lambda

## 📋 Docker Image Variants

### 1. **Standard Web Application Image** (Most Common)
- **File**: `Dockerfile`
- **Usage**: ECS Fargate, ECS EC2, EKS, App Runner
- **Features**: Web server, health checks, multi-stage build

### 2. **Lambda Container Image**
- **File**: `Dockerfile.lambda`
- **Usage**: AWS Lambda with container images
- **Features**: Lambda runtime interface, optimized startup

### 3. **Batch Processing Image**
- **File**: `Dockerfile.batch`
- **Usage**: AWS Batch jobs
- **Features**: Background processing, no web server

### 4. **Development Image**
- **File**: `Dockerfile.dev`
- **Usage**: Local development and testing
- **Features**: Debug tools, live reload

## 🏗️ Docker Image Structure

```
00-Docker-Images-Shared/
├── Dockerfile                    # Main production image
├── Dockerfile.lambda             # Lambda-optimized image
├── Dockerfile.batch              # Batch processing image
├── Dockerfile.dev                # Development image
├── .dockerignore                 # Common ignore rules
├── docker-compose.yml            # Local development stack
├── docker-compose.override.yml   # Development overrides
├── scripts/
│   ├── build-all-images.sh      # Build all image variants
│   ├── push-to-ecr.sh           # Push images to Amazon ECR
│   ├── test-images.sh           # Test all images locally
│   └── optimize-images.sh       # Image optimization tools
├── configs/
│   ├── nginx.conf               # Nginx configuration (if needed)
│   ├── logback-docker.xml       # Container-optimized logging
│   └── jvm-container.options    # JVM optimization for containers
└── README-DOCKER.md             # Docker-specific documentation
```

## 🚀 Standard Production Image (Dockerfile)

### Multi-stage Build for Optimization
```dockerfile
# Build stage
FROM maven:3.9.5-openjdk-17 AS build
WORKDIR /app

# Copy pom.xml first for better caching
COPY ../00-Spring-Boot-Application-Shared/pom.xml .
RUN mvn dependency:go-offline -B

# Copy source and build
COPY ../00-Spring-Boot-Application-Shared/src ./src
RUN mvn clean package -DskipTests

# Runtime stage
FROM openjdk:17-jre-slim AS runtime
WORKDIR /app

# Install curl for health checks
RUN apt-get update && apt-get install -y curl && rm -rf /var/lib/apt/lists/*

# Create non-root user for security
RUN addgroup --system spring && adduser --system spring --ingroup spring

# Copy JAR from build stage
COPY --from=build /app/target/*.jar app.jar

# Set ownership
RUN chown -R spring:spring /app
USER spring:spring

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=60s --retries=3 \
  CMD curl -f http://localhost:8080/actuator/health || exit 1

# Expose port
EXPOSE 8080

# JVM optimization for containers
ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+UseG1GC"

# Run application
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
```

## 🔥 Lambda Container Image (Dockerfile.lambda)

### Optimized for AWS Lambda
```dockerfile
FROM public.ecr.aws/lambda/java:17

# Copy application JAR
COPY ../00-Spring-Boot-Application-Shared/target/*.jar ${LAMBDA_TASK_ROOT}/app.jar

# Copy Lambda handler
COPY lambda-handler/* ${LAMBDA_TASK_ROOT}/

# Set Lambda handler
CMD ["com.example.springbootaws.lambda.LambdaHandler::handleRequest"]
```

## 📊 Batch Processing Image (Dockerfile.batch)

### For AWS Batch Jobs
```dockerfile
FROM openjdk:17-jre-slim
WORKDIR /app

# Install necessary tools
RUN apt-get update && apt-get install -y \
    curl \
    awscli \
    && rm -rf /var/lib/apt/lists/*

# Copy application
COPY ../00-Spring-Boot-Application-Shared/target/*.jar app.jar

# Create user
RUN adduser --system --group batch

USER batch

# Batch-specific environment
ENV SPRING_PROFILES_ACTIVE=batch
ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=90.0"

ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
```

## 🛠️ Development Image (Dockerfile.dev)

### For Local Development
```dockerfile
FROM openjdk:17-jdk
WORKDIR /app

# Install development tools
RUN apt-get update && apt-get install -y \
    curl \
    vim \
    htop \
    && rm -rf /var/lib/apt/lists/*

# Copy source code for live development
COPY ../00-Spring-Boot-Application-Shared/ .

# Development environment
ENV SPRING_PROFILES_ACTIVE=dev
ENV JAVA_OPTS="-agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:5005"

EXPOSE 8080 5005

# Use Maven for live reload
CMD ["mvn", "spring-boot:run"]
```

## 🔧 Build Scripts

### Build All Images (scripts/build-all-images.sh)
```bash
#!/bin/bash
set -e

echo "Building all Docker images..."

# Build main application first
cd ../00-Spring-Boot-Application-Shared
mvn clean package -DskipTests
cd ../00-Docker-Images-Shared

# Build all image variants
docker build -t spring-boot-aws:latest -f Dockerfile .
docker build -t spring-boot-aws:lambda -f Dockerfile.lambda .
docker build -t spring-boot-aws:batch -f Dockerfile.batch .
docker build -t spring-boot-aws:dev -f Dockerfile.dev .

echo "All images built successfully!"
docker images | grep spring-boot-aws
```

### Push to ECR (scripts/push-to-ecr.sh)
```bash
#!/bin/bash
set -e

AWS_REGION=${AWS_REGION:-us-east-1}
AWS_ACCOUNT_ID=${AWS_ACCOUNT_ID}
REPOSITORY_NAME=${REPOSITORY_NAME:-spring-boot-aws}

if [ -z "$AWS_ACCOUNT_ID" ]; then
    echo "Error: AWS_ACCOUNT_ID environment variable is required"
    exit 1
fi

ECR_URI="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
FULL_REPO_URI="$ECR_URI/$REPOSITORY_NAME"

echo "Logging into Amazon ECR..."
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $ECR_URI

echo "Tagging and pushing images..."

# Tag and push main image
docker tag spring-boot-aws:latest $FULL_REPO_URI:latest
docker tag spring-boot-aws:latest $FULL_REPO_URI:$(date +%Y%m%d-%H%M%S)
docker push $FULL_REPO_URI:latest
docker push $FULL_REPO_URI:$(date +%Y%m%d-%H%M%S)

# Tag and push Lambda image
docker tag spring-boot-aws:lambda $FULL_REPO_URI:lambda
docker push $FULL_REPO_URI:lambda

# Tag and push Batch image
docker tag spring-boot-aws:batch $FULL_REPO_URI:batch
docker push $FULL_REPO_URI:batch

echo "All images pushed to ECR successfully!"
```

## 🌐 Docker Compose for Local Development

### docker-compose.yml
```yaml
version: '3.8'

services:
  app:
    build:
      context: .
      dockerfile: Dockerfile.dev
    ports:
      - "8080:8080"
      - "5005:5005"  # Debug port
    environment:
      - SPRING_PROFILES_ACTIVE=dev
      - DATABASE_URL=jdbc:mysql://db:3306/springbootaws
      - DATABASE_USERNAME=root
      - DATABASE_PASSWORD=password
    depends_on:
      - db
      - redis
    volumes:
      - ../00-Spring-Boot-Application-Shared:/app
    networks:
      - spring-network

  db:
    image: mysql:8.0
    environment:
      - MYSQL_ROOT_PASSWORD=password
      - MYSQL_DATABASE=springbootaws
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql
    networks:
      - spring-network

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    networks:
      - spring-network

volumes:
  mysql_data:

networks:
  spring-network:
    driver: bridge
```

## 🔗 Usage Across Deployment Options

### Which Deployments Use These Images

| Deployment Option | Docker Image Used | Notes |
|------------------|-------------------|-------|
| **02-AWS-Lambda-Containers** | `Dockerfile.lambda` | Lambda-optimized |
| **03-AWS-App-Runner** | `Dockerfile` | Standard web image |
| **04-AWS-Batch** | `Dockerfile.batch` | Background processing |
| **05-Amazon-ECS-Fargate** | `Dockerfile` | **Main production image** |
| **06-Amazon-ECS-EC2** | `Dockerfile` | Same as Fargate |
| **07-Amazon-EKS** | `Dockerfile` | Kubernetes deployment |

### How Other Folders Reference These Images

#### 05-Amazon-ECS-Fargate-Intermediate
```json
{
  "image": "123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-aws:latest"
}
```

#### 07-Amazon-EKS-Advanced
```yaml
spec:
  containers:
  - name: spring-boot-app
    image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-aws:latest
```

#### 02-AWS-Lambda-Containers-Simple
```bash
aws lambda create-function \
    --function-name spring-boot-lambda \
    --package-type Image \
    --code ImageUri=123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-aws:lambda
```

## 🚀 CI/CD Integration

### GitHub Actions Workflow Integration
```yaml
name: Build and Push Docker Images

on:
  push:
    branches: [dev, qa, prod, master]

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Set up JDK 17
      uses: actions/setup-java@v3
      with:
        java-version: '17'
        distribution: 'corretto'
    
    - name: Build Spring Boot application
      run: |
        cd 00-Spring-Boot-Application-Shared
        mvn clean package -DskipTests
    
    - name: Configure AWS credentials
      uses: aws-actions/configure-aws-credentials@v2
      with:
        aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
        aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        aws-region: us-east-1
    
    - name: Login to Amazon ECR
      id: login-ecr
      uses: aws-actions/amazon-ecr-login@v1
    
    - name: Build and push Docker images
      env:
        ECR_REGISTRY: ${{ steps.login-ecr.outputs.registry }}
        ECR_REPOSITORY: spring-boot-aws
        IMAGE_TAG: ${{ github.sha }}
      run: |
        cd 00-Docker-Images-Shared
        
        # Build all images
        ./scripts/build-all-images.sh
        
        # Tag with commit SHA and branch
        docker tag spring-boot-aws:latest $ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG
        docker tag spring-boot-aws:latest $ECR_REGISTRY/$ECR_REPOSITORY:${{ github.ref_name }}
        
        # Push images
        docker push $ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG
        docker push $ECR_REGISTRY/$ECR_REPOSITORY:${{ github.ref_name }}
        docker push $ECR_REGISTRY/$ECR_REPOSITORY:latest
```

## 📊 Image Optimization

### Size Optimization Tips
- **Multi-stage builds** - Separate build and runtime stages
- **Minimal base images** - Use slim/alpine variants
- **Layer caching** - Order Dockerfile instructions efficiently
- **Dependency caching** - Download dependencies before copying source

### Performance Optimization
- **JVM tuning** - Container-aware JVM settings
- **Startup optimization** - Lazy initialization, parallel GC
- **Memory efficiency** - Appropriate heap sizes for containers

## 🔒 Security Best Practices

### Image Security
- **Non-root user** - Run as dedicated application user
- **Minimal packages** - Only install necessary dependencies
- **Regular updates** - Keep base images updated
- **Vulnerability scanning** - Use ECR image scanning

### Secrets Management
- **Environment variables** - For non-sensitive configuration
- **AWS Secrets Manager** - For sensitive data
- **No hardcoded secrets** - Never embed secrets in images

## 📈 Monitoring and Observability

### Container Metrics
- Resource usage (CPU, memory)
- Container health status
- Application-specific metrics

### Logging Configuration
- Structured JSON logging
- Log aggregation with CloudWatch
- Correlation IDs for tracing

## 🎯 Best Practices Summary

1. **Single Responsibility** - Each image variant serves specific use case
2. **Reusability** - Common configurations shared across deployments
3. **Security** - Non-root users, minimal attack surface
4. **Performance** - Optimized for container environments
5. **Maintainability** - Clear documentation and scripts
6. **CI/CD Ready** - Automated build and deployment pipelines

This shared Docker images folder provides the foundation for consistent, secure, and optimized container deployments across all AWS services!