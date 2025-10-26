# Spring Boot AWS Deployment Guide

## Overview
This guide covers multiple approaches to deploy Spring Boot applications on AWS, from simple to enterprise-grade solutions.

---

## Deployment Options Comparison

| Service | Complexity | Cost | Scalability | Use Case |
|---------|------------|------|-------------|----------|
| Elastic Beanstalk | Low | Medium | High | Quick deployment, managed platform |
| EC2 | Medium | Low-High | High | Full control, custom configurations |
| ECS | Medium-High | Medium | Very High | Container orchestration |
| Lambda | Low | Very Low | Auto | Serverless, event-driven |
| EKS | High | High | Very High | Kubernetes, microservices |

---

## Option 1: AWS Elastic Beanstalk (Recommended for Beginners)

### Why Elastic Beanstalk?
- **Easiest** deployment method for Spring Boot
- **Managed platform** - AWS handles infrastructure
- **Auto-scaling** and load balancing
- **Health monitoring** built-in
- **Rolling deployments** with zero downtime

### Step-by-Step Deployment

#### Step 1: Prepare Spring Boot Application
```bash
# Build executable JAR
mvn clean package

# Verify JAR file is created
ls -la target/*.jar
```

#### Step 2: Create Elastic Beanstalk Application
```bash
# Install EB CLI
pip install awsebcli

# Initialize EB application
eb init

# Follow prompts:
# - Select region (e.g., us-east-1)
# - Choose application name
# - Select Java platform
# - Choose platform version (Java 17 with Corretto)
```

#### Step 3: Create Environment and Deploy
```bash
# Create environment (dev/qa/prod)
eb create spring-boot-dev --instance-type t3.micro

# Deploy application
eb deploy

# Open application in browser
eb open
```

#### Step 4: Environment Configuration
```bash
# Set environment variables
eb setenv SPRING_PROFILES_ACTIVE=dev
eb setenv SERVER_PORT=5000
eb setenv DATABASE_URL=your-db-url

# Configure auto-scaling
eb config
```

#### Step 5: Multiple Environment Setup
```bash
# Create QA environment
eb create spring-boot-qa --instance-type t3.small

# Create Production environment
eb create spring-boot-prod --instance-type t3.medium

# Switch between environments
eb use spring-boot-dev
eb use spring-boot-qa
eb use spring-boot-prod
```

---

## Option 2: Amazon EC2 Deployment

### Why EC2?
- **Full control** over the server
- **Cost-effective** for consistent workloads
- **Custom configurations** possible
- **Multiple deployment strategies**

### Step-by-Step EC2 Deployment

#### Step 1: Launch EC2 Instance
```bash
# Create EC2 instance (via AWS CLI)
aws ec2 run-instances \
    --image-id ami-0abcdef1234567890 \
    --count 1 \
    --instance-type t3.micro \
    --key-name your-key-pair \
    --security-group-ids sg-903004f8 \
    --subnet-id subnet-6e7f829e \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=SpringBootApp}]'
```

#### Step 2: Connect to EC2 and Setup Environment
```bash
# Connect to instance
ssh -i "your-key.pem" ec2-user@your-instance-ip

# Update system
sudo yum update -y

# Install Java 17
sudo yum install -y java-17-amazon-corretto

# Install Maven (if building on server)
sudo yum install -y maven

# Create application directory
sudo mkdir -p /opt/springboot
sudo chown ec2-user:ec2-user /opt/springboot
```

#### Step 3: Deploy Application
```bash
# Copy JAR file to server (from local machine)
scp -i "your-key.pem" target/your-app.jar ec2-user@your-instance-ip:/opt/springboot/

# Or build on server
git clone your-repo
cd your-repo
mvn clean package
cp target/*.jar /opt/springboot/app.jar
```

#### Step 4: Create Systemd Service
```bash
# Create service file
sudo vim /etc/systemd/system/springboot.service
```

```ini
[Unit]
Description=Spring Boot Application
After=network.target

[Service]
Type=simple
User=ec2-user
ExecStart=/usr/bin/java -jar /opt/springboot/app.jar
Restart=always
RestartSec=10
Environment="SPRING_PROFILES_ACTIVE=prod"
Environment="SERVER_PORT=8080"

[Install]
WantedBy=multi-user.target
```

```bash
# Enable and start service
sudo systemctl daemon-reload
sudo systemctl enable springboot
sudo systemctl start springboot

# Check status
sudo systemctl status springboot
```

#### Step 5: Configure Load Balancer (Optional)
```bash
# Create Application Load Balancer
aws elbv2 create-load-balancer \
    --name spring-boot-alb \
    --subnets subnet-12345 subnet-67890 \
    --security-groups sg-12345
```

---

## Option 3: Amazon ECS (Container Deployment)

### Why ECS?
- **Container orchestration** without Kubernetes complexity
- **Auto-scaling** based on metrics
- **Service discovery** built-in
- **Integration** with other AWS services

### Step-by-Step ECS Deployment

#### Step 1: Create Dockerfile
```dockerfile
FROM openjdk:17-jre-slim

COPY target/your-app.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app.jar"]
```

#### Step 2: Build and Push to ECR
```bash
# Create ECR repository
aws ecr create-repository --repository-name spring-boot-app

# Get login token
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-east-1.amazonaws.com

# Build Docker image
docker build -t spring-boot-app .

# Tag image
docker tag spring-boot-app:latest 123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest

# Push image
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/spring-boot-app:latest
```

#### Step 3: Create ECS Task Definition
```json
{
  "family": "spring-boot-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "executionRoleArn": "arn:aws:iam::123456789012:role/ecsTaskExecutionRole",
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
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/spring-boot-task",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
```

#### Step 4: Create ECS Service
```bash
# Create ECS cluster
aws ecs create-cluster --cluster-name spring-boot-cluster

# Register task definition
aws ecs register-task-definition --cli-input-json file://task-definition.json

# Create service
aws ecs create-service \
    --cluster spring-boot-cluster \
    --service-name spring-boot-service \
    --task-definition spring-boot-task:1 \
    --desired-count 2 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[subnet-12345,subnet-67890],securityGroups=[sg-12345],assignPublicIp=ENABLED}"
```

---

## Option 4: AWS Lambda (Serverless)

### Why Lambda?
- **Pay per request** - very cost-effective
- **Auto-scaling** to zero
- **No server management**
- **Event-driven** architecture

### Step-by-Step Lambda Deployment

#### Step 1: Add AWS Lambda Dependencies
```xml
<dependency>
    <groupId>com.amazonaws.serverless</groupId>
    <artifactId>aws-serverless-java-container-springboot2</artifactId>
    <version>1.9.3</version>
</dependency>
```

#### Step 2: Create Lambda Handler
```java
@Component
public class StreamLambdaHandler implements RequestStreamHandler {
    
    private static SpringBootLambdaContainerHandler<AwsProxyRequest, AwsProxyResponse> handler;
    
    static {
        try {
            handler = SpringBootLambdaContainerHandler.getAwsProxyHandler(Application.class);
        } catch (ContainerInitializationException e) {
            e.printStackTrace();
            throw new RuntimeException("Could not initialize Spring Boot application", e);
        }
    }
    
    @Override
    public void handleRequest(InputStream inputStream, OutputStream outputStream, Context context)
            throws IOException {
        handler.proxyStream(inputStream, outputStream, context);
    }
}
```

#### Step 3: Build and Deploy
```bash
# Build with Maven
mvn clean package

# Create deployment package
aws cloudformation package \
    --template-file template.yaml \
    --output-template-file output-template.yaml \
    --s3-bucket your-deployment-bucket

# Deploy with CloudFormation
aws cloudformation deploy \
    --template-file output-template.yaml \
    --stack-name spring-boot-lambda \
    --capabilities CAPABILITY_IAM
```

---

## Database Integration

### RDS Setup for All Deployment Options

#### Step 1: Create RDS Instance
```bash
# Create DB subnet group
aws rds create-db-subnet-group \
    --db-subnet-group-name spring-boot-db-subnet \
    --db-subnet-group-description "Subnet group for Spring Boot DB" \
    --subnet-ids subnet-12345 subnet-67890

# Create RDS instance
aws rds create-db-instance \
    --db-instance-identifier spring-boot-db \
    --db-instance-class db.t3.micro \
    --engine mysql \
    --master-username admin \
    --master-user-password yourpassword \
    --allocated-storage 20 \
    --db-subnet-group-name spring-boot-db-subnet \
    --vpc-security-group-ids sg-12345
```

#### Step 2: Configure Spring Boot for RDS
```properties
# application-prod.properties
spring.datasource.url=jdbc:mysql://your-rds-endpoint:3306/springboot
spring.datasource.username=admin
spring.datasource.password=${DB_PASSWORD}
spring.jpa.hibernate.ddl-auto=update
spring.jpa.database-platform=org.hibernate.dialect.MySQL8Dialect
```

---

## Environment-Specific Configurations

### Development Environment
```properties
# application-dev.properties
server.port=8080
spring.profiles.active=dev
logging.level.com.example=DEBUG
spring.datasource.url=jdbc:h2:mem:devdb
```

### QA Environment
```properties
# application-qa.properties
server.port=8080
spring.profiles.active=qa
logging.level.com.example=INFO
spring.datasource.url=jdbc:mysql://qa-db-endpoint:3306/springboot_qa
```

### Production Environment
```properties
# application-prod.properties
server.port=8080
spring.profiles.active=prod
logging.level.com.example=WARN
spring.datasource.url=jdbc:mysql://prod-db-endpoint:3306/springboot_prod
management.endpoints.web.exposure.include=health,info
```

---

## Monitoring and Logging

### CloudWatch Integration
```xml
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-cloudwatch</artifactId>
</dependency>
```

```properties
# CloudWatch metrics configuration
management.metrics.export.cloudwatch.enabled=true
management.metrics.export.cloudwatch.namespace=SpringBootApp
management.metrics.export.cloudwatch.step=1m
```

### Application Logging
```xml
<dependency>
    <groupId>net.logstash.logback</groupId>
    <artifactId>logstash-logback-encoder</artifactId>
    <version>7.2</version>
</dependency>
```

---

## Security Best Practices

### 1. IAM Roles and Policies
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "rds:DescribeDBInstances",
        "rds:Connect"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue"
      ],
      "Resource": "arn:aws:secretsmanager:*:*:secret:spring-boot/*"
    }
  ]
}
```

### 2. Secrets Management
```bash
# Store database password in Secrets Manager
aws secretsmanager create-secret \
    --name spring-boot/db-password \
    --description "Database password for Spring Boot app" \
    --secret-string "your-secure-password"
```

### 3. Security Groups Configuration
```bash
# Create security group for application
aws ec2 create-security-group \
    --group-name spring-boot-app-sg \
    --description "Security group for Spring Boot application"

# Allow HTTP traffic
aws ec2 authorize-security-group-ingress \
    --group-id sg-12345 \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0

# Allow HTTPS traffic
aws ec2 authorize-security-group-ingress \
    --group-id sg-12345 \
    --protocol tcp \
    --port 443 \
    --cidr 0.0.0.0/0
```

---

## Cost Optimization

### 1. Right-Sizing Instances
| Environment | Instance Type | vCPU | Memory | Cost/Month |
|-------------|---------------|------|--------|------------|
| Dev | t3.micro | 2 | 1 GB | ~$8 |
| QA | t3.small | 2 | 2 GB | ~$16 |
| Prod | t3.medium | 2 | 4 GB | ~$32 |

### 2. Auto-Scaling Configuration
```bash
# Create auto-scaling group
aws autoscaling create-auto-scaling-group \
    --auto-scaling-group-name spring-boot-asg \
    --launch-template LaunchTemplateName=spring-boot-lt,Version=1 \
    --min-size 1 \
    --max-size 5 \
    --desired-capacity 2 \
    --vpc-zone-identifier "subnet-12345,subnet-67890"
```

### 3. Spot Instances for Non-Production
```bash
# Use spot instances for development
aws ec2 request-spot-instances \
    --spot-price "0.05" \
    --instance-count 1 \
    --type "one-time" \
    --launch-specification file://spot-specification.json
```

---

## Deployment Automation with GitHub Actions

### Complete Workflow for AWS Deployment
```yaml
name: Deploy to AWS

on:
  push:
    branches: [dev, qa, prod]

jobs:
  deploy:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Set up JDK 17
      uses: actions/setup-java@v3
      with:
        java-version: '17'
        distribution: 'corretto'
    
    - name: Build with Maven
      run: mvn clean package
    
    - name: Configure AWS credentials
      uses: aws-actions/configure-aws-credentials@v2
      with:
        aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
        aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        aws-region: us-east-1
    
    - name: Deploy to Elastic Beanstalk
      run: |
        if [ "${{ github.ref }}" == "refs/heads/dev" ]; then
          eb deploy spring-boot-dev
        elif [ "${{ github.ref }}" == "refs/heads/qa" ]; then
          eb deploy spring-boot-qa
        elif [ "${{ github.ref }}" == "refs/heads/prod" ]; then
          eb deploy spring-boot-prod
        fi
```

---

## Troubleshooting Common Issues

### 1. Application Won't Start
```bash
# Check application logs
eb logs

# For EC2 deployment
sudo journalctl -u springboot -f

# For ECS deployment
aws logs get-log-events --log-group-name /ecs/spring-boot-task
```

### 2. Database Connection Issues
```bash
# Test database connectivity
telnet your-rds-endpoint 3306

# Check security groups
aws ec2 describe-security-groups --group-ids sg-12345
```

### 3. Performance Issues
```bash
# Monitor CPU and memory
aws cloudwatch get-metric-statistics \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=InstanceId,Value=i-1234567890abcdef0 \
    --statistics Average \
    --start-time 2023-01-01T00:00:00Z \
    --end-time 2023-01-01T23:59:59Z \
    --period 3600
```

---

## Recommended Deployment Strategy

### For Small to Medium Applications:
1. **Start with Elastic Beanstalk** - Easy to set up and manage
2. **Use RDS** for database with automated backups
3. **Implement CloudWatch** monitoring
4. **Set up auto-scaling** for production

### For Large Scale Applications:
1. **Use ECS with Fargate** - Better resource utilization
2. **Implement Application Load Balancer** - High availability
3. **Use ElastiCache** for caching
4. **Set up CloudFormation** for infrastructure as code

### For Event-Driven Applications:
1. **Use AWS Lambda** - Cost-effective for sporadic traffic
2. **Implement API Gateway** - RESTful API management
3. **Use DynamoDB** - Serverless database
4. **Set up CloudWatch Events** - Event-driven triggers

This comprehensive guide covers all major AWS deployment options for Spring Boot applications, from simple to enterprise-grade solutions. Choose the option that best fits your requirements, budget, and technical expertise.